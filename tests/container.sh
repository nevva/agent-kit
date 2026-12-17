#!/usr/bin/env bash
# Run in the Dev Container created from template/ or a generated project.
set -euo pipefail
[[ ${AGENT_KIT_CONTAINER:-} == 1 ]] || { echo 'Run in the container.'; exit 1; }
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
for kind in site python service worker; do
  mkdir "$scratch/$kind"
  cp -R kit .devcontainer "$scratch/$kind/"
  (
    cd "$scratch/$kind"
    bash kit prepare
    test "$(git branch --show-current)" = main
    bash kit init "$kind"
    test -s mise.toml
    if bash kit init "$kind"; then
      echo "Overwrote $kind" >&2
      exit 1
    fi
    if [[ $kind == python ]]; then
      mise run dev | grep -q 'Hello, world!'
      exit
    fi
    url=http://127.0.0.1:8787/healthz
    expected='"ok":true'
    if [[ $kind == site ]]; then
      url=http://127.0.0.1:8787/
      expected='<title>site</title>'
    fi
    setsid mise run dev >"$scratch/$kind.log" 2>&1 &
    pid=$!
    trap 'kill -- -"$pid" 2>/dev/null || true; wait "$pid" || true' EXIT
    curl --noproxy '*' --fail --silent --retry 20 --retry-connrefused --retry-delay 1 "$url" |
      grep -F "$expected" || { cat "$scratch/$kind.log"; exit 1; }
  )
done
