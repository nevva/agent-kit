#!/usr/bin/env bash
# Agent Kit • generated from bootstrap/ and template/ by build.py
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }

start_project() {
  local name=${1:-my-app} vscode=code folder hex
  [[ $# -le 1 && $name =~ ^[a-z][a-z0-9-]{0,47}$ && $name != *- ]] ||
    fail "Use 1–48 lowercase letters (a–z), digits, or internal hyphens. Start with a letter."
  [[ ! -e $name && ! -L $name ]] || fail "$name already exists. Choose another name or open the existing folder in VS Code."
  if ! command -v docker >/dev/null; then
    export PATH="$HOME/.rd/bin:$HOME/.docker/bin:/Applications/Docker.app/Contents/Resources/bin:$PATH"
  fi
  command -v docker >/dev/null || fail "Start Docker Desktop or Rancher Desktop with dockerd (moby) and add docker to PATH."
  [[ $(docker info --format '{{.OSType}}') == linux ]] ||
    fail "Start Docker Desktop with Linux containers or Rancher Desktop with dockerd (moby). Check docker context ls."
  if ! command -v code >/dev/null; then
    vscode="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
    [[ -x $vscode ]] || vscode="$HOME/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
    [[ -x $vscode ]] || fail "In VS Code, run Shell Command: Install 'code' command in PATH."
  fi
  folder="$(pwd -P)/$name"
  [[ $folder != *,* ]] || fail "Choose a folder path without commas for Docker."
  "$vscode" --install-extension ms-vscode-remote.remote-containers
  mkdir "$name"
  cd "$name"
    mkdir .devcontainer
  cat > .devcontainer/.dockerignore <<'END_AGENT_KIT'
*
END_AGENT_KIT
  cat > .devcontainer/Dockerfile <<'END_AGENT_KIT'
FROM jdxcode/mise:2026.10.4-debian@sha256:2fb7fa9a4120333531a8a70296d4ea152ffd3e7658dcf29ac75774a7d78dec24
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    gh openssh-client procps less xz-utils unzip zstd jq ripgrep \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --uid 1000 --shell /bin/bash dev \
    && install -d -m 700 -o dev -g dev /home/dev/.kit /home/dev/.kit/mise
ENV MISE_DATA_DIR=/home/dev/.kit/mise \
    MISE_CONFIG_DIR=/home/dev/.kit/config/mise \
    MISE_CACHE_DIR=/home/dev/.cache/mise \
    MISE_STATE_DIR=/home/dev/.kit/state/mise \
    PATH="/home/dev/.kit/mise/shims:${PATH}" \
    XDG_CONFIG_HOME=/home/dev/.kit/config \
    GH_CONFIG_DIR=/home/dev/.kit/config/gh \
    CODEX_HOME=/home/dev/.kit/codex \
    CLAUDE_CONFIG_DIR=/home/dev/.kit/claude \
    COPILOT_HOME=/home/dev/.kit/copilot \
    WRANGLER_SEND_METRICS=false
USER dev
END_AGENT_KIT
  cat > .devcontainer/devcontainer.json <<'END_AGENT_KIT'
{
  "name": "Agent Kit • ${localWorkspaceFolderBasename}",
  "build": { "dockerfile": "Dockerfile" },
  "workspaceMount": "source=${localWorkspaceFolder},target=/workspaces/${localWorkspaceFolderBasename},type=bind",
  "workspaceFolder": "/workspaces/${localWorkspaceFolderBasename}",
  "remoteUser": "dev",
  "init": true,
  "mounts": [
    "source=agent-kit-${devcontainerId},target=/home/dev/.kit,type=volume",
    "source=${localWorkspaceFolder}/.devcontainer,target=/workspaces/${localWorkspaceFolderBasename}/.devcontainer,type=bind,readonly"
  ],
  "containerEnv": {
    "AGENT_KIT_CONTAINER": "1",
    "GIT_CONFIG_GLOBAL": "/home/dev/.kit/config/git/config",
    "GIT_CONFIG_COUNT": "2",
    "GIT_CONFIG_KEY_0": "credential.helper",
    "GIT_CONFIG_VALUE_0": "",
    "GIT_CONFIG_KEY_1": "credential.https://github.com.helper",
    "GIT_CONFIG_VALUE_1": "!gh auth git-credential"
  },
  "postCreateCommand": ["bash", ".devcontainer/kit", "prepare"],
  "waitFor": "postCreateCommand",
  "forwardPorts": [8787, 1455],
  "portsAttributes": {
    "8787": { "label": "Project preview", "onAutoForward": "notify" },
    "1455": { "label": "Codex OAuth", "onAutoForward": "silent" }
  }
}
END_AGENT_KIT
  cat > .devcontainer/interview.md <<'END_AGENT_KIT'
You are my development partner in a VS Code Dev Container with mise, Git, and the GitHub CLI. Follow the shared language rules in AGENTS.md throughout the interview. Default to English. If I write in another language without giving a preference, ask once in that language whether to keep the conversation and project work in English. Honor any explicit choice without asking again.

Open with just this question, before running commands.

> What would you like to build? A rough idea is enough.

## Understand the idea

Read my whole answer, even if it is long or unstructured. Summarize the goal briefly and suggest one useful thing we could build first. Ask one short follow-up at a time. Skip anything I have already answered. Aim for six follow-ups or fewer. If I say “choose for me,” suggest sensible local defaults and state your assumptions. If this folder already contains application code, inspect it before proposing changes and ask what I want to do next.

Focus on decisions that affect the first version.

- **People and purpose.** Who will use it? What is the smallest task they should be able to finish?
- **Runtime.** Does it need a website, API, CLI, mobile app, scheduled job, WebSocket, or long-running process? What has to work locally? Do I have preferences for languages, tools, or frameworks?
- **Data.** What needs to persist? Ask about sign-in, privacy, files, storage region, backups, or database requirements only when relevant.
- **Hosting.** Does it need to be online? Consider access, expected traffic, cold starts, budget, and whether a payment card is acceptable. For experiments, assume no fixed monthly costs unless I say otherwise.
- **Delivery.** Should we keep Git local, create a private GitHub repository, or use an existing one? Confirm the owner and visibility. Ask whether I need manual deployment, previews, or deployment from a protected branch.

For sensitive data or automation, separate what is essential now from what can wait. Use established authentication and test that users cannot access each other's data. Use synthetic test data. Keep my original description and personal details out of the repository. Minimize permissions and data sent to third parties. Plan for confirmation and undo where external changes are involved. For scheduled work, account for time zones and prevent duplicate actions.

## Recommend a plan

Choose a small solution that fits the constraints. Keep language, framework, and hosting decisions open. If hosting matters, compare your recommendation with one credible alternative on cost, limits, and portability. Check current prices against official sources or flag what still needs verification.

A local tool may need no hosting. A static site could use GitHub Pages or Netlify. Server-rendered apps may suit Vercel. For APIs, consider a container, a managed backend, or a service such as Cloudflare Workers. Check execution time limits and storage guarantees for background jobs.

Summarize what we will build, which tools we will use, how we will store data and test the result, and how Git and hosting will work. Ask for approval of the local work as a whole.

## Build and verify

After I approve, read AGENTS.md and build a working first version in this folder.

1. Choose a starter if it fits. Run `bash kit init` with `site`, `service`, `python`, or `worker`. Otherwise use `mise use --pin` to select tools and define `dev` and `check` tasks.
2. Adapt the code to the idea. Pin versions and run the checks. Demonstrate one complete user flow.
3. Write PROJECT.md with the goal, scope, decisions, agreed language preferences, test steps, potential costs, and one next step. Update README.md with the actual commands.
4. If I want deployment, prepare the chosen provider's build and runtime configuration, test the build, and document rollback. Get approval before enabling automatic production releases.

When GitHub access is needed, let me sign in myself with `bash kit github` in a separate terminal. Never ask for secrets or login codes in chat. Review what will leave the computer. Ask separately before pushing code, publishing, creating remote resources, or incurring costs. Name the destination and mention if a push can trigger deployment.

If I approve, verify the remote branch and deployed URL where applicable. Otherwise give me the exact next commands. Report local tests, dry runs, and live deployments separately.
END_AGENT_KIT
  cat > .devcontainer/kit <<'END_AGENT_KIT'
#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."

fail() { printf '%s\n' "$*" >&2; exit 1; }

# Host channels VS Code forwards into the container. Agents start without them, so they
# can't use the host's SSH keys, Git credentials, or browser.
agent_env() {
  local name unset=()
  for name in $(compgen -e); do
    case $name in
      SSH_AUTH_SOCK|SSH_ASKPASS|GIT_ASKPASS|GPG_AGENT_INFO|BROWSER|DISPLAY|WAYLAND_DISPLAY|\
      VSCODE_GIT_*|VSCODE_IPC_HOOK_CLI|REMOTE_CONTAINERS*) unset+=(-u "$name") ;;
    esac
  done
  env "${unset[@]}" "$@"
}

# GIT_CONFIG_GLOBAL points at this project's volume, so the host .gitconfig that VS Code
# copies in is ignored. Keep only the host's name and email as a starting identity.
import_identity() {
  local name email
  mkdir -p "$(dirname "$GIT_CONFIG_GLOBAL")"
  touch "$GIT_CONFIG_GLOBAL"
  [[ -z $(git config --global user.email || true) ]] || return 0
  name=$(git config --file "$HOME/.gitconfig" user.name 2>/dev/null || true)
  email=$(git config --file "$HOME/.gitconfig" user.email 2>/dev/null || true)
  if [[ -n $name && -n $email ]]; then
    git config --global user.name "$name"
    git config --global user.email "$email"
  fi
}

prepare() {
  umask 077
  mkdir -p "$GH_CONFIG_DIR" "$CODEX_HOME" "$CLAUDE_CONFIG_DIR" "$COPILOT_HOME" "$MISE_CONFIG_DIR"
  if [[ ! -e .git ]]; then
    git init --initial-branch=main
  fi
  # Earlier versions set the helper in .git/config, which breaks git on the host.
  # devcontainer.json now sets it through GIT_CONFIG_* for the container only.
  if [[ $(git config --local --get-all credential.https://github.com.helper 2>/dev/null || true) == $'\n!gh auth git-credential' ]]; then
    git config --local --unset-all credential.https://github.com.helper
  fi
  import_identity
  echo "Git is ready. If the menu does not open, run bash kit start."
}

interview() {
  local choice=${1:-} cli spec prompt
  if [[ -z $choice ]]; then
    printf '\n  Agent Kit  /  %s\n\n' "${PWD##*/}"
    printf '  1  Codex\n  2  Claude Code\n  3  GitHub Copilot CLI\n  4  Continue without an agent\n\n'
    printf 'Sign in with the provider you choose. Usage charges may apply.\n'
    read -r -p 'Choose an option [1–4, Enter for Codex] ' choice
  fi
  case $choice in
    ''|1|codex) cli=codex; spec=codex@0.178.0 ;;
    2|claude) cli=claude; spec=claude@2.1.351 ;;
    3|copilot) cli=copilot; spec=copilot@1.0.128 ;;
    4|skip) echo 'Run bash kit start when you are ready. See README.md for available templates.'; return 0 ;;
    *) fail 'Invalid option. Run bash kit start to try again.' ;;
  esac
  if ! command -v "$cli" >/dev/null; then
    echo "Installing $spec in this project's Docker volume with mise."
    mise use --global --pin "$spec"
  fi
  import_identity
  "$cli" --version
  if [[ -f PROJECT.md ]]; then
    prompt="Read AGENTS.md and PROJECT.md. Briefly summarize what works and suggest one next step. Ask me before making changes. Follow the language preferences in AGENTS.md and PROJECT.md. If I write in another language without giving a preference, ask once in that language whether to keep the conversation and project work in English."
  else
    prompt=$(cat .devcontainer/interview.md)
  fi
  if [[ $cli == copilot ]]; then
    agent_env copilot -i "$prompt"
  else
    agent_env "$cli" "$prompt"
  fi
}

github() {
  local owner id repo answer
  if ! gh auth status -h github.com >/dev/null 2>&1; then
    echo 'Sign in through your browser. GitHub CLI may request access to multiple repositories.'
    echo 'For an existing repository, you can cancel and run gh auth login --with-token instead.'
    gh auth login --hostname github.com --git-protocol https --web
  fi
  read -r owner id < <(gh api user --jq '[.login, (.id|tostring)] | @tsv')
  import_identity
  printf 'Signed in as %s. Current Git identity for this project\n' "$owner"
  git config --global user.name || true
  git config --global user.email || true
  read -r -p "Use $owner and the GitHub noreply address for this project? [Y/n] " answer
  case $answer in
    ''|y|Y|yes|Yes|YES)
      git config --global user.name "$owner"
      git config --global user.email "$id+$owner@users.noreply.github.com"
      ;;
  esac
  if git remote get-url origin >/dev/null 2>&1; then
    echo 'Keeping the existing origin. Run git remote get-url origin to check its URL.'
    return 0
  fi
  read -r -p 'Create a new private repo [n], connect an existing repo [e], or just sign in [Enter]? ' answer
  case $answer in
    n)
      repo="$owner/${PWD##*/}"
      read -r -p "Create the private repository $repo on GitHub? Type yes to continue. " answer
      [[ $answer == yes ]] || return 0
      gh repo create "$repo" --private
      git remote add origin "https://github.com/$repo.git"
      ;;
    e)
      read -r -p 'GitHub repository (owner/name) ' repo
      [[ $repo =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*/[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ ]] || fail 'Invalid repository name.'
      gh repo view "$repo" --json nameWithOwner,visibility
      read -r -p 'Set this repository as origin? [y/N] ' answer
      [[ $answer == y || $answer == Y || $answer == yes ]] || return 0
      git remote add origin "https://github.com/$repo.git"
      git fetch origin
      ;;
    *) return 0 ;;
  esac
  echo 'No code has been pushed. Check git status and the origin URL before committing and pushing.'
}

doctor() {
  for cmd in git gh mise codex claude copilot node uv; do
    if command -v "$cmd" >/dev/null; then
      "$cmd" --version | head -n 1 || true
    else
      echo "$cmd is not installed"
    fi
  done
  git status --short --branch
  git remote
  if gh auth status -h github.com >/dev/null 2>&1; then echo 'Signed in to GitHub.'; else echo 'Not signed in to GitHub.'; fi
}

[[ ${AGENT_KIT_CONTAINER:-} == 1 ]] || fail 'Open the folder in VS Code and run Dev Containers: Reopen in Container.'
case ${1:-start} in
  prepare) prepare ;;
  auto)
    [[ ! -f .git/agent-kit-started ]] || exit 0
    trap 'echo "Setup stopped. Run bash kit start to try again."; read -r -p "Press Enter to close." _ || true' ERR
    interview
    touch .git/agent-kit-started
    ;;
  start) interview "${2:-}"; touch .git/agent-kit-started ;;
  github) github ;;
  init) bash .devcontainer/scaffold.sh "${2:-}" ;;
  doctor) doctor ;;
  *) fail 'Run bash kit with start [codex|claude|copilot], github, init [site|service|python|worker], or doctor.' ;;
esac
END_AGENT_KIT
  cat > .devcontainer/scaffold.sh <<'END_AGENT_KIT'
#!/usr/bin/env bash
# Generate a small working project. Never merge with an existing app.
set -euo pipefail
kind=${1:-}
name=${PWD##*/}
[[ $name =~ ^[a-z][a-z0-9-]{0,47}$ && $name != *- ]] || { echo "Restore the original project folder name and try again."; exit 1; }
case $kind in
  site|service|python|worker) ;;
  *) echo 'Run bash kit init with one of site, service, python, or worker.'; exit 1 ;;
esac
for path in mise.toml .mise.toml mise.lock pyproject.toml uv.lock app.py test_app.py \
    Dockerfile .dockerignore docs package.json package-lock.json src test wrangler.jsonc wrangler.toml wrangler.json; do
  if [[ -e $path || -L $path ]]; then
    echo "$path already exists. Stopping to protect your project." >&2
    exit 1
  fi
done

site() {
  mise use --pin python@3.13
  mkdir docs
  cat > docs/index.html <<HTML
<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$name</title>
<style>
  body { margin: 0; background: #f8f6ef; color: #173c36; font: 1.15rem/1.6 system-ui, sans-serif }
  main { max-width: 46rem; margin: 22vh auto; padding: 2rem; overflow-wrap: anywhere }
  h1 { font-size: clamp(2.4rem, 8vw, 5rem); line-height: 1.1; letter-spacing: -.05em; margin: .25em 0 }
  small { font-weight: 650; color: #226754; letter-spacing: .16em }
</style>
<main>
  <small>FIRST DRAFT</small>
  <h1>$name</h1>
  <p>Your site is running. Edit <code>docs/index.html</code> and refresh this page.</p>
</main>
</html>
HTML
  cat >> mise.toml <<'TOML'

[tasks.dev]
run = "python -m http.server 8787 --bind 0.0.0.0 --directory docs"

[tasks.check]
run = "test -s docs/index.html && grep -qi '<title>' docs/index.html"
TOML
}

python_project() {
  mise use --pin python@3.13 uv@0.13.16
  cat > pyproject.toml <<TOML
[project]
name = "$name"
version = "0.1.0"
requires-python = ">=3.13,<3.14"
TOML
  if [[ $kind == service ]]; then
    echo 'dependencies = ["fastapi>=0.115,<1", "uvicorn>=0.34,<1"]' >> pyproject.toml
    cat > app.py <<'PY'
from fastapi import FastAPI

app = FastAPI()


@app.get("/")
def index():
    return {"message": "Service is running"}


@app.get("/healthz")
def health():
    return {"ok": True}
PY
    cat > test_app.py <<'PY'
import unittest
from app import health


class TestHealth(unittest.TestCase):
    def test_ready(self):
        self.assertEqual(health(), {"ok": True})
PY
    cat > .dockerignore <<'IGNORE'
*
!pyproject.toml
!uv.lock
!app.py
IGNORE
    cat > Dockerfile <<'DOCKER'
FROM python:3.13-slim
WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PORT=8787
COPY pyproject.toml uv.lock ./
RUN pip install --no-cache-dir uv==0.13.16 && uv sync --frozen --no-dev --no-install-project --no-cache
COPY app.py .
USER 10001:10001
EXPOSE 8787
CMD ["sh", "-c", "exec .venv/bin/uvicorn app:app --host 0.0.0.0 --port \"$PORT\""]
DOCKER
    cat >> mise.toml <<'TOML'

[tasks.dev]
run = "uv run --locked uvicorn app:app --reload --host 0.0.0.0 --port 8787"
TOML
  else
    echo 'dependencies = []' >> pyproject.toml
    cat > app.py <<'PY'
def greet(name):
    return f"Hello, {name}!"


if __name__ == "__main__":
    print(greet("world"))
PY
    cat > test_app.py <<'PY'
import unittest
from app import greet


class TestGreeting(unittest.TestCase):
    def test_name(self):
        self.assertEqual(greet("Ada"), "Hello, Ada!")
PY
    cat >> mise.toml <<'TOML'

[tasks.dev]
run = "uv run --locked python app.py"
TOML
  fi
  cat >> mise.toml <<'TOML'

[tasks.check]
run = "uv run --locked python -m unittest -v"
TOML
  uv lock
}

worker() {
  mise use --pin node@24
  mkdir src test
  cat > package.json <<JSON
{
  "name": "$name",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "wrangler dev --ip 0.0.0.0 --port 8787",
    "test": "node --test",
    "check": "npm test && wrangler deploy --dry-run",
    "deploy": "npm run check && wrangler deploy"
  },
  "devDependencies": { "wrangler": "4.175.0" }
}
JSON
  cat > wrangler.jsonc <<JSON
{
  "name": "$name",
  "main": "src/index.js",
  "compatibility_date": "2025-12-01"
}
JSON
  cat > src/index.js <<'JS'
export default {
  async fetch(request) {
    const { pathname } = new URL(request.url);
    if (pathname === "/healthz") return Response.json({ ok: true });
    if (pathname === "/") return new Response("Service is running");
    return new Response("Not found", { status: 404 });
  },
};
JS
  cat > test/index.test.js <<'JS'
import test from "node:test";
import assert from "node:assert/strict";
import worker from "../src/index.js";

test("health and routing", async () => {
  const request = path => worker.fetch(new Request("https://example.test" + path));
  assert.deepEqual(await (await request("/healthz")).json(), { ok: true });
  assert.equal((await request("/missing")).status, 404);
});
JS
  cat >> mise.toml <<'TOML'

[tasks.dev]
run = "npm run dev"

[tasks.check]
run = "npm run check"
TOML
  npm install --no-audit --no-fund
}

case $kind in
  site) site ;;
  python|service) python_project ;;
  worker) worker ;;
esac
mise run check
printf '\nYour %s project is ready. Run mise run dev to start it.\n' "$kind"
END_AGENT_KIT
  cat > .gitattributes <<'END_AGENT_KIT'
* text=auto
kit text eol=lf
.devcontainer/kit text eol=lf
*.sh text eol=lf
*.mjs text eol=lf
Dockerfile text eol=lf
END_AGENT_KIT
  cat > .gitignore <<'END_AGENT_KIT'
node_modules/
.wrangler/
.dev.vars*
.env*
!.env.example
!.dev.vars.example
.npmrc
*.key
*.pem
*.p12
*.log
.DS_Store
dist/
coverage/
.agent/
.claude/
.codex/
.copilot/
.vscode/*
!.vscode/tasks.json

*.local.toml
.venv/
__pycache__/
*.sqlite*
*.db
data/
.envrc
*.local.md
END_AGENT_KIT
  mkdir .vscode
  cat > .vscode/tasks.json <<'END_AGENT_KIT'
{
  "version": "2.0.0",
  "tasks": [
    {
      "label": "Agent Kit • Start project interview",
      "type": "process",
      "command": "bash",
      "args": [".devcontainer/kit", "auto"],
      "runOptions": { "runOn": "folderOpen" },
      "presentation": { "reveal": "always", "panel": "dedicated", "focus": true, "showReuseMessage": false, "close": true },
      "problemMatcher": []
    },
    {
      "label": "Agent Kit • Choose an agent",
      "type": "process",
      "command": "bash",
      "args": [".devcontainer/kit", "start"],
      "presentation": { "reveal": "always", "focus": true, "panel": "dedicated" },
      "problemMatcher": []
    }
  ]
}
END_AGENT_KIT
  cat > AGENTS.md <<'END_AGENT_KIT'
# Agent instructions

## Language

Use English by default for reasoning, plans, explanations, and replies. Write project content in English too, including identifiers, comments, tests, interface text, documentation, commits, and pull requests.

If the user writes in another language and has not already stated a preference, ask once in that language, before continuing with the task.

> Should I keep working and replying in English and write the project in English, or would you prefer a different language for either?

Let the user set separate preferences for the conversation and the project. Follow explicit instructions immediately, without asking again. Keep English for anything they leave unspecified. A request to translate a particular string, document, or interface applies only to that item. Quoted text, code, and logs do not signal a change of language.

Respect the latest explicit preference across agents and sessions. When updating `PROJECT.md`, record only the agreed working languages so another agent can pick up where you left off. Do not store the user's original messages or personal details.

## Working in this project

- Read `PROJECT.md` if it exists. Preserve the user's changes and build on earlier decisions. Start or resume the project interview with `bash kit start`.
- `.devcontainer/` is read-only in the container. If the environment needs a change, such as a system package, port, or mount, describe the change and let the user apply it on the host and rebuild.
- Work inside the Dev Container. Use mise to pin runtimes and tools. Review `mise.toml` before trusting it. Use `mise install`, `mise run dev`, and `mise run check` when the project defines them.
- Keep changes focused. Explain non-obvious constraints in comments and let clear names convey what the code does.
- Test the behavior you change. Add a regression test when useful and keep instructions in sync with the code.

## GitHub and external changes

- This repository uses the GitHub CLI (`gh`) as its HTTPS credential helper for github.com. Use `git` to push and `gh pr create` for pull requests.
- If authentication is missing or GitHub returns 401 or 403, pause the affected action. Ask the user to check access and run `bash kit github` in their terminal. Never search for alternative credentials.
- Git in the container ignores the host's Git configuration and credentials. Only `gh` answers for github.com. Don't work around this with SSH, other credential helpers, or tokens in URLs.
- Keep sign-in in the user's terminal. Never ask for secrets in chat, read tokens, private keys, or session files, or commit credentials. Use placeholders in examples.
- Review staged changes before committing. Never force-push. Before a push, deployment, remote change, purchase, or deletion, explain the target, account, visibility, and any cost. Get the user's approval before proceeding.
END_AGENT_KIT
  cat > CLAUDE.md <<'END_AGENT_KIT'
@AGENTS.md
END_AGENT_KIT
  cat > README.md <<'END_AGENT_KIT'
# Your new project

Open this folder in a VS Code Dev Container. If the agent menu doesn't appear, run `bash kit start` in the container terminal.

Choose Codex, Claude Code, or GitHub Copilot CLI and sign in. Describe the idea as you would to a colleague. Use made-up examples for private data and keep secrets out of chat. The agent will suggest a first version and ask for approval before building it. You can ask it to choose the tools and keep everything local.

English is the default. If you write in another language, the agent will ask once about your language preferences unless you've already set them. You can use one language for the conversation and another for the project. The agent records agreed preferences and decisions in `PROJECT.md` so you can switch agents later.

## Start without an agent

Choose one template in a fresh project, or select your own tools with `mise use --pin`.

| Command | Creates | Where it can run |
| --- | --- | --- |
| `bash kit init site` | HTML in `docs/` with a local Python server | Any static host |
| `bash kit init service` | FastAPI service, uv, tests, and a Dockerfile | Container hosts that supply a `PORT` environment variable |
| `bash kit init python` | Python program with uv and a test | Your computer |
| `bash kit init worker` | HTTP API with Node.js tooling and Wrangler | Cloudflare Workers |

The templates pin tools in `mise.toml` and run their checks. Use `mise run dev` to start the project and `mise run check` to repeat the checks. Open port 8787 in the VS Code **Ports** panel for web projects.

After cloning an existing project, review `mise.toml` and run `mise install`. If the project has a `package-lock.json`, run `npm ci` as well. Use `bash kit doctor` to check tools, Git status, and GitHub sign-in.

## Connect GitHub

Run `bash kit github` in a separate container terminal. You can use your GitHub noreply address for this project's commits. Choose whether to create a private repository, connect an existing one, or just sign in.

Check the destination, visibility, and any existing history. For an empty remote on `main`, review and stage files selectively.

```bash
git status --short
git add -i
git diff --cached
```

In `git add -i`, choose **add untracked** for new files. Include lockfiles and exclude credentials. Once you've reviewed the staged changes and confirmed the destination, you can publish the first commit.

```bash
git commit -m "Initial project"
git push -u origin main
```

This repository uses the GitHub CLI for HTTPS authentication in the container. A push can trigger any deployment workflow already configured on the remote.

## Deployment options

**Static site.** For GitHub Pages, open **Settings → Pages** in the repository. Choose the `main` branch and `/docs` folder. Check who will be able to view the site before publishing it.

**HTTP service.** The service reads `PORT` and exposes `/healthz`. Stop the local development server first. From the project folder on the host computer, build and run the image.

```bash
docker build -t my-service .
docker run --rm -p 127.0.0.1:8787:8787 my-service
```

Visit [the health endpoint](http://localhost:8787/healthz). If you add application files, update `Dockerfile` and `.dockerignore` to include them. Choose a provider that can build from this Dockerfile.

**Cloudflare Worker.** Run `npm run check` for a dry run without an account. Check the name in `wrangler.jsonc`, sign in with `npx wrangler login --device`, and verify the account with `npx wrangler whoami`. **`npm run deploy` publishes the Worker.**

## Keep credentials private

This project's Docker volume stores tool settings and sign-ins. The agent shares your container user account and may have access to those credentials. Review each tool request. The approval rules in [AGENTS.md](AGENTS.md) guide agent behavior and do not enforce permissions.

`.devcontainer/` is read-only in the container. To change the container setup, edit those files on your computer and rebuild. Agents start without the SSH agent, Git credentials, and browser that VS Code forwards from your computer, and Git in the container only uses `gh` for github.com.

The agent can still write Git hooks and settings in `.git/` and tasks in `.vscode/`. Git and VS Code can run those on your computer if you use them outside the container. Check changes to those folders first.
END_AGENT_KIT
  cat > kit <<'END_AGENT_KIT'
#!/usr/bin/env bash
# Shortcut for bash kit. The real script is .devcontainer/kit, which is read-only in the container.
exec bash "$(dirname "$0")/.devcontainer/kit" "$@"
END_AGENT_KIT
  chmod +x kit .devcontainer/kit
  hex=$(printf '%s' "$folder" | od -An -v -tx1 | tr -d '[:space:]')
  printf '\nOpening %s in VS Code. Review the workspace and the automatic task before approving them.\n' "$folder"
  printf 'If the menu does not open, run bash kit start in the container terminal.\n'
  "$vscode" --new-window --folder-uri "vscode-remote://dev-container+$hex/workspaces/$name"
}

start_project "$@"
