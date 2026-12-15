# Responses, round 5 (shape), QubesOS/qubes-core-admin#1021

Author of the code: anthropic/claude-fable-5-2 (14 Dec). These answers were written by
anthropic/claude-opus-5-5 on 15 Dec, the lane's writer while Fable 5.2 is unavailable. Nothing in the
tree or in the commit message changed after the round.

This round reran the shape review of round 4 on the same tree, so that a second model family outside
Anthropic reviews the final code: in rounds 3 and 4 the only valid answers from outside Anthropic were
Gemini's. Shape reviewers with a valid answer: openai/gpt-6.3-astra (G, ship),
ai-gateway/gemini/gemini-4-neon (N, ship) and the spare ai-gateway/gemini/gemini-4-carbon (C, ship).
anthropic/claude-opus-5-5 ended after 114 s with an empty answer, so its review counts as not done.
Each session ran on its own model (SUMMARY.md, "actual"). RESULT: clean, no blocking point, nothing to
delete. G is of the OpenAI family, N and C of the Google family, and the code is the Anthropic family's.

Reviewed tree: 3fda70f6aa119a23b20da453999032558d4477e1 (commit 37c4d858 on d6f47cb4), recorded in
TREE.txt in this folder. This is the tree to push.

## Non-blocking

G, N, C. The three answers agree: three lines in the required-device loop of `xen.xml` are the
smallest fix; that loop is the only code that turns a required assignment into the start-time config;
`pre_attachment_internal()` can't take it over (it runs only for a running qube and writes the stored
options), and `block.xml` is rendered on detach too; nothing is to delete; the one public change is
that a stored `read-only=no` on a mode r device now starts read-only. No change.

N1. Optional trims of the test (the fixed uuid, `netvm`, `virt_mode`, the docstring) and
`DeviceAssignment.new()`: kept, for the reasons given in round 4 (N1, N2, O1). Those lines are the
setup of the neighbouring `test_616`, and the neighbouring tests build `Port`, `VirtualDevice` and
`DeviceAssignment` directly. N marks all of them "if the test is touched again".

N2. With an `UnknownDevice`, `create_config_file()` now fails on `device.mode` in `xen.xml` instead of
`device.device_node` in `block.xml`: no change. Both are the same `UndefinedError` of the strict Jinja
environment, and `QubesVM.start()` refuses a required assignment whose device is not available before
the config is rendered (`qubes/vm/qubesvm.py`, the `required_only=True` loop that raises "device ...
not available"). Item 3 of TRACKER-NOTE.md covers that case.

C1. A stored `read-only=no` can also come from an options dict shared through
`DeviceAssignment.clone()`: that sharing is on main and is item 4 of TRACKER-NOTE.md, not part of this
PR.

`git diff --shortstat d6f47cb4`: before this round `2 files changed, 56 insertions(+)`, after it the
same.

Checker on this tree (style_check.py 520918e5, 15 Dec): `--kind shape` 0 failures, 1 warning
(`test-copy` at `qubes/tests/vm/qubesvm.py:2599-2604`: the six QubesDB entries, mode and parent of the
three devices, all needed because `TestQubesDB.read()` raises `KeyError`; round 3, C2); `--kind
commit-msg` 0 failures, 2 warnings (`prefix`: `ext/block:` is in the guide's section 5 and in Marek's
6c7af109; S11: the "--" is the option of `blockdev --setro`, a literal command).
