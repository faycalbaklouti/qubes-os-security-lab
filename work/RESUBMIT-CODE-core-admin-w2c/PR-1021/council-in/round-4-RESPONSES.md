# Responses, round 4 (shape), QubesOS/qubes-core-admin#1021

Author of the code: anthropic/claude-fable-5-2. These answers were written by anthropic/claude-opus-5-5
after a provider error moved the lane's session to it at 22:07 UTC; nothing in the tree changed.

Shape reviewers with a valid answer: ai-gateway/gemini/gemini-4-neon (N, ship; its transcript has 22
assistant messages, all gemini-4-neon) and anthropic/claude-opus-5-5 (O, ship). openai/gpt-6.3-astra
and the spare ai-gateway/gemini/gemini-4-carbon both ended after 13 s at 22:15 UTC with no answer;
those two reviews count as not done. RESULT: clean, no blocking point, nothing to delete. N is of
another family than the one that wrote the code.

Reviewed tree: 3fda70f6aa119a23b20da453999032558d4477e1 (commit 37c4d858 on d6f47cb4), recorded in
TREE.txt in this folder. Nothing was edited after the round, so this is the tree to push.

## Non-blocking

N, O. The five answers agree: three lines in the required-device loop of `templates/libvirt/xen.xml`
are the smallest fix, that loop is the only code that turns a required assignment into the config,
`pre_attachment_internal()` makes the same decision for dynamic attach and can't take this one
over (it writes the stored options and runs only for a running qube), nothing is to delete, and the
one public change is that a stored `read-only=no` on a mode r device now starts read-only. No change.

N1. The test passes a fixed UUID, sets `netvm` to None and `virt_mode` to hvm: kept. These are the
setup lines of its neighbour `test_616_libvirt_xml_private_changes` (`qubes/tests/vm/qubesvm.py`
2560-2562), and hvm is the mode of the cdrom tests the test was modelled on. N marks the trim as
optional; it would change the tree for no behaviour.

N2. `DeviceAssignment.new()` would build the three objects in one call: kept as it is. It has no
caller in the repository, and every neighbouring `TC_90_QubesVM` test builds `Port`,
`VirtualDevice` and `DeviceAssignment` directly, as N found.

O1. Only 2 of the 27 `test_6xx` methods have a docstring: kept. It states the rule the test checks
("whatever its options"), which the name doesn't; O leaves the choice open.

O2. The commit body has 11 lines against the guide's p90 of 9: kept. The message was settled in
round 3; the guide's lengths are reference data, not a limit.

O3. Run `test_617` and `test_600_libvirt_xml_hvm_cdrom_boot` once on the patch applied to current
main: done. The branch merged into main a9419362 (tree bbbcd93e) passes `qubes/tests/vm/qubesvm.py`
with 105 passed and 7 skipped, which includes both tests (`logs/trial-merge-main.txt`).
