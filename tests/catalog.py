"""Audit all Russian source strings, including substitutions in network messages."""
from pathlib import Path
import json
import re

root = Path(__file__).resolve().parents[1]
catalog = (root / "i18n/en.po").read_text(encoding="utf-8")
rows = re.findall(r'^msgid (".+")\s+msgstr (".+")', catalog, flags=re.MULTILINE)
pairs = {json.loads(a): json.loads(b) for a, b in rows}
assert len(rows) == len(pairs)
texts = set()
for filename in [root / "main.gd", *root.glob("*/*.gd")]:
    if filename.parent.name == "tests":
        continue
    texts.update(re.findall(r'"([^"\n]*[а-яА-ЯёЁ][^"\n]*)"', filename.read_text(encoding="utf-8")))
texts.difference_update({"РУССКИЙ", "F2    РУССКИЙ"})
assert texts == set(pairs), (texts - set(pairs), set(pairs) - texts)
for key, value in pairs.items():
    assert sorted(re.findall(r"\{[a-z_0-9]+\}", key)) == sorted(re.findall(r"\{[a-z_0-9]+\}", value)), key
    assert not re.search("[а-яА-ЯёЁ]", value), key
    assert re.findall(r"%0?\d*[sd]", key) == re.findall(r"%0?\d*[sd]", value), key
print("PASS", len(pairs), "catalog entries and matching format fields")
