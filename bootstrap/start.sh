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
  # TEMPLATE
  chmod +x kit .devcontainer/kit
  hex=$(printf '%s' "$folder" | od -An -v -tx1 | tr -d '[:space:]')
  printf '\nOpening %s in VS Code. Review the workspace and the automatic task before approving them.\n' "$folder"
  printf 'If the menu does not open, run bash kit start in the container terminal.\n'
  "$vscode" --new-window --folder-uri "vscode-remote://dev-container+$hex/workspaces/$name"
}

start_project "$@"
