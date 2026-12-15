# REV-255-FABLE: author's notes for the code checks (qubes-code-quality C0.1, C1.2, C1.4, C3.1)

Commit: `e725f8333e7b2a3f1fd77c417260a69b5ffb1278`, tree `f35a6e23e7554513029fef6bdf44459b9eaecf7e` (the tests and the shape round ran on `f339b8a4`, the same tree). Base: `main` `f2120f69`.

## What the change does, in one sentence (C8 row 1)

LVM in dom0's initramfs uses only dom0's own devices: a hostonly image carries the host's LVM devices file, and a no-hostonly image writes one from the LUKS devices the kernel command line already names, so the signed UKI is covered without a new option.

## Maintainer-view note (C1.2)

1. Owner: `dracut/modules.d/90qubes-udev`, Qubes' own dracut module, which already keeps dom0's initramfs from using block devices it shouldn't (three udev rules) and is added to every image by `dracut.conf.d/qubes-disable-block-scan.conf`. The hook runs in dom0's initramfs, before any device is read; the data it trusts is the kernel command line (and, in a hostonly image, files copied from dom0).
2. Existing helpers used: dracut-lib's `getargs` (as `qubes-pciback.sh` uses `getarg`), `inst_multiple -H -o` (dracut's call for an optional host file, eight uses in dracut 103's own modules; `inst_multiple` is also what `90qubes-pciback` uses), `inst_hook cmdline` (as `90qubes-pciback` does), LVM's own devices file, and the `rd.luks.uuid=` option the installer writes.
3. Siblings: systemd-cryptsetup-generator opens the LUKS devices in this initramfs from `luks.uuid=` and `luks.name=`, with or without `rd.`, and names the mapping `<name>` or `luks-<UUID>`; the hook maps the same options to the same device-mapper UUIDs. dracut's `90crypt/parse-crypt.sh` waits for `dm-uuid-CRYPT-LUKS?-*<UUID>*`, LUKS1 or LUKS2; the hook writes both. Upstream `90lvm` copies host LVM files only when `$hostonly`; the copy here follows that.

## Hunks and why each is needed (C0.1)

- `module-setup.sh`, `if [[ $hostonly ]]; then inst_multiple -H -o /etc/lvm/devices/system.devices`: a hostonly image gets the host's exact list. `-o` because a Btrfs install has no such file; `-H` marks it as a host file, as upstream does for `lvm.conf`.
- `module-setup.sh`, `else inst_hook cmdline 30`: a no-hostonly image has no host files, so it gets the hook instead. Installed only there: in a hostonly image the mapping name can come from the host's `/etc/crypttab`, which the hook can't know.
- `module-setup.sh`, the comment line: says why this module touches LVM at all.
- `qubes-lvm-devices.sh`, `type getargs ... || . /lib/dracut-lib.sh`: the repository's idiom for a hook.
- `luks_devices=<redacted> rd.luks.name luks.name)` and the loop over `rd.luks.uuid`/`luks.uuid`: one list of `<UUID>=<name>` pairs; a device named only by its UUID is called `luks-<UUID>`.
- `if [ -n "$luks_devices" ]`: without LUKS options (an unencrypted install) nothing is written and LVM behaves as before; an empty devices file would hide every PV.
- `mkdir -p /etc/lvm/devices`: a no-hostonly image has no `/etc/lvm`.
- The two `echo` lines: the device-mapper UUID that cryptsetup gives the opened device, for LUKS1 and for LUKS2 (the command line doesn't say which); no PVID, so LVM never looks for the PV on another device.
- `info`: one journal line, so a failed boot on an unusual layout shows why LVM saw fewer devices (the repository's `qubes-pciback.sh` logs its USB restriction the same way).

## Size (C3.1)

32 added lines, 2 files: 6 in `module-setup.sh` and a 26-line hook. By kind: 21 code lines (the shape check counts 18), 6 comment lines, 4 blank lines and the shebang. Two lines over 30. A smaller change doesn't exist for a no-hostonly image: nothing can be copied into it at build time, so the list has to be built at boot, and a dracut hook has to be its own file.

`git diff --shortstat` per council round: before round 2 (patch), `2 files changed, 32 insertions(+)`. The first draft, never judged, had 34; the two lines went when the hostonly copy became one `inst_multiple -H -o` call.

## Must keep working (C1.4), checked before and after

1. Normal boot from a hostonly initramfs.
2. Normal boot from a no-hostonly initramfs (the signed UKI's).
3. A qube starts.
4. A second LVM pool on another disk, with a qube on it.
5. A LUKS1 container; `rd.luks.name=` alone and with `rd.luks.uuid=`; `luks.uuid=`; a root VG on two LUKS devices.
6. A no-hostonly initramfs on a command line without LUKS options (no file is written).
7. A host without a devices file, such as a Btrfs install (the hostonly image is the stock one).

## Resume record (attempt 3, anthropic/claude-fable-5-2, 14 Dec 19:11 UTC)

- hosts: aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725.
- skills loaded 2026-12-14T19:20Z: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication. Lane rules read: CLARITY-RULES.md, PROOF-RULES.md, REVIEW-RULES.md. guide read: qubes-core-admin-linux 2026-12-14T19:21Z (the lab host's copy and the newer copy in the code skill, which adds the table of commands and changes no rule).
- model of each assistant message, from the transcripts (`attempt-1/out.jsonl`, `attempt-2/out.jsonl`, `out.jsonl`):
  - attempt 1, 12:56-17:02 UTC: 257 messages by anthropic/claude-fable-5-2, then one by ai-gateway/gemini/gemini-4-neon at 17:02:13 (fallback after provider timeouts). That message called `bash_output` and one eval that only read (ls, cat, ssh tail, open().read()). It wrote no file. The writer guard stopped the attempt at 17:02:55.
  - attempt 2, 17:03-18:45 UTC: 25 messages by claude-fable-5-2 until 17:17 (reads, and `lab/lab-poweroff.sh` to power the idle lab VM off). The provider blocked the next Fable turn at 17:17:07, and the refusal fallback ran the rest on anthropic/claude-opus-5-5 (131 messages, 17:19-18:45). No Gemini message.
  - attempt 3, from 19:11 UTC: anthropic/claude-fable-5-2.
- nothing written during the Gemini span exists. Files with times after 17:02:13 were written by Fable or Opus in attempt 2, or by Fable in attempt 3.
- what Opus wrote in attempt 2 and what became of it:
  - the commit message of 647b7015: replaced by Fable's (e725f833, same tree). No code line is Opus's: tree f35a6e23 dates from 16:41 UTC (attempt 1).
  - `reply.md`, the visible PR text, the last section of `PLAN.md`: written again by Fable; the Opus versions are in `superseded/opus-attempt2/`.
  - `round-2/RESPONSES.md` and `round-3/RESPONSES.md`: kept as the record that rounds 4 and 5 judged; one count corrected (26 direct boots, not 27).
  - `test-results.md`, the proof README, `logs/checks/environment.txt`, the scrubbed proof folder and the folds of the PR body (log slices): kept after a check of every figure against the logs; corrected: 26 direct boots, the commit ID, and that rpmbuild rewrites the hook's shebang.
- one sentence per comment-checker note: `tmp/gh3/fetch.sh` had one needless comment, removed.

## Checks on the final commit (e725f833)

- `style-check --kind commit-msg`: 0 failures, 0 warnings (also with `--all-linguistics`).
- `style-check --kind shape --last-review 2026-12-13T20:45:39Z`: tree f35a6e23, 0 failures, 1 warning: `size: 32 changed non-test code lines`. Reason (C3.1): a no-hostonly image can't carry a host file, so the list has to be built at boot, and a dracut hook is its own file. `review-gap: 22.7 h` is information only (no fixed wait, C6.2).
- `style-check --kind reply`: 0 failures, 0 warnings.
- `style-check --kind pr-body`: 0 failures, 1 warning: S6 on the `Models used:` line. D2.1 fixes that line as one sentence naming every step and model, so it stays.
- C3.7 duplication counts: `system.devices`: 0 places on base, 2 on head (the copy in `module-setup.sh` and the hook's output file; the `if`/`else` puts exactly one of them into an image). LUKS option parsing (`getargs rd.luks.*`): 0 on base, 1 on head. No expression is written twice.
- packaged files: `module-setup.sh` in the test RPM is byte-identical to the commit's (sha256 55aa9125...); the hook differs only in its first line, which rpmbuild rewrites to `#!/usr/bin/bash --` (sha256 3a028a1e..., reproduced with sed from the commit's file).

## Later in attempt 3 (anthropic/claude-fable-5-2, 14 Dec 19:30-21:00 UTC)

- Arbiter round 10 on the one open point of the patch rounds (GPT 6.3 Astra: ask marmarek before pushing): two of three critics chose the push together with the question; followed and recorded in `round-10/RESPONSES.md`. The last patch round is a shape round on the exact commit (round 11).
- The proof README is now Fable's text (the Opus version is `superseded/opus-attempt2/proof-README-before-fable-rewrite.md`). It got a "Must keep working" table (PROOF-RULES), a three-column result table that fits a phone screen, and the line that the second disk was prepared on the KVM host. `render_md.py --check`: 0 errors, 0 warnings; desktop and phone renders looked at (`tmp/render/`). `style-check --kind issue`: 0 failures, 1 warning (the `Models used:` line).
- CI commands run again on the final commit with each command line and exit status printed (`logs/30-ci-checks.txt`; a critic asked for the exact commands in the fold). The earlier log is in `superseded/ci-checks-before-commands-shown/`.
- New evidence files: `logs/34-installer-devices-file.txt` (a fresh install has the devices file before the installer builds the initramfs; source and install log, read-only on a 4.3.2 dom0), `logs/35-ci-state-of-pr-head.txt` (the pipeline of 696df560 passed in about 9 minutes), `logs/90-cleanup.txt`.
- One sentence per comment-checker note: `bin/ci-checks.sh` keeps its existing header comment, extended by one sentence; `bin/make-delivery.py` has no comment (the note was about the `#` lines of the push.md template inside a string).
- Model disclosure, from the transcripts: the patch is Fable's; test runs are Fable's, plus one read-only check by Opus during the refusal fallback (`logs/31-dom0-devices-dir-mode.txt`); texts are Fable's, with Opus drafts superseded and Opus-assembled folds kept; critics are GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and, in round 1, Gemini 4 Carbon. The first commit of the PR, 696df560, was written by Gemini 4 Carbon (attribution record `in/attribution-255.txt`); the revision replaces it completely, and no line of it remains (the hostonly copy is now one `inst_multiple -H -o` call).
- 2026-12-14T21:16Z, provider route: the direct Anthropic route answered 401 ("Invalid API key") twice, and the retry engine moved this session to `ai-gateway-anthropic/claude-fable-5-2` (reason `hard-error`). That is the same model, Claude Fable 5.2, through the gateway route, so the rule "stop if a provider error moves you off Claude" didn't apply; checked in `out.jsonl` (215 messages by `anthropic/claude-fable-5-2` until 21:16:00, then `ai-gateway-anthropic/claude-fable-5-2`). No Gemini or other model wrote anything in this attempt.
