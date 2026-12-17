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
