# PR #66 decision: keep the code, split the commit, new body

Target: QubesOS/qubes-app-linux-usb-proxy#66, "q-dev: treat a malformed USB interfaces value as unknown [bug:mid]".
Head read: 2fcea6ecbe568531b8976d9fceede6b59defd54e (base main at 4591e95). No reviews, no comments, so no reply is owed.

## Decision
Keep the code as it is. Split the one commit into the fix commit and a test commit (C4.7). Write a new body from FACTS.md
with prose_writer.py. Kind of the queue item: `pr-revision` (the commits change, the final tree doesn't:
8de59312baa00ec552cee5e1c11feaf36f6b8895 on both the old head and the new branch).

## Why keep
- It fixes the cause in the owner: `USBDevice._load_interfaces_from_qubesdb()` is where the USB qube's untrusted
  `interfaces` bytes enter dom0. Today `_sanitize()` turns a bad character into `_`, which `DeviceInterface()` rejects
  with `ProtocolError`, and nothing catches it.
- It is the module's own idiom: an allow-list regex next to the three existing untrusted-input regexes at the top of
  core3ext.py, then a fallback to the unknown value, as `_load_desc_from_qubesdb()` falls back to "unknown". The guide
  asks for explicit checks over loose parsing (#32) and allow-lists (#21).
- It is small: 12 changed non-test lines, one test of 16 lines in TC_30 with the existing `usb_device_with_desc` fixture.
- The alternative named in the issue (catch `ProtocolError` around the existing call) is not smaller and leaves the
  over-long case broken: the proof shows stock 4.3.6 listing `:03010100:` as "unknown vendor unknown usb device" after
  an "Invalid length of interfaces" error in the client. The regex covers both cases in one check.
- No duplication: the hexdigits sanitize call goes away and one check replaces it (counts in NOTES.md).

## Why not rebase onto current main
main moved to 9d4e53d (marmarek's revert of the attachment cache), which doesn't touch this function or its test. Keeping
base 4591e95 keeps the tree byte-identical to the one the end-to-end proof tested. Both commits cherry-pick onto
9d4e53d without conflict and TC_30 passes there (16 tests OK). That is a separate check, not the shipped tree: a rebase
would change the tree and need a new shape round.

## Code provenance
The added lines were written by Claude Fable 5.2 in session EXP-U2-ver (ses_d951eab18ffe5pUmWhSeZmWWoD, OpenCode store
on the workstation, 12 Dec 15:55 UTC) per RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB, transcript evidence: 16 of the
18 distinct added lines in one assistant message). The commit was made in session EXP-U2-sub
(ses_d94de58aeffee1F7cw60Todnl8, Claude Opus 5.5). Both are Claude sessions; neither is a lanes4 lane. Their
transcripts are in the workstation's OpenCode store, not on aws2 /srv/lanes/.
This lane wrote no code line. It only split the commit and wrote the test commit's message (Claude Opus 5.5).

## Commits on the new branch fix/malformed-usb-interfaces
1. q-dev: treat a malformed USB interfaces value as unknown (core3ext.py only, original message unchanged)
2. q-dev: test malformed USB interfaces values (tests.py only; this test needs the fix, so it comes after it)
Each commit passes TC_30 on its own (NOTES.md table).

## Proof
Unchanged tree, so the 12 Dec bare-metal proof still holds:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md
Its patch/ main patch equals final.diff line for line.

## Kind and priority
`[bug:mid]` stays. The PR's proof README claims no security impact: a broken or compromised USB qube can stop qubes
that hold a USB assignment from it from starting, which is denial of service (D4.2). mid: listing and qube start
fail until the USB qube is fixed or restarted; the issue has `P: default`.
