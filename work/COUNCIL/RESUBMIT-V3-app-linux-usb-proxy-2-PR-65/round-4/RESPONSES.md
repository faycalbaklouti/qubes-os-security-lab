# RESPONSES, shape round 4 (critic GPT 6.3 Astra, VERDICT ship), item RESUBMIT-V3-app-linux-usb-proxy-2-PR-65

Reviewed tree: 642897d892276198766e2c2bbf492238a79b32f6 (head 1d44ef04c68f6f643c6289d1c8e6cea42bc7a741, base origin/main 9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2). Round 4 ran under the item's GRANT-ROUND-4, which round 3's RESPONSES.md names as the orchestrator's grant for a fourth shape round; this record didn't open that file.

## Who did what

- Patch, commit messages and the round-3 answers: Claude Opus 5.5 (anthropic/claude-opus-5-5) in lane RESUBMIT-V3-app-linux-usb-proxy-2, as SUMMARY.md and round-3/RESPONSES.md record. Commit ab3c29a brings back Ben Grande's fbe494a with the backend fix (inputs/shape-context.md, "Decision").
- Critic: openai/gpt-6.3-astra, actual model gpt-6.3-astra, one valid critique, 0 blocking points, VERDICT ship, RESULT clean (SUMMARY.md, openai_gpt-6.3-astra.md).
- This file and TREE.txt: written 2026-12-17T16:13Z by Claude Opus 5.5 (anthropic/claude-opus-5-5) in a separate record-keeping session. It didn't write the patch, its commit messages or the round-3 answers, ran no tests, didn't re-review the code, and changed nothing in the repository, the queue, STATUS or the holds.

## Checked against Git (read-only)

- In the lane's checkout (branch cache-v8), `git rev-parse HEAD` is 1d44ef04c68f6f643c6289d1c8e6cea42bc7a741 and `HEAD^{tree}` is 642897d892276198766e2c2bbf492238a79b32f6, as in inputs/TREE.txt.
- `git diff origin/main 1d44ef04` has sha256 19be536107320663d1c0ae81f49b2658759f3e838654b236d963ff522d59f814, the same as inputs/final.diff (14159 bytes). origin/main equals the merge base; it wasn't fetched for this record.
- `git log --reverse --format='=== commit %h (tree %T)%n%B' origin/main..1d44ef04` is byte-identical to inputs/commit-messages.txt (sha256 0d93ea378d6af65c57959a3e44ff15a00d92a9b0081fb7ac7ec46840b92b2403). All three commits carry the account's noreply author.
- Before this record was added, the 12 files of this round folder had the same sha256 on the runner and on the lab host's COUNCIL mirror.

## BLOCKING

None.

## NON-BLOCKING

N1. Smallest fix: list attachments against their cached backend, update the cache only after a successful call, and hold back conflicting QubesDB changes until the call ends. The critic finds the diff does that, and the refusal of overlapping calls protects the same port state. No change asked. No change.

N2. core3ext.py:617-624 keeps the real QubesDB attachment of a port the cache doesn't know, and both utils modules leave newly found attached ports out of auto-attach. The critic says to keep the membership check. No change.

N3. OPEN, not resolved by this record. The critic says lines 11-12 of inputs/commit-messages.txt claim too much: "so only the caller reports a successful attach or detach" doesn't hold for an uncached port first discovered during an attach, which can still generate a second event. It proposes deleting ", so only the caller reports a successful attach or detach" from the message of commit 0fff5af and keeping the documented limitation. As this record reads it, that is the known limit of round 3, B1 (one extra `device-attach`), which round 3 says is recorded in FACTS.md and on the proof page; this record didn't read those. No text or code was changed: commit 0fff5af in Git still contains the clause. The decision is the original writer lane's. If the clause goes, the three commit hashes change while every tree, 642897d8 included, stays the same, and the reworded message needs its own review by a model of another family before it ships (council skill, step 5b). Until then this point stays open.

N4. Ownership: USBDeviceExtension holds the state (core3ext.py:525-528). on_qdb_change, _hold_port, _release_port, the attach and detach handlers and the listing use it at the lines the critic lists, and neither handler duplicates event scheduling. Keep. No change.

N5. Reuse: the critic searched both utils modules, the extension and its tests. device_list_change, compare_device_cache, USBDevice.attachment, added_assign_setup, TestVM, TestQubesDB and get_qdb are reused, and no existing helper owns the pending calls. Keep. No change.

N6. Tests: qubesusbproxy/tests.py:1066-1206 cover backend routing, failed calls, event suppression, reconciliation, unplugging and concurrent calls. Test 034 again uses a cached port, and no assertion was weakened. Delete no tests. No change.

N7. Changes beyond the bug: cached attachment listings and refusal of overlapping operations on one backend port. No default or assignment operator changes, and the fixture gains qid and virt_mode (tests.py:675-676). No further cuts. The critic matched the diff and messages to tree 642897d8 and didn't rerun the tests; neither did this record. No change.

## Shortstat

Round 4 changed nothing. `git diff --shortstat origin/main 1d44ef04`: 2 files changed, 218 insertions(+), 22 deletions(-), before and after this round, as after round 3.

## State after round 4

TREE.txt holds 642897d892276198766e2c2bbf492238a79b32f6. N3 stays open for the original writer. The hold on this item stays; this record isn't an approval to post, push or release it, and test and live results are only as reported in earlier rounds.
