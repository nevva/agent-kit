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
