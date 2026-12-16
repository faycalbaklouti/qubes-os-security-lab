# qubes-keepass: re-check of the Xfce window id fix (16 Dec 2026)

This folder belongs to [codewhitesec/qubes-keepass#14](https://github.com/codewhitesec/qubes-keepass/pull/14). It shows two things. First, the revised PR commit has exactly the tree that was tested end to end on real hardware. Second, the fix still behaves the same with the current Fedora 44 packages. The live test itself is in the [original proof folder](../codewhitesec__qubes-keepass__xfce-window-id/README.md): Qubes OS 4.3.2 on real hardware, an Xfce dom0, a vault qube with KeePassXC and rofi, and the password reaching the app qube's clipboard.

## Same tree as the live test

The PR's commit was written again on 16 Dec with a new commit message. The code is unchanged. `tree-equality.log` applies the tested patch from the original proof folder (`patch/0001-Find-the-focused-window-on-Xfce.patch`) to upstream `cd22a38` and compares trees:

| | tree |
|---|---|
| tested patch applied to `cd22a38` | `b6f631db44fa219bae7886f1387b2f9e5ae2d1f7` |
| revised PR commit | `b6f631db44fa219bae7886f1387b2f9e5ae2d1f7` |
| PR head before the revision (`d87d050`) | `b6f631db44fa219bae7886f1387b2f9e5ae2d1f7` |

The trees match, so the live result applies to the revised commit as it is.

## Current packages, xfwm4 and i3

`wm-check.sh` runs in a Fedora 44 container with xfwm4 4.20.0, i3 4.25.1 and xprop 1.2.8 on Xvfb. For each window manager it opens one window carrying `_QUBES_VMNAME=work` and `_QUBES_LABEL=3`, focuses it, and runs three copies of `qubes-keepass-dom0.sh` under `bash -x`: upstream (`stock`), this fix (`optA`), and an alternative that was considered and not used (`optB`, `xprop -root 32x ' $0'`). `qvm-check` and `qvm-run` are stubs, so the log shows the window id the script read and whether it reached `qvm-run`. It doesn't show the vault side; that part is in the live test.

| | xfwm4 (`window id # 0xa0000c, 0x0`) | i3 (`window id # 0x60000c`) |
|---|---|---|
| upstream | `ID=0x0`, no `qvm-run` | `ID=0x60000c`, `qvm-run` for `work` |
| this fix | `ID=0xa0000c`, `qvm-run` for `work` | `ID=0x60000c`, `qvm-run` for `work` |

Full output: `wm-check-options.log`.

To run it again, put the variants in `work/<name>/qubes-keepass-dom0.sh` beside the script, then:

```
podman run --rm -v "$PWD":/work registry.fedoraproject.org/fedora:44 bash -c \
  'dnf -y -q install xorg-x11-server-Xvfb xfwm4 i3 xprop xdotool xterm dbus-x11 >/dev/null; bash /work/wm-check.sh stock optA'
```

`shellcheck.log`: shellcheck 0.9.0 reports the same 10 findings on upstream and on the fix, so the change adds none.

KSM doesn't affect anything here: there are no timing or memory measurements.

<!-- models: codewhitesec/qubes-keepass#14 -->
## Models used for each step of codewhitesec/qubes-keepass#14

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | none (problem reported by a person: n1ete in codewhitesec/qubes-keepass#10) |
| verification | earlier real-hardware end-to-end run: Claude Fable 5.2 and Gemini 4 Carbon (RESUBMIT-ATTRIB); this lane's tree-equality check and Fedora 44 container re-check: Claude Opus 5.5 |
| code | Claude Opus 5.5 (written again in lane RESUBMIT-V3-codewhitesec-qubes-keepass, transcript /srv/lanes/RESUBMIT-V3-codewhitesec-qubes-keepass/out.jsonl on aws2; the earlier patch author is unknown per RESUBMIT-ATTRIB, and none of its code was reused, although the rewrite gives the same tree) |
| review | earlier pre-posting review: unknown (RESUBMIT-ATTRIB), council plan, patch and shape rounds 1-3: GPT 6.3 Astra, body prose rounds 1-2 (cut and reader): GPT 6.3 Astra |
| text | Claude Opus 5.5 (prose_writer.py, then the lane's edits and the disclosure sentence); cuts by GPT 6.3 Astra |
| kind judgement | Claude Opus 5.5 (this lane), with GPT 6.3 Astra agreeing in plan round 1 |
<!-- /models: codewhitesec/qubes-keepass#14 -->
