"""Bundle the same reviewable project into two standalone launchers."""
from base64 import b64encode
from pathlib import Path
import shlex

root = Path(__file__).resolve().parent
template = root / "template"
bash, ps = [], []
for path in sorted(template.rglob("*")):
    if ".git" in path.parts:
        continue
    name = path.relative_to(template).as_posix()
    assert "'" not in name and not path.is_symlink()
    if path.is_dir():
        bash.append(f"  mkdir {shlex.quote(name)}")
        ps.append(f"$null = [IO.Directory]::CreateDirectory((Join-Path $Folder '{name}'))")
        continue
    raw = path.read_bytes()
    source = raw.decode("utf8")
    assert source.endswith("\n") and "\r" not in source and "END_AGENT_KIT" not in source
    bash.append(f"  cat > {shlex.quote(name)} <<'END_AGENT_KIT'\n{source}END_AGENT_KIT")
    payload = b64encode(raw).decode("ascii")
    ps.append(f"[IO.File]::WriteAllBytes((Join-Path $Folder '{name}'), [Convert]::FromBase64String('{payload}'))")

for launcher, lines in [("start.sh", bash), ("start.ps1", ps)]:
    stub = (root / "bootstrap" / launcher).read_text(encoding="utf8")
    result = stub.replace("# TEMPLATE", "\n".join(lines))
    (root / launcher).write_bytes(result.encode("utf8"))
