#!/usr/bin/env python3
"""Verify deployed Rime schemas and the extension dictionary's source tables."""
import json
import re
import sys
from pathlib import Path

import yaml

user, shared = map(Path, sys.argv[1:])


def header(path):
    return yaml.safe_load(path.read_text().split("...", 1)[0])


extended = header(user / "rime_ice.extended.dict.yaml")
upstream = header(shared / "rime_ice.dict.yaml")
assert set(upstream["import_tables"]) <= set(extended["import_tables"]), "Base dictionaries lost"
for name in ("nixos_math", "nixos_computer"):
    seen = set()
    for line in (user / f"{name}.dict.yaml").read_text().split("...", 1)[1].splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        text, code, weight = line.split("\t")
        assert re.fullmatch(r"[a-z]+(?: [a-z]+)*", code), line
        assert int(weight) > 0, line
        assert (text, code) not in seen, f"Duplicate entry: {line}"
        seen.add((text, code))

for schema in ("rime_ice", "double_pinyin_flypy"):
    config = yaml.safe_load((user / "build" / f"{schema}.schema.yaml").read_text())
    translator = config["translator"]
    assert translator["dictionary"] == "rime_ice.extended", schema
    assert translator["user_dict"] == "rime_ice", schema
    assert translator["enable_user_dict"] is True, schema
    assert config["grammar"]["language"] == "wanxiang-lts-zh-hans", schema
    assert "table_translator@melt_eng" in config["engine"]["translators"], schema
    assert "lua_processor@*select_character" in config["engine"]["processors"], schema
    if schema == "double_pinyin_flypy":
        assert translator["prism"] == schema, "Double-pinyin prism must be retained"

assert (user / "build/rime_ice.extended.table.bin").stat().st_size > 0
assert (user / "wanxiang-lts-zh-hans.gram").stat().st_size > 0
emoji = json.loads((user / "opencc/emoji.json").read_text())
assert emoji["conversion_chain"][0]["dict"]["match_policy"] == "short_circuit"
print("Deployed Rime schemas, base/extension dictionaries, learning and grammar settings verified.")
