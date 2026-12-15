# L7: Windows / QWT PRs, end-to-end proof (status 2026-12-12 ~11:40 UTC)

## Environment built (bare-metal perf2bm, Qubes OS 4.3.2, Xen 4.19.6, dom0 has no KSM)
- `e2e-l7-win`: Windows 11 Enterprise Evaluation (10.0.26300.9457) StandaloneVM created with
  qvm-create-windows-qube at QubesOS/qvm-create-windows-qube#102 head 4f27f290 (resources qube
  `e2e-l7-winmgmt`, ISO sha256 bc3f2408...0e38 = Microsoft's published hash), stock
  qubes-windows-tools-4.3.0-1 (r4.3 current-testing, built from exactly the PR bases:
  core-agent-windows 02d51a1, windows-utils 4bc6beb, gui-agent-windows e32cf3a), seamless mode.
  The eval licence reports "grace time expired" offline, so WLMS (hourly forced shutdown) was set
  to Start=4 via a SYSTEM scheduled task and the qube rebooted (test-environment change, stated in proofs).
  Second local standard user `e2euser` created for #19.
- `e2e-l7-winbuild`: clone of `e2e-l7-win` with the EWDK ISO (sha256 9a23f339..., the hash pinned in
  qubes-builderv2 tools/windows/deps.txt) attached as cdrom; builds with qubes-builderv2's documented
  local build script (`build_windows/scripts/local/build.ps1`, components in dependency order,
  pvdrivers submodules populated). Offline adaptation: builder `sign.ps1` without the RFC3161
  timestamp (`/tr`), because the build qube has no network. Driver script: `winbuild/build-all.ps1`
  (base + variants pr11, pr19(=pr11+pr19), pr20, pr21, pr15, pr16; outputs `C:\b\out\<variant>`).
- Patched `qubes-guid` for #16 (gui-daemon 4d8c251 + env-gated hook: F12 sent as an out-of-range
  keycode), `/root/e2e/L7/guid/qubes-guid-e2e` (sha256 21e143da...).
- dom0 helpers in `/root/e2e/L7/`: `qw` (retry while qubesd restarts), `wps` (run a PowerShell
  script in a Windows qube via qubes.Filecopy from e2e-l7-mgmt), `fullshot.sh` (full-screen :0
  capture; caller holds `LOCK.display`), `run-pr20.sh`, `procs.ps1`. Policy `/etc/qubes/policy.d/25-e2e-l7.policy` (remove at end).
- Incident 10:36: thin pool `vm-pool-tpool` and `vm-e2e-l7-winbuild-root` were left suspended
  (qubesd restarted by another lane during my qvm-clone); qubesd hung 8 min; fixed with
  `dmsetup resume` on both (`/root/e2e/L7/incident.log`).

## Per-PR status
| PR | Status | Proof / notes |
|---|---|---|
| arkenoi/qubes-win-idd-driver#11 | FULL, published (tracker 9241de6), PR body updated | proofs/arkenoi__qubes-win-idd-driver__11 |
| QubesOS/qubes-core-agent-windows#19 | before run done (live: standard user got `nt authority\system` and `host\user` handlers); after pending build | /root/e2e/L7/runs/pr19-before.txt |
| QubesOS/qubes-core-agent-windows#20 | before run done (live: NUL-terminated `C:\Windows\System32\calc.exe` / `cmd.exe` / `file:///...calc.exe` started Calculator and cmd); after pending build | /root/e2e/L7/runs/pr20-before2/ |
| QubesOS/qubes-core-agent-windows#21 | pending build | |
| QubesOS/qubes-windows-utils#11 | pending build (tested through #19 + regression with stock callers) | |
| QubesOS/qubes-gui-agent-windows#15 | pending build | |
| QubesOS/qubes-gui-agent-windows#16 | pending build; patched guid ready | |
| QubesOS/qvm-create-windows-qube#102 | PR head used to create e2e-l7-win (policy added and removed); install.sh + Ctrl-C runs pending | |
| Whonix/Whonix-Installer#5 | not started (needs Windows + VirtualBox) | |

## Side observations
- arkenoi `dom0/12-install-policy-tagged.sh` (main and PR): unquoted heredoc runs backtick-quoted
  command names from its comments in dom0 at install time (not changed by #11).
- QWT open-url (stock): `malloc(4096)` buffer without NUL termination; requests without a trailing NUL
  usually fail with "file not found", a caller-supplied NUL makes local paths run.
