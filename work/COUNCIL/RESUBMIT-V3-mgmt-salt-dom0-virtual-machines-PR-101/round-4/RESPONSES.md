# Round 4 (prose, cut-only) responses, author Claude Opus 5.5

Granted by the orchestrator decision of 2026-12-16T10:16Z (GRANT-ROUND-4 in the item's council folder): one cut-only round after
cutting "built and" from the disclosure sentence, because the RPMs were built with rpmbuild in a fedora:41 container (proof README,
Build line) and only the test ran in dom0. The input body-r4.md is body.md of round 3 with exactly that cut.

RESULT: clean, 0 open reader points. body.md is now cut-body-r4.md, unchanged. title.txt is not changed (it was in round 3).

## Cuts (body-r4.md), all taken
1. Shorter first sentence ("copy the first qubes group member's /etc/shadow password field into YAML unquoted"). TAKEN, same fact.
2. Two sentences joined: "Use single quotes in both files because neither crypt hashes nor lock markers contain them." TAKEN.
3. Testing fold, first two sentences joined. TAKEN; stock 4.3.19, the base build, the branch build, bare metal, dom0 and Salt 3007.15 are still named.
4. The list of the five fields is gone from "tried five password fields". TAKEN, not restored: the fold still names all five
   (`!!`, `!$6$...`, `*` in the failure sentence, "a normal `$6$` hash and an empty field" in the next one).
5. "a normal hash and an empty field rendered the same as on stock" -> "a normal `$6$` hash and an empty field matched stock". TAKEN.

## Changes after the cut
- None. No fact restored, no word changed.

## Reader
- Answer 6 quotes only the AI disclosure sentence, which always stays.
- Answer 7 asks which other values and pillars were tested and whether an unrelated state applied. The fold names all five values,
  says both pillars' error (`qvm.sys-gui-vnc` and `qvm.sys-gui-gpu` in the traces) and gives the unrelated state run
  (`qvm.default-guivm`, exit 1 before and exit 0 after). No change.

## style-check (final body)
- `--kind pr-body`: 0 failures, 0 warnings (the earlier S6 WARN on the disclosure sentence is gone). INFO lines only.
