# arkenoi/qubes-win-idd-driver#11: first end-to-end test on bare-metal Qubes OS 4.3.2

The testbed policy on main let the management qube give an unrelated qube the testbed tag and then open a shell in it. The window screenshot service returned a dom0 window when the testbed qube was halted and the window title contained its name. With PR #11, the tag and shell requests were refused and the service returned nothing. The management qube could still tag, untag and open a shell in its own child qube, and the service still captured the window of a running qube.

The pull request is open on 18 Dec 2026, for arkenoi/qubes-win-idd-driver#10. The branch was reworked on 16 Dec. Both the PR and the issue link [the revised test record](../arkenoi__qubes-win-idd-driver__11-r2/README.md). This page tested the first head, `66b6a872`.

## Result

| Check | Base `6fc67415` | PR `66b6a872` |
|---|---|---|
| Script 12: the management qube calls `admin.vm.tag.Set+win-idd-testbed` on an unrelated qube, then `qubes.VMShell` | allowed, and the shell runs in the unrelated qube | `Request refused` for both |
| Scripts 12 and 10: the management qube sets another tag, `qwt-bench`, on the unrelated qube | allowed | `Request refused` |
| Script 15: the testbed qube is halted, a dom0 window whose title contains its name is open, and the management qube asks for the windows of the testbed qube | returns a PNG of the dom0 window (manifest rule `title-fallback(no _QUBES_VMNAME)`) | exit 1, nothing returned |
| Regression: the management qube tags and untags its own child qube, opens a shell in it, and captures the real window of the running testbed qube | works | works the same |

## Screenshots

The full-screen captures of dom0 `:0` during the screenshot check are [`png/base-C1-dom0-screen.png`](png/base-C1-dom0-screen.png) and [`png/pr-C1-dom0-screen-nothing-captured.png`](png/pr-C1-dom0-screen-nothing-captured.png). The second shows the same dom0 window open during the PR run, when the service returned nothing.

[`png/base-C1-captured-dom0-window.png`](png/base-C1-captured-dom0-window.png) is the file the service itself returned to the management qube on base: the dom0 window. `png/base-C2-captured-qube-window.png` and `png/pr-C2-captured-qube-window.png` are the regression captures of the terminal of the testbed qube, and `out-base/C2-dom0-screen.png` and `out-pr/C2-dom0-screen.png` the full screens at those moments.

## Setup

- Base `main`: `6fc6741511b38c9985ee9a3f18dcf1bfce5c1025`. PR head: `66b6a8721fa47d87cd0ecb5e0ca4eb324a0e1b6e`. Files compared: `dom0/12-install-policy-tagged.sh`, `dom0/15-install-window-screenshot-service.sh` and `mgmt/10-win-idd-all.policy`. Their sha256 are at the top of each `run.log`.
- Bare-metal Qubes OS 4.3.2, dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, and the real dom0 Xfce session on `:0`.
- Four throwaway qubes on `fedora-44-xfce`: the management qube, which is the dev qube of the kit, an unrelated qube, a child qube, and the testbed qube for the window screenshot service. Their names in the logs begin with `e2e-l7-`. The child simulates a qube created by the management qube, with its `created-by-` tag set from dom0.
- Driver: [`ark-run.sh`](ark-run.sh) `base|pr`, run as root in dom0 under `flock /root/e2e/LOCK`. Every call from the management qube is a real qrexec call: `qrexec-client-vm <target> admin.vm.tag.Set+<tag>`, `qubes.VMShell`, and `qrexec-client-vm dom0 local.WinWindowShot+<testbed qube>`.
- Adaptations, the same for base and PR: `10-win-idd-all.policy` is installed with `win-idd-mgmt` renamed to the name of the management qube, and `CALLER=win-idd-mgmt` in `15-install-window-screenshot-service.sh` is changed the same way. The log prints that diff.
- `scrot` and `xwininfo`, which script 15 needs, were installed in dom0 from Fedora 41 RPMs for the test.

## Not covered

- No Windows guest or win-idd driver was involved. The PR only touches dom0 policy and a dom0 service, which do not depend on the guest OS.
- The real `win-idd-mgmt` name, and the other install scripts of the kit (01-11, 13, 16-20).
- The child qube got its `created-by-` tag from dom0 instead of being created through `admin.vm.Create`.

## Seen on base and PR alike

The heredoc in `12-install-policy-tagged.sh` is unquoted and contains command names in backticks inside comments (`qvm-sync-appmenus`, `qrexec-client-vm <vm> qubes.GetAppmenus`, `qvm-run -q -a ...`). So bash runs them in dom0 at install time: `run.log` shows `line 20: -q: command not found` and `vm: No such file or directory`. The policy file is still written correctly. 

## Cleanup

Policy files, `/etc/qubes-rpc/local.WinWindowShot`, tags and `xwininfo` were removed at the end of each run. The logs end with `policy files left: 0 rpc: 0`.

## Files

- [`ark-run.sh`](ark-run.sh): the driver. [`shot.sh`](shot.sh): a full-screen PNG of dom0 `:0`. [`dom0win.py`](dom0win.py): opens a dom0 window with a given title.
- [`out-base/`](out-base/) and [`out-pr/`](out-pr/): `run.log`, the installed `15.sh` and the captures of each run.
- [`png/`](png/): the screenshots named above.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the full traces and test summary for the PR description.

<!-- models: arkenoi/qubes-win-idd-driver#10 -->
## Models used for each step of arkenoi/qubes-win-idd-driver#10

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (Qubes OS 4.3.2 dom0 run on the proof page) |
| fix | Gemini 4 Neon (PR #11 patch, per attribution records) |
| review | Claude Opus 5.5 (earlier judge review) |
| earlier text | Gemini 4 Neon (original body), Claude Opus 5.5 (later edits) |
| plan | Claude Opus 5.5 (this lane, 16 Dec) |
| plan critique | GPT 6.3 Astra (council round 2) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context; round-4 rewrite of the item-2 _QUBES_VMNAME clause by prose_writer.py, model claude-opus-5-5; restorations of cut facts by Claude Opus 5.5 in this lane) |
| text critique | Gemini 4 Neon via ai-gateway (round 1), GPT 6.3 Astra (rounds 3 and 4) |
<!-- /models: arkenoi/qubes-win-idd-driver#10 -->

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
