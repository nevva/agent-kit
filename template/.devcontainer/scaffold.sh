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
