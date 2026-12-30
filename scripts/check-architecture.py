#!/usr/bin/env python3
"""Check known repository boundaries; not a replacement for module review."""
import re
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[1]
errors = []
files = [root / "flake.nix", root / "settings.nix"]
for directory in ("flake", "system", "home", "hosts", "lib"):
    files.extend((root / directory).rglob("*.nix"))

for path in files:
    text = path.read_text()
    relative = path.relative_to(root)
    if path.name == "hardware-configuration.nix":
        continue
    if relative.parts[0] in ("system", "home", "settings.nix"):
        if re.search(r"\b(?:fcclient|fcclientCore|fcproxy_port|omen-rs|HDMI-A-1|eDP-1)\b", text):
            errors.append(f"{relative}: host-specific identifier in shared layer")
        if re.search(r"(?:\.\./|\./)hosts/", text):
            errors.append(f"{relative}: shared layer imports a host")
    if "builtins.getEnv" in text:
        errors.append(f"{relative}: undeclared environment input")

if errors:
    print("\n".join(errors), file=sys.stderr)
    sys.exit(1)
print(f"Architecture boundaries checked across {len(files)} Nix files.")
