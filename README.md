# Agent Kit

Start a project in a VS Code Dev Container with one command. Choose Codex, Claude Code, or GitHub Copilot CLI, then describe what you want to build. The agent asks one question at a time, suggests a first version, and helps you build and test it.

You can start locally and decide on GitHub and hosting later.

## Quick start

Install **VS Code** and **Docker Desktop** with Linux containers, or use [Rancher Desktop with dockerd (moby)](https://docs.rancherdesktop.io/ui/preferences/container-engine/general/). Start the container engine. You can leave Git, mise, Node.js, Python, and the agent CLIs to the container.

Open a terminal in the folder where you keep your projects. Replace `my-app` with a new folder name.

**macOS · Terminal**

```bash
curl -fsSL https://raw.githubusercontent.com/nevva/agent-kit/v1.0.0/start.sh | bash -s -- my-app
```

**Windows · PowerShell**

```powershell
& ([scriptblock]::Create((irm -UseBasicParsing https://raw.githubusercontent.com/nevva/agent-kit/v1.0.0/start.ps1))) my-app
```

These commands run a downloaded script. You can [review the launchers](bootstrap/) and [project files](template/) first, or download [start.sh](start.sh) or [start.ps1](start.ps1) to run locally.

Use 1–48 lowercase letters (`a–z`), digits, or internal hyphens. Start with a letter. The launcher stops if the folder already exists.

## What happens next

1. **Open the container.** The launcher installs the VS Code Dev Containers extension and opens the new folder. Review the workspace and automatic task when VS Code prompts you. The first build may take a few minutes.
2. **Choose an agent.** Sign in with your provider. Usage charges may apply. If the menu doesn't appear, run `bash kit start` in the container terminal. You can also skip the agent and [choose a template](#starter-templates).
3. **Describe your idea.** A rough description is enough. Say “choose for me” if you want a recommendation. The agent asks about the people using the project, data, budget, and any hosting needs. Review the plan before it starts building.
4. **Try the first version.** The agent checks a working user flow, updates the README, and records decisions in `PROJECT.md`. A different agent can use that file to pick up where you left off.

The project starts with its own Git history on `main` and no remote. The launchers never push code, create cloud resources, or deploy an app.

### Language preferences

English is the default for the conversation and the project. If you write in another language, the agent asks once in that language whether to keep working in English. You can set the two preferences independently. For example, “Reply in French and keep the code, comments, and docs in English.” An explicit preference skips the question.

## Commands inside the container

| Command | Purpose |
| --- | --- |
| `bash kit start` | Choose an agent to start or resume the project. |
| `bash kit start claude` | Start a specific agent. You can also use `codex` or `copilot`. |
| `bash kit github` | Sign in, choose a Git identity for this project, and optionally create a private repo or connect an existing one. |
| `bash kit doctor` | Check installed tools, Git status, and GitHub sign-in. |
| `mise run dev` | Run the project once it has a dev task. Web templates use port 8787. |
| `mise run check` | Run the checks defined in `mise.toml`. |

## Starter templates

The Debian container comes with [mise](https://mise.jdx.dev/mise-cookbook/docker.html), Git, and the GitHub CLI. It installs the agent you select as a standalone binary. You choose the project runtime later.

The agent can set up a custom stack or use one of the following templates. To try a template yourself, run one command in a fresh project.

| Project | Command | What you get |
| --- | --- | --- |
| Static site | `bash kit init site` | HTML ready for GitHub Pages, Netlify, or another static host |
| HTTP service | `bash kit init service` | FastAPI, uv, tests, and a Dockerfile for a container host such as Render or Cloud Run |
| Local tool | `bash kit init python` | A Python program with uv and a test |
| Cloudflare Worker | `bash kit init worker` | An HTTP API with Node.js tooling, Wrangler, tests, and a deployment dry run |

See the [generated project README](template/README.md) for local development, GitHub setup, and deployment instructions. The [interview](template/.devcontainer/interview.md) asks the agent to compare hosting options based on cost, data storage, portability, and runtime needs.

## Credentials and permissions

- Your code lives in the local project folder. Tools, agent settings, and sign-ins persist across rebuilds in a Docker volume for that Dev Container. Treat the volume as sensitive. Deleting the project folder leaves the volume in place.
- Git in the container uses `gh` for github.com and no other credential helper. It ignores the host Git configuration that VS Code copies in, apart from your name and email. The setting lives in the container environment, so `.git/config` stays usable by Git on the host. Browser sign-in can grant access to multiple repositories. For an existing repo, you can use a fine-grained token limited to that repo with `gh auth login --with-token` in the terminal.
- `.devcontainer/` is read-only inside the container, so an agent can't change the container setup or add commands that VS Code runs on the host.
- `bash kit start` launches agents without the channels VS Code forwards from the host, such as the SSH agent, the Git credential bridge, and the browser opener. The sockets behind them stay in the container, though, and the agent runs as the same user as VS Code, so a determined agent could still find them. Agent Kit leaves the host Docker socket and browser profile unmounted.
- The agent can write to `.git/` and `.vscode/`. Git hooks, Git settings, and VS Code tasks there can run commands on the host if you use Git or open the folder in VS Code outside the container. Review changes to those folders before you do.
- The [shared instructions](template/AGENTS.md) tell agents to ask before external changes. Review tool requests and what you share with the provider. Keep secrets out of chat and source control.

## Troubleshooting

| Symptom | What to try |
| --- | --- |
| Docker is unavailable | Run `docker info` and `docker context ls` on the host. Select a local engine with access to the project folder. Use a path without commas. |
| VS Code opens a local folder | Run **Dev Containers: Reopen in Container** from the Command Palette, then `bash kit start` in the container terminal. This also works when reopening a project later. |
| Codex browser sign-in stalls | If your account allows device login, run `codex login --device-auth` inside the container, then `bash kit start codex`. |
| Setup stops partway through | Check the error and the files already created. Ask the agent to finish the setup in the existing folder. |

## Developing Agent Kit

### Sandbox spike

`tests/spike.sh` reports what the host forwards into a project's container. Copy it into a project, open a terminal in VS Code inside the container, and run `bash spike.sh`. It needs a VS Code terminal because `devcontainer exec` doesn't forward host channels. The report lists names, paths, and counts, but no secrets or usernames.


Edit `bootstrap/` and `template/`, then regenerate both standalone launchers and run the offline tests.

```bash
python3 build.py
python3 tests/test_launch.py -v
```

Commit the generated `start.sh` and `start.ps1` with the source changes. The PowerShell script embeds the files as Base64 to preserve UTF-8 and LF line endings in Windows PowerShell. Tests use simulated host commands to check the project files, VS Code URI, Git setup, and agent arguments. Install `pwsh` to include the PowerShell tests.

With Docker and the Dev Container CLI, you can also run the templates in a disposable copy.

```bash
project="$(mktemp -d)/demo"
cp -R template "$project"
cp tests/container.sh "$project/"
devcontainer up --workspace-folder "$project"
devcontainer exec --workspace-folder "$project" bash container.sh
```

The test downloads tools and dependencies, checks local HTTP responses, and runs a Wrangler dry run. It requires no agent accounts. Stop the test container when you finish.

Agent Kit draws on [devcontainer-agents-base](https://github.com/nevva/devcontainer-agents-base) for shared agent instructions and GitHub access, and [devcontainer-features](https://github.com/nevva/devcontainer-features) for optional tooling ideas.
