"""Offline bootstrap tests. Run with Python 3 on Linux/macOS, optionally with pwsh."""
from pathlib import Path
import json
import os
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = ROOT / "template"


class Bootstrap(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.work = Path(temp.name).resolve() / "café with spaces"
        self.work.mkdir()
        self.env = dict(os.environ, HOME=str(self.work), TRACE=str(self.work / "log"),
                        PATH=f"{self.work}:{os.environ['PATH']}")
        self.fake("docker", 'test "$1" = info || exit 1\necho "${ENGINE:-linux}"')
        self.fake("code", 'printf "%s\\n" "$@" >> "$TRACE"')

    def fake(self, name, source):
        exe = self.work / name
        exe.write_text("#!/usr/bin/env bash\nset -eu\n" + source + "\n")
        exe.chmod(0o755)

    def invoke(self, *args, ok=True, stdin="", cwd=None):
        p = subprocess.run(args, cwd=cwd or self.work, env=self.env, input=stdin,
                           capture_output=True, text=True, timeout=30)
        self.assertEqual(p.returncode == 0, ok, p.stdout + p.stderr)
        return p.stdout

    def enter_container(self, project):
        """Apply the containerEnv from devcontainer.json, with /home/dev moved into the test folder."""
        config = json.loads((project / ".devcontainer/devcontainer.json").read_text())
        for key, value in config["containerEnv"].items():
            self.env[key] = value.replace("/home/dev", str(self.work / "dev"))
        for key in ["GH_CONFIG_DIR", "CODEX_HOME", "COPILOT_HOME", "CLAUDE_CONFIG_DIR", "MISE_CONFIG_DIR"]:
            self.env[key] = str(self.work / key)

    def assert_project(self):
        project = self.work / "my-app"
        def files(directory):
            return {p.relative_to(directory): p.read_bytes()
                    for p in directory.rglob("*") if p.is_file()}
        self.assertEqual(files(project), files(TEMPLATE))
        trace = (self.work / "log").read_text().splitlines()
        self.assertEqual(trace, ["--install-extension", "ms-vscode-remote.remote-containers",
                                  "--new-window", "--folder-uri",
                                  f"vscode-remote://dev-container+{str(project).encode().hex()}/workspaces/my-app"])
        for path in project.rglob("*.json"):
            json.loads(path.read_text())
        self.assertFalse((project / ".git").exists())

    def test_bash(self):
        src = (ROOT / "start.sh").read_text()
        self.invoke("bash", "-s", "--", "my-app", stdin=src)
        self.assert_project()
        for name in ["my-app", "../oops", "bad name", "bad-", "-bad", "x"*49]:
            self.invoke("bash", ROOT / "start.sh", name, ok=False)
        self.env["ENGINE"] = "windows"
        self.invoke("bash", ROOT / "start.sh", "other", ok=False)
        self.assertFalse((self.work / "other").exists())
        self.assert_project()

    @unittest.skipUnless(shutil.which("pwsh"), "PowerShell is optional")
    def test_powershell(self):
        self.env["SCRIPT"] = str(ROOT / "start.ps1")
        self.invoke("pwsh", "-NoProfile", "-Command",
                    "& ([scriptblock]::Create((Get-Content -Raw $env:SCRIPT))) my-app")
        self.assert_project()
        for name in ["my-app", "nul", "../oops"]:
            self.invoke("pwsh", "-NoProfile", "-File", ROOT / "start.ps1", name, ok=False)
        self.assert_project()

    def test_default_project_name(self):
        self.invoke("bash", ROOT / "start.sh")
        self.assert_project()

    def test_github_confirmation(self):
        self.invoke("bash", ROOT / "start.sh", "sample")
        cwd = self.work / "sample"
        self.enter_container(cwd)
        self.invoke("git", "init", "-b", "main", cwd=cwd)
        self.fake("gh", r"""
case $1 in
  auth) exit 0 ;;
  api) printf 'user\t123\n' ;;
  repo) echo "$*" >> "$HOME/requests" ;;
  *) exit 5 ;;
esac
""")
        self.invoke("bash", "kit", "github", stdin="n\nn\nn\n", cwd=cwd)
        self.assertFalse((self.work / "requests").exists())
        self.invoke("bash", "kit", "github", stdin="n\ne\nuser/test\nn\n", cwd=cwd)
        self.assertEqual(self.invoke("git", "remote", cwd=cwd), "")
        self.invoke("bash", "kit", "github", stdin="yes\nn\nyes\n", cwd=cwd)
        self.assertEqual((self.work / "requests").read_text().splitlines(), [
            "repo view user/test --json nameWithOwner,visibility",
            "repo create user/sample --private",
        ])
        self.assertEqual(self.invoke("git", "remote", "get-url", "origin", cwd=cwd),
                         "https://github.com/user/sample.git\n")

    def test_agents_and_git(self):
        self.invoke("bash", ROOT / "start.sh", "project")
        cwd = self.work / "project"
        self.enter_container(cwd)
        (self.work / ".gitconfig").write_text(
            "[user]\n\tname = Host User\n\temail = host@example.com\n"
            "[credential]\n\thelper = store\n")
        for _ in range(2):
            self.invoke("bash", "kit", "prepare", cwd=cwd)
        self.assertEqual(self.invoke("git", "branch", "--show-current", cwd=cwd), "main\n")
        self.invoke("git", "config", "--local", "--get-regexp", "^credential", cwd=cwd, ok=False)
        self.assertEqual(self.invoke("git", "config", "--get-all", "credential.helper", cwd=cwd), "\n")
        self.assertEqual(self.invoke("git", "config", "--get-all",
                                    "credential.https://github.com.helper", cwd=cwd),
                         "!gh auth git-credential\n")
        self.assertEqual(self.invoke("git", "config", "--global", "user.email", cwd=cwd),
                         "host@example.com\n")
        self.assertNotIn("store", self.invoke("git", "config", "--global", "--list", cwd=cwd))
        self.env.update(SSH_AUTH_SOCK="/tmp/host.sock", VSCODE_GIT_IPC_HANDLE="/tmp/ipc.sock",
                        REMOTE_CONTAINERS_IPC="/tmp/rc.sock", BROWSER="/tmp/open")
        for cli in ["codex", "claude", "copilot"]:
            self.fake(cli, 'if [[ $1 == --version ]]; then exit; fi\n'
                           'env | grep -E "^(SSH_AUTH_SOCK|VSCODE_GIT|REMOTE_CONTAINERS|BROWSER)" && exit 9\n'
                           'printf "%s\\n" "$@"')
            prompt = (cwd / ".devcontainer/interview.md").read_text()
            self.assertIn("What would you like to build?", prompt)
            self.assertIn("ask once in that language", prompt)
            expected = ("-i\n" if cli == "copilot" else "") + prompt
            self.assertEqual(self.invoke("bash", "kit", "start", cli, cwd=cwd), expected)
        (cwd / "PROJECT.md").write_text("Existing project")
        resume = self.invoke("bash", "kit", "start", "claude", cwd=cwd)
        self.assertIn("Read AGENTS.md and PROJECT.md", resume)
        self.assertNotIn("What would you like to build?", resume)
        self.assertIn("ask once in that language", resume)
        self.assertEqual((cwd / "CLAUDE.md").read_text().strip(), "@AGENTS.md")
        self.assertEqual(self.invoke("bash", "kit", "auto", cwd=cwd), "")
        self.fake("gh", 'case $1 in auth) exit 0;; api) printf "test-user\\t123\\n";; *) exit 5;; esac')
        self.invoke("bash", "kit", "github", stdin="\n\n", cwd=cwd)
        self.assertEqual(self.invoke("git", "config", "--global", "user.email", cwd=cwd),
                         "123+test-user@users.noreply.github.com\n")
        self.invoke("git", "config", "--local", "user.email", cwd=cwd, ok=False)
        self.assertEqual(self.invoke("git", "remote", cwd=cwd), "")
        (cwd / "app.py").write_text("preserve\n")
        self.invoke("bash", "kit", "init", "service", cwd=cwd, ok=False)
        self.assertEqual((cwd / "app.py").read_text(), "preserve\n")


    def test_prepare_removes_old_helper(self):
        self.invoke("bash", ROOT / "start.sh", "legacy")
        cwd = self.work / "legacy"
        self.enter_container(cwd)
        self.invoke("git", "init", "-b", "main", cwd=cwd)
        self.invoke("git", "config", "--local", "credential.https://github.com.helper", "", cwd=cwd)
        self.invoke("git", "config", "--local", "--add", "credential.https://github.com.helper",
                    "!gh auth git-credential", cwd=cwd)
        self.invoke("bash", "kit", "prepare", cwd=cwd)
        self.invoke("git", "config", "--local", "--get-regexp", "^credential", cwd=cwd, ok=False)

    def test_tasks_use_read_only_kit(self):
        tasks = json.loads((TEMPLATE / ".vscode/tasks.json").read_text())["tasks"]
        self.assertTrue(all(t["args"][0] == ".devcontainer/kit" for t in tasks))
        config = json.loads((TEMPLATE / ".devcontainer/devcontainer.json").read_text())
        self.assertEqual(config["postCreateCommand"][:2], ["bash", ".devcontainer/kit"])
        mount = [m for m in config["mounts"] if "/.devcontainer," in m]
        self.assertEqual(len(mount), 1)
        self.assertTrue(mount[0].endswith(",type=bind,readonly"))


if __name__ == "__main__":
    unittest.main()
