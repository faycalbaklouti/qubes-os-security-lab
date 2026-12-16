# arkenoi/qubes-win-idd-driver#11: end-to-end test on bare-metal Qubes OS 4.3.2

PR head tested: `66b6a8721fa47d87cd0ecb5e0ca4eb324a0e1b6e`; base: `6fc6741511b38c9985ee9a3f18dcf1bfce5c1025` (main).
Files compared (sha256 printed at the top of each `run.log`): `dom0/12-install-policy-tagged.sh`,
`dom0/15-install-window-screenshot-service.sh`, `mgmt/10-win-idd-all.policy`.

Environment: bare-metal Qubes OS 4.3.2, dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6
(`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`,
real dom0 Xfce session on `:0`. Throwaway qubes on `fedora-44-xfce`: `e2e-l7-mgmt` (the dev/management qube),
`e2e-l7-victim` (an unrelated qube), `e2e-l7-child` (stands in for a qube the management qube created; it carries
`created-by-e2e-l7-mgmt`, set from dom0), `e2e-l7-shot` (the testbed qube for the window screenshot service).

Driver: `ark-run.sh base|pr` (in this folder), run as root in dom0 under `flock /root/e2e/LOCK`. Every call from the
management qube is a real qrexec call: `qrexec-client-vm <target> admin.vm.tag.Set+<tag>`, `qubes.VMShell`,
`qrexec-client-vm dom0 local.WinWindowShot+e2e-l7-shot`. Adaptations, identical for base and PR:
`10-win-idd-all.policy` is installed with `win-idd-mgmt` renamed to `e2e-l7-mgmt`; in `15-install-window-screenshot-service.sh`
`CALLER=win-idd-mgmt` is changed to `CALLER=e2e-l7-mgmt` (diff printed in the log). `scrot` and `xwininfo` (required by
script 15) were installed in dom0 from Fedora 41 RPMs for the test.

| Check | base (6fc67415) | PR (66b6a872) |
|---|---|---|
| 12: mgmt calls `admin.vm.tag.Set+win-idd-testbed` on unrelated `e2e-l7-victim`, then `qubes.VMShell` | allowed; shell runs in `e2e-l7-victim` | `Request refused` for both |
| 12 / 10: mgmt sets another tag (`qwt-bench`) on `e2e-l7-victim` | allowed | `Request refused` |
| 15: testbed qube halted, a dom0 window titled `dom0 notes about e2e-l7-shot` is open; mgmt asks for the qube's windows | returns a PNG of the dom0 window (manifest rule `title-fallback(no _QUBES_VMNAME)`) | exit 1, nothing returned |
| Regression: mgmt tags / untags its own child; shell in child; screenshot of the running qube's real window | works | works (same) |

Screenshots (inspected): `png/base-C1-captured-dom0-window.png` is what the management qube received on base (the dom0
window). `png/pr-C1-dom0-screen-nothing-captured.png` shows the same dom0 window open during the PR run, where the
service returned nothing. `png/*-C2-captured-qube-window.png` are the regression captures of the qube's own terminal.

Not covered: no Windows guest or win-idd driver was involved (the PR only touches dom0 policy and a dom0 service, which do
not depend on the guest OS); the real `win-idd-mgmt` name and the kit's other install scripts (01-11, 13, 16-20) were not
installed. `e2e-l7-child` got its `created-by-` tag from dom0 instead of being created through `admin.vm.Create`.

Side observation (both base and PR, not changed by this PR): the unquoted heredoc in `12-install-policy-tagged.sh` contains
backtick-quoted command names in comments (`qvm-sync-appmenus`, `qrexec-client-vm <vm> qubes.GetAppmenus`, `qvm-run -q -a ...`),
so bash runs them in dom0 at install time (`line 20: -q: command not found`, `vm: No such file or directory` in `run.log`).
The policy file is still written correctly.

Cleanup: policy files, `/etc/qubes-rpc/local.WinWindowShot`, tags and `xwininfo` were removed at the end of each run
(`policy files left: 0 rpc: 0` in the logs).

Screenshot note: `png/base-C1-captured-dom0-window.png` and `png/*-C2-captured-qube-window.png` are the files the
service itself returned to the management qube (its output, shown as evidence of what leaked). The full-screen
captures of dom0 `:0` taken at the same moments are `png/base-C1-dom0-screen.png`, `png/pr-C1-dom0-screen-nothing-captured.png`
and `out-*/C2-dom0-screen.png`. Full verbatim traces for the PR body: `traces.md`.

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
