# Plan: publish the ZFS storage pool audit in the tracker (revised after council round 1)

Base: tracker `57913c40797a55051cc127772b5e4c481f65f2d8`. Writer of every page: Claude Fable 5.2. Nothing here is sent upstream. The pages go into our own tracker through the publisher.

## Problem

Dom0's ZFS import can read volumes written by qubes, including qubes on the default LVM pool, once ZFS is installed in dom0 and the user runs `zpool import`. That is the audit's one confirmed security finding. It also has one downgraded claim, one variant of an issue we already filed, two non-security bugs and a set of clean checks. None of it is in the tracker, and the first summary overstates several results.

## Grounds of the security finding, as the pages state them

Attacker: any qube, with write access to its own private volume. Boundary: qube data reaches the ZFS import in dom0, the ZFS kernel module and the mount table. Precondition: ZFS installed in dom0 (opt-in), whatever pool the qube uses, and the user runs `zpool import -a`. Shown: a script from the qube ran as the dom0 user, on Qubes OS 4.3.2 with the packages as shipped.

## Where the logs say less than the summaries

1. Finding 03 ran on an LVM install with the devices file switched off for single commands. It shows `pvs` and `lvs` reading zvols and a duplicate name warning. No install without the file, no failed qube start and no fix were tested with zvols.
2. Finding 04: the stock run of `qvm-pool remove` kept both properties, and `qvm-pool set` rejected the pool option. The reset in `destroy()` and the ignored pool default are shown by source. The adopted dataset in step 7b had the flag set on itself.
3. The same-name, same-GUID check does not separate the OpenZFS check from a failed probe. It is listed as not conclusive.
4. The first lab's 1 ms burst printed "0 leaked" above a line that reports one device with an empty value. The verifier reads that as an unprocessed udev event.

## Decisions

1. Pages: one advisory for finding 02, one audit page `docs/audits/exp-u49-2026-12-14.md` for the rest, six proof folders. Finding 01 gets no advisory: no natural trigger was found in five scenarios.
2. Advisory: `advisories/02-outside-threat-model-worth-fixing/NN-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools.md`, tagged `sec:mid`. The first folder asks for common installations; ZFS in dom0 is opt-in. NN is the next number free on the tracker head and unclaimed by the other publishing lanes, checked right before `docs.patch` is made.
3. Finding 03: audit page, tagged `sec:low (as #11413)`, with its own proof folder that links `proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/`.
4. Proof folders, each complete with the logs and scripts its README cites: `QubesOS__qubes-issues__zpool-import-qube-volumes` (02), `QubesOS__qubes-core-admin-linux__zvol-helper-fail-open` (01), `QubesOS__qubes-issues__lvm-devices-file-zfs-zvols` (03), `QubesOS__qubes-core-admin__zfs-pool-container-properties` (04), `QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle` (05), `QubesOS__qubes-core-admin__zfs-pool-isolation-checks` (clean checks, narrowed sub-claims, the check that is not conclusive).
5. Prototype fixes: three tested prototypes and one compile-checked draft exist. None is published: nobody reviewed them, and the run that tested them contradicts one of its own pass lines. The logs of that run go into the folder of 01 as diagnostic records, because the correction in point 4 above rests on them. The fix for 01 is the two-line experimental change visible in the verifier's log. The fix for 04 is described in words.
6. Scrub: lab host names, lab paths, lane names, lab qube names, addresses and instance IDs. The second lab's files keep the map of its proof builder, with three corrections. The first lab's files get names of the same length. Six qubes of other work become neutral names, device-mapper forms included. Host-side logs and `patch-zfs-label.py` are not published. A scan of every published file must have no hit.
7. Advisory order: the four grounds, impact, "Am I affected?" (`rpm -q zfs`, `zpool status`, `findmnt -t zfs`), workaround (`zpool import -d /dev/disk/by-id <pool>`, shown in the verification runs only, with its untested edge), verify, fix state, what was not shown, one excerpt.
8. Style gate: every page ends with the model line. Model names appear only there. No audit ID, no process vocabulary. KSM is stated in a sentence about timing and memory.
9. Checks before the council: render each page at desktop and phone width, run the link check, run `style-check --kind issue` (with `--sec` on the advisory). Council prose rounds on the combined `docs.patch` with the Markdown pages first, plus an evidence index with the file manifest and the scan result.

## Preference and evidence

The brief and the tracker rules decide: AGENTS.md section 4 (folder bars, plain English, severity in file names), "WHERE THINGS GO", and the claim bar. Model for the proof READMEs: `proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md`.

Choice after round 1 (critics: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; all blocking points accepted, see `round-1/RESPONSES.md`): as numbered above.


## Choice after round 2 (Claude Opus 5.5, 15 December 2026)

All 21 blocking and 27 other points of round 2 were accepted (round-2/RESPONSES.md, "Author's changes"). The structure stays: one advisory, one audit page, six records. Changed decisions: one copy of each log, kept in the record that owns it, with the other records linking to it; only scripts that print state are published; every claim is bounded to the run that shows it, with log lines cited; the advisory uses full command paths and gives no recovery procedure; the tracker base is now `078ae753`.



## Choice after round 3 (Claude Opus 5.5, 15 December 2026)

Round 3 (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; the Fable 5.2 slot ran on Opus 5.5 and gave no verdict) had 14 blocking points; all are answered in round-3/RESPONSES.md, one citation claim rejected with the printed lines. Changed decisions: no inspection inside a dom0 that may be compromised and no full command paths (OpenZFS overlay mounts are allowed by default on Linux); boot is a separate control with the untested cached-import case named; the by-id survey is a text match; fix state is limited to the audit's own submissions; only 8 scripts that print state are published; base moved to 14dd354b.

## Choice after round 4 (Claude Opus 5.5, 15 December 2026)

Round 4 (GPT 6.3 Astra 3 blocking points; Gemini 4 Neon and Gemini 4 Carbon ready after non-blocking changes; the Fable 5.2 slot ended without a verdict) is answered in round-4/RESPONSES.md: all three blocking points accepted, every non-blocking point fixed. The timing-dependent search no longer carries the downgrade (no natural failure shown; the negative result is unverified without a KSM-free run). Round 4 was the last regular round, so round 5 is the arbiter round with --question on the three points, as the council skill prescribes.

## Choice after round 5 (Claude Opus 5.5, 15 December 2026)

The arbiter round ran three times. The first run got one critique and the second none, because the critics stopped after a few seconds. The third run was clean: GPT 6.3 Astra and Gemini 4 Neon found nothing blocking and judged all three round-4 points settled; Gemini 4 Carbon gave no answer. Their non-blocking points are answered in round-5/RESPONSES.md. Two fix precision: the advisory's advice to treat dom0 as possibly compromised now covers an import that mounted filesystems, which is what its reason supports, and the import record no longer counts the throttle log among logs with a shorter header. Three fix wording. The text then differed from the reviewed bytes in eight lines, so round 6 confirms only those lines. The tracker base moved to `b0a401bc`; no new commit touches the patch's paths.

## Choice after round 6 (Claude Opus 5.5, 15 December 2026)

Round 6 checked the eight lines changed after round 5 and was clean, with three valid critiques: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon all answered "ready", nothing blocking. The remarks of Neon and Carbon are optional, and all three critics advised keeping the text as written, so it does not change after this round (round-6/RESPONSES.md). The patch that goes to the publisher is the patch round 6 reviewed (SHA-256 `1c71f97e...`).
