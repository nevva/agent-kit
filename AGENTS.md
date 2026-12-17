# Working on Agent Kit

Follow the **Language** section in [template/AGENTS.md](template/AGENTS.md) for this repository too. Keep that file as the shared source of language and coding conventions for generated projects. Honor explicit user preferences for the conversation and the project separately.

## Editing the launchers

- Edit the host scripts in `bootstrap/` and the generated project in `template/`. Keep the Bash and PowerShell paths equivalent.
- Run `python3 build.py` after source changes. Include both generated launchers in the same commit.
- Run `python3 tests/test_launch.py -v` and check whether PowerShell tests ran. For template changes, follow the container test instructions in README.md.
- Keep project setup independent of any particular stack or hosting provider. Check that the selected agent can start a new project and resume from `PROJECT.md`.
- Never put credentials, private prompts, or local configuration into the template. Both launchers embed every file in that directory.
