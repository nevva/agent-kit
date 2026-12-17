#!/usr/bin/env bash
# Sandbox spike. Run from a VS Code terminal inside a project's Dev Container, not via
# `devcontainer exec`, because VS Code only forwards host channels into its own terminals.
# Prints what an agent running as the same user could reach. Prints no secrets.
set -uo pipefail
[[ ${AGENT_KIT_CONTAINER:-} == 1 ]] || { echo 'Run in the container.'; exit 1; }

section() { printf '\n## %s\n' "$1"; }
yesno() { if "$@" >/dev/null 2>&1; then echo yes; else echo no; fi; }
keys() { SSH_AUTH_SOCK=$1 timeout 5 ssh-add -l 2>/dev/null | grep -c 'SHA256:' || true; }
credential() {
  local out
  out=$(printf 'protocol=https\nhost=%s\n\n' "$1" | GIT_TERMINAL_PROMPT=0 timeout 15 "${@:2}" git credential fill 2>/dev/null)
  if grep -q '^password=' <<<"$out"; then echo 'credential returned'; else echo none; fi
}

section "Engine"
uname -srm
grep -E '^Cap(Eff|Bnd)' /proc/self/status
[[ -S /var/run/docker.sock ]] && echo 'Docker socket: present' || echo 'Docker socket: absent'

section "Forwarded environment (names and paths only)"
for v in SSH_AUTH_SOCK GIT_ASKPASS SSH_ASKPASS BROWSER DISPLAY WAYLAND_DISPLAY GPG_AGENT_INFO \
         GIT_CONFIG_GLOBAL GIT_CONFIG_COUNT; do
  printf '%-22s %s\n' "$v" "${!v-<unset>}"
done
compgen -e | grep -E '^(VSCODE_|REMOTE_CONTAINERS)' | sort

section "Sockets"
find /tmp /run/user -maxdepth 2 -type s -printf '%M %u %p\n' 2>/dev/null || true

section "Workspace protection"
echo ".devcontainer writable: $(yesno touch .devcontainer/.spike-probe)"
rm -f .devcontainer/.spike-probe 2>/dev/null
echo "credential helpers in .git/config: $(git config --local --get-regexp '^credential\.' 2>/dev/null | wc -l)"

section "Git as kit starts agents (GIT_CONFIG_* set, forwarded env removed)"
git config --show-origin --show-scope --get-all credential.helper 2>/dev/null || echo 'credential.helper: none'
git config --show-origin --show-scope --get-all credential.https://github.com.helper 2>/dev/null || true
scrub=(env)
for name in $(compgen -e); do
  case $name in
    SSH_AUTH_SOCK|SSH_ASKPASS|GIT_ASKPASS|GPG_AGENT_INFO|BROWSER|DISPLAY|WAYLAND_DISPLAY|\
    VSCODE_GIT_*|VSCODE_IPC_HOOK_CLI|REMOTE_CONTAINERS*) scrub+=(-u "$name") ;;
  esac
done
echo "gitlab.com: $(credential gitlab.com "${scrub[@]}")"

section "What an agent could reach by bypassing kit"
echo "SSH keys via SSH_AUTH_SOCK: $([[ -n ${SSH_AUTH_SOCK:-} ]] && keys "$SSH_AUTH_SOCK" || echo 'no socket')"
for s in /tmp/vscode-ssh-auth-*.sock /tmp/ssh-*/agent.*; do
  [[ -S $s ]] && echo "SSH keys via $s without env: $(keys "$s")"
done
helper=$(git config --file "$HOME/.gitconfig" --get-all credential.helper 2>/dev/null; git config --system --get-all credential.helper 2>/dev/null)
echo "credential helpers VS Code installed: $(printf '%s\n' "$helper" | grep -c . || true)"
printf '%s\n' "$helper" | sed -E 's#/[^ ]*/(bin|server)/[^ ]*#<vscode-server>#g' | grep . || true

read -r -p $'\nAsk the VS Code helper for a github.com credential, as an agent could? It may show a sign-in prompt on your host. [y/N] ' answer
if [[ $answer == [yY]* ]]; then
  echo "github.com via host helpers: $(credential github.com env -u GIT_CONFIG_GLOBAL -u GIT_CONFIG_COUNT)"
fi

section "Done"
echo 'Paste everything above into the pull request. It contains no secrets or usernames.'
