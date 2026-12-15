# Responses, round 3 (patch), QubesOS/qubes-core-admin#1021

Author: anthropic/claude-fable-5-2. Valid critiques: ai-gateway/gemini/gemini-4-neon (N, ready) and
ai-gateway/gemini/gemini-4-carbon (C, ready). RESULT: clean, no blocking point.

Not done in this round: openai/gpt-6.3-astra returned only its opening line (236 bytes, no
verdict) and anthropic/claude-opus-5-5 returned an empty answer. Neither counts as a review. Both
valid critiques come from one family, so the shape round that follows is the review by the other
families as well.

After the round: one sentence of the commit message, nothing else. Tree 3fda70f6 (unchanged).
`git diff --shortstat d6f47cb4`: 56 insertions before and after.

## Non-blocking

N1, C1. "Set read-only=yes there, also over an explicit read-only=no." was clipped, and "explicit"
said more than is known about where a stored `read-only=no` comes from: fixed. "Set read-only=yes
there, even when the assignment says read-only=no."

N2. Add a sibling option such as `frontend-dev` to one mode r device, to catch a template that
drops the other options: rejected. `test_600_libvirt_xml_hvm_cdrom_boot` already renders a required
mode r device whose assignment has `devtype=cdrom` and compares the whole XML, so a template that
loses sibling options fails there (N says so too). A fourth case in the new test would repeat it.

C2. My sentence for the shape checker's `test-copy` warning named the wrong lines: corrected.
`qubes/tests/vm/qubesvm.py:2599-2604` are the six QubesDB entries of the new test (mode and parent
of the three devices). All six are needed, because `TestQubesDB.read()` raises `KeyError` for a
missing key. The detector normalises string literals, so the QubesDB dict literals of the module's
other tests count as the same block. The queue item carries this sentence, not the earlier one.

The two warnings of the commit-message check (`prefix` for `ext/block:`, S11 for the "--" of
`blockdev --setro`) keep the sentences of the round-2 answers.
