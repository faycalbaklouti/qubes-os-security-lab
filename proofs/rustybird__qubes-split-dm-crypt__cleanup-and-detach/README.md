# rustybird/qubes-split-dm-crypt: an aborted unlock leaves both disposables running (live record)

When `qvm-block-split attach` fails to unlock a device, for example with a wrong key file, its two disposables keep running. The device disposable retains read-write access to the device, and the header disposable keeps the header and key file. A later `qvm-block-split detach` of the same device fails and leaves both running. This was shown live on Qubes OS 4.3.2 with upstream `main`. A normal attach and detach works.

This is the record behind [rustybird/qubes-split-dm-crypt#6](https://github.com/rustybird/qubes-split-dm-crypt/issues/6), which is open on 18 December 2026. Raw log: [`live-abort-and-detach-4.3.2.log`](live-abort-and-detach-4.3.2.log). Driver script: [`run.sh`](run.sh), run in dom0.

## Result

| Step | Result |
|---|---|
| Sanity: `attach --key-file=<right key>`, then `detach` | works; `dm-header-disp*` stopped after unlock, all `dm-*` disposables gone after detach |
| `attach --key-file=<wrong key>` | `No key available with this passphrase.`, exit 1; `dm-device-disp7245` (device still attached read-write) and `dm-header-disp3614` (holding `/run/split-dm-crypt/header+` and the 13-byte `keyfile`) keep running |
| `detach` of the same device | `error: could not find dm device in dm-device-disp7245`, exit 1; both disposables still running |

## Cause

From the source: `header_disp()` runs `qvm-kill "$HEADER_DISP"` only after `"$@"` returns, and `set -e` exits the script on the first failing step after `dev_disp()` has attached the device. `double_detach()` exits at `find_dm_dev` before it reaches `qvm-block detach` and `qvm-kill`.

## Setup

- Upstream base: `rustybird/qubes-split-dm-crypt` `main` `cd18d4232742de016c8f4bd89a6171192b247479`, with `dom0/bin/qvm-block-split` unmodified (sha256 `5e31e7b94dd13f3c...`).
- Qubes OS 4.3.2 running nested in a KVM virtual machine, with KSM (Linux memory page merging) on in the KVM host: `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, dom0 boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`.
- The `vm/` part was installed with `make install PREFIX=/usr/local` in a throwaway disposable template based on `fedora-44-xfce`. `cryptsetup` 2.8.9 was copied to `/usr/local/sbin`, because the template doesn't ship it, and the udev rule was copied to `/etc/udev/rules.d` from `rc.local`.
- The source qube exposes a 64 MiB LUKS2 loop device. Only throwaway qubes were used, and they were removed afterwards.
- The key files lived in a lab directory. The `echo` lines in the log show them shortened as `/root/*.key`.

## Not reported upstream

An earlier automated pass also suggested a multi-VM `--ro` detach problem and a `qvm-block list` description-parsing problem. Both were refuted on this test system: Qubes OS 4.3.2 refuses to attach one block device to two qubes, and unattached rows end in spaces, so the `)$` pattern doesn't match. See [`live-qvm-block-4.3.2.log`](live-qvm-block-4.3.2.log). A missing "is this a `dm-device-disp*` DispVM" check in `double_detach()` was dropped as well: it needs the dom0 user to point `detach` at a device that was never split-attached.

<!-- models: rustybird/qubes-split-dm-crypt#6 -->
## Models used for each step of rustybird/qubes-split-dm-crypt#6

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (EXP-U13) |
| verification | Claude Opus 5.5 and Gemini 4 Neon (EXP-U13-ver, live run on Qubes OS 4.3.2) |
| review | earlier: Claude Opus 5.5 (judge JQ21-U13, before filing); this rework: GPT 6.3 Astra (council plan round 1 and prose round 2) |
| text | earlier text: Claude Opus 5.5 and Gemini 4 Neon; this body: Claude Fable 5.1 (draft via prose_writer.py), Claude Opus 5.5 (sentence edits), GPT 6.3 Astra (council cuts, taken as applied) |
| kind judgement | unknown for the original [bug:low] tag (no record in RESUBMIT-ATTRIB or SEC-KIND-XFAM/final); this lane (Claude Opus 5.5) kept it unchanged |
<!-- /models: rustybird/qubes-split-dm-crypt#6 -->

Models used: tests by Claude Opus 5.5 and Gemini 4 Neon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
