# RESUBMIT-V3-core-admin-linux-2 lane notes

host aws2 (lanes), lab host aws; session 01a27cf9-11e2-7b9e-9fae-45870953caa5
model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, provider anthropic). family.note: Fable unavailable at start, the writer gate chose anthropic/claude-opus-5-5. At 04:0xZ one turn moved to the ai-gateway-anthropic route of the same model (claude-opus-5-5) after a provider error. council.py runs with --author anthropic/claude-opus-5-5 for what this lane writes, and with the code's real author for kept code.

skills loaded: qubes-code-quality debe010d, qubes-description-quality 05feccfa, clear-human-communication bb48f5b4, qubes-submission-council cbac893b, qubes-maintainer-review 988273c9 2026-12-16T04:07:44Z (qubes-maintainer-review not read in full: nothing is posted by this lane)
guide read: qubes-core-admin-linux (references/repos/qubes-core-admin-linux.md 0e0b8e30) 2026-12-16T04:07:44Z
also read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md, WRITER-CARD.md, prose_writer.py, council.py, OPS-RESUBMIT-APPLY-REPLY/README.md 2026-12-16T04:07:44Z

GITHUB-SNAPSHOT taken_at 2026-12-16T03:03:15Z:
- #255 head 42fdf229 (tree f35a6e23, parent f2120f6), updated 2026-12-15T11:30:30Z; last person: our reply 2026-12-15T11:09:55Z to marmarek 2026-12-13T20:45:39Z; then codecov.
- #251 head f2ca1b27 (tree 5ba87bf2, parent a2ff2c3), updated 2026-12-12T17:27:36Z; no comment, no review.
- #253 head 6b501059 (tree 8110d417, parent f2120f6), updated 2026-12-12T13:50:56Z; only codecov.
upstream main (git clone 2026-12-16T04:07:44Z): 3cddca7df6b8 (2026-12-15 19:51 +0100)

## Records (16 Dec, Claude Opus 5.5)

Writer gate: prose_writer.py ran the three final texts on claude-fable-5-1 (MODEL.txt of each item). The first #255 draft (claude-opus-5-5) was discarded: it said "I showed the attack" (the disk was prepared on the KVM host, not by a qube), put the Fixes line above the folds and had a twelve-sentence testing fold.

### #255 (pr-keep)
- Code author checked in /srv/lanes/REV-255-FABLE/attempt-1/out.jsonl: 257 claude-fable-5-2 messages, 1 gemini-4-neon (wrote nothing); every write of qubes-lvm-devices.sh and of the hostonly branch of module-setup.sh is a claude-fable-5-2 tool call.
- C3.7: the devices file is written in 1 place (the hook), the image kind is decided in 1 place (module-setup.sh); no duplicate (shape round 2).
- Size: 32 changed lines, 18 code (style-check shape WARN size; reason in DECISION.md). Shortstat f2120f6..42fdf229: 2 files, 32 insertions, before and after.
- Councils: PR-255 r1 plan blocking (3, answered), r2 shape ship (tree f35a6e23); PR-255-prose r1 clean.
- WARN answers: body W12 (two possessives in one sentence of the cut text: "the second disk's system ... dom0's LUKS container", both the natural project phrasing; kept). Shape WARN size: answered in DECISION.md.

### #251 (pr-revision)
- Code written again with the edit tool in this session (earlier author transcript not on aws2); tree 5ba87bf2 equals the PR head tree.
- C3.7: rd.qubes.hide_pci is read in 1 place on the base and 1 on the head.
- Harness of 16 Dec: podman run --rm --name rv3cal2-251-harness, Fedora 41, dracut-103-4.fc41, on aws2 (small run, no lab). Output: PR-251/harness2/harness.log.
- Shortstat a2ff2c3..: 1 file, 4 insertions, 1 deletion, before (f2ca1b27) and after (d6baf43a).
- Councils: PR-251 r1 plan blocking (4, answered with a new harness run and the commit message), r2 patch clean (two wording points taken), r3 shape ship (tree 5ba87bf2); PR-251-prose r1 clean.
- WARN answers: body lead (the first sentence names `rd.qubes.hide_pci`, the option users type and search for); body S6 on the disclosure sentence (its fixed one-sentence form); proof README lead (the option name is the page's subject). Commit message: 0 warnings.

### #253 (pr-withdraw)
- Councils: PR-253 r1 plan clean (withdraw), r2 reply clean. No shape round: no tree ships.
- Search for user reports: GitHub search "gntalloc" in qubes-issues, 16 Dec ~04:10 UTC, 94 hits, first 30 read by title; QubesOS/qubes-issues#11059 read in full (web page; the API was rate-limited by then).
- Comment style-check: 0 failures, 0 warnings.

### Lab use
No VM, qube, lab lock or dom0 package change on any host. One throwaway container on aws2 (podman --rm). The scratch clone and worktrees under /srv/lanes/RESUBMIT-V3-core-admin-linux-2/work on aws2.
