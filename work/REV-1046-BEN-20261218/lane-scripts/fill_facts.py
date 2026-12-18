#!/usr/bin/python3
import pathlib

W = pathlib.Path("/srv/lanes/REV-1046-BEN-20261218/work")
facts = (W / "pr" / "FACTS.md").read_text()
parts = {
    "NEW_TABLE": (W / "parts" / "TABLE.md").read_text().strip(),
    "CURRENT_BODY": "<<<\n" + (W / "pr" / "body.current.placeholder.md").read_text().strip() + "\n>>>",
    "FOLDS": (W / "parts" / "FOLDS.md").read_text().strip(),
}
for key, value in parts.items():
    assert facts.count(key) == 1, key
    facts = facts.replace(key, value)
(W / "pr" / "FACTS.filled.md").write_text(facts)
print("WROTE", W / "pr" / "FACTS.filled.md")
