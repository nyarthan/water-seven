"""Raise Claude Code's local transcript retention without owning its settings file."""

import json
from pathlib import Path
from tempfile import TemporaryDirectory


# Covers even a 184-day calendar interval that crosses a clock change.
MIN_DAYS = 185
path = Path.home() / ".claude" / "settings.json"
path.parent.mkdir(mode=0o700, exist_ok=True)
if path.is_symlink():
    raise SystemExit(f"Refusing to replace symlink: {path}")

original = path.read_bytes() if path.exists() else None
settings = json.loads(original) if original is not None else {}
if not isinstance(settings, dict) or type(settings.get("cleanupPeriodDays", 0)) is not int:
    raise SystemExit(f"Unexpected Claude Code settings in {path}")
if settings.get("cleanupPeriodDays", 0) >= MIN_DAYS:
    raise SystemExit(0)

settings["cleanupPeriodDays"] = MIN_DAYS
with TemporaryDirectory(dir=path.parent) as temp:
    pending = Path(temp) / path.name
    with pending.open("w", encoding="utf-8") as output:
        pending.chmod(0o600)
        json.dump(settings, output, indent=2, ensure_ascii=False)
        output.write("\n")
    if path.is_symlink() or (path.read_bytes() if path.exists() else None) != original:
        raise SystemExit(f"Claude Code settings changed during activation: {path}")
    pending.replace(path)
