# UNBLOCK-VNC: live sys-gui-vnc-style test of `qubes-run-x11vnc -localhost`

Status: done. The live before/after run on aws4-lab-dom0 (Qubes OS 4.3.2 nested lab) is complete, the
proof is published, the judge-queue manifest is written, and every throwaway lab resource is removed.
The live run corrected one claim of the old plan (see "Framing change"). Recommendation for the judge:
hold under rule 7g, because no user has reported this.

Paths below are relative to `/srv/qubes-lab/runs/completion-20261212/UNBLOCK-VNC/`;
`P/` is `proof/QubesOS__qubes-gui-agent-linux__x11vnc-localhost-live/`.

## Results (dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a)

| Check | Stock `qubes-gui-vnc-4.3.21-1.fc44` | With the 1-line `-localhost` diff | Evidence |
|---|---|---|---|
| `ss -ltnp 'sport = :5900'` in the GUI qube | `0.0.0.0:5900`, `[::]:5900` | `127.0.0.1:5900`, `[::1]:5900` | `P/stock.log`, `P/patched.log`, section "ss -ltnp" |
| NetVM `e2e-vnc-net` to `10.137.0.24:5900`, qube firewall as shipped | `timed out` after 8 s; input policy-drop counter 0 -> 7 packets | the same | section "peer ... as shipped" |
| The same with TCP 5900 opened in the qube (firewall doc rule) | `RFB 003.008`, security types `[1]` (None), `SecurityResult 0 (OK)`, `ServerInit 2048x1536` | `[Errno 111] Connection refused` | section "peer ... tcp/5900 open" |
| `qvm-connect-tcp 5900:e2e-vnc-gui:5900` in `e2e-vnc-cli`, RFB client on `127.0.0.1:5900` | handshake, None, 3,145,728 of 3,145,728 pixels, lightdm greeter | the same | section "client:", `P/vnc-stock.png`, `P/vnc-patched.png` (both viewed: real lightdm-gtk greeter, not blank) |
| x11vnc's own log | `Got connection from client 10.137.0.26` and `... 127.0.0.1` | `-localhost` banner, `The VNC desktop is: localhost:0`, `Got connection from client 127.0.0.1` | section "x11vnc connection log" |
| RFB client inside the GUI qube to `127.0.0.1:5900` and `[::1]:5900` | both accepted | both accepted | `raw/stock-local.log`, `raw/patched-local.log` (also at the end of the run logs) |
| SELinux | Enforcing, x11vnc as `xserver_t`, 1 unrelated AVC (`systemd-oomd`, permissive) | the same | section "packages, SELinux" and "SELinux denials" |

Both runs are fresh boots of the GUI qube with the NetVM attached from boot. The patched run used the
diff applied with `patch(1)` to the installed script in the throwaway template: sha256 `fd5bf549...`
became `71441749...`, `rpm -V qubes-gui-vnc` flags only `/usr/bin/qubes-run-x11vnc`, label stays
`bin_t` (`P/prep-patched.log`). The patched run's gui-info section shows the new hash and the x11vnc
command line with `-localhost` (`P/patched.log`).

## Framing change

The old plan said stock x11vnc is "immediately reachable on the network" once a NetVM is attached.
That is wrong. With a NetVM attached and the qube's own nftables input chain as shipped
(`policy drop`), the NetVM's connection times out on stock too (`P/stock.log`). The unauthenticated
session is reachable only after TCP 5900 is also opened in that firewall. The planned PR body says this
and stays `[bug:low]`: the documented behaviour (`localhost:5900`) plus defence in depth.

## Patch and planned PR

- `patches/0001-qubes-gui-vnc-bind-x11vnc-to-localhost.patch`: one line, `-localhost` added to
  `OPTIONS_VNC`, author faycalbaklouti (noreply), not signed (the judge signs). `patches/x11vnc-localhost.diff`
  is the plain diff the test applied. The `xorg.conf.backup_guivm_vnc` guard of the old 2-line patch is dropped.
- Upstream freshness: `raw/upstream-freshness.txt` (main still `2ff799ab` at 23:53 UTC; the installed
  file differs from main only in the shebang Fedora rewrites).
- `planned/pr-qubes-gui-agent-linux-x11vnc-localhost.md`: title
  `qubes-gui-vnc: bind x11vnc to localhost as documented [bug:low]`, 12 visible lines, table, patched
  screenshot, both runs verbatim in two folds, `Written with AI assistance.` last.
- Duplicate check: `raw/github-duplicate-search.txt` (no issue or PR about the listen address; our only
  open PR on the repo is #280).

## Proof and queue

- Published at tracker commit `c2bd812b0426`:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c2bd812b042666fbeb1b1598d9416ad68e9da2a0/proofs/QubesOS__qubes-gui-agent-linux__x11vnc-localhost-live/README.md
  (logged in ACTIONS.md, 23:52 UTC). Screenshot URLs resolve through LFS (checked with curl, HTTP 200).
- Manifest: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/UNBLOCK-VNC-x11vnc-localhost-pr.json`
  (copy: `manifest-UNBLOCK-VNC-x11vnc-localhost-pr.json`). It supersedes `held/EXP-U10-ver-x11vnc-localhost-pr.md`.

## Environment and cleanup

- Setup of the throwaway qubes (built by the previous session, verified here): `P/setup-state.log`
  (prefs and services as `qvm.sys-gui-vnc` except the deliberate NetVM, all 33 template packages of
  `qvm.sys-gui-template`, the lightdm drop-in, `qubes.ConnectTCP -> /dev/tcp/127.0.0.1`).
- KSM was on on the aws4 KVM host: `raw/ksm-aws4.txt`. It cannot affect listen addresses or connects.
- Cleanup: `P/cleanup.log` (e2e-vnc-gui, -cli, -net, -tpl and `30-e2e-vnc.policy` removed; qvm-ls,
  policy.d, qube dirs, LVM, qubes.xml and Xen domain counts all 0; `default_guivm` still dom0).
  `raw/dom0-workdir-removed.log`: dom0 scratch dir `/root/e2e/unblock-vnc` removed; `/root/e2e/LOCK`
  untouched and SWAP.log has no new entry (no dom0 package was changed).

## Problems on the way (all recorded)

1. The previous session's RFB client crashed parsing the update header after a full handshake
   (`P/attempts/stock-run1-probe-parse-bug.log`). Fixed in `P/scripts/rfb_probe.py`; the whole stock
   run was repeated and that repeat is the published one.
2. `patch` was missing in the template, so the first patched try left the file unchanged; it was stopped
   (`P/attempts/patched-run1-*.log`). `P/scripts/tpl-apply.sh` now installs `patch` in the clone and
   fails unless the `-localhost` line is present.
3. After installing `patch`, dnf's post-install hook `qubes.FeaturesRequest` failed after about 2 minutes
   with `Data vchan connection failed` (`P/prep-patched.log`). It only delayed the step; lab note for
   whoever watches qrexec on aws4 lab1 (dom0 free memory was about 164 MiB at the time).
4. A `pkill -f "run-phase.sh patched"` sent over ssh matched its own remote shell and ended that ssh
   session (exit 255). It was redone with a bracket pattern; nothing else was affected.

## Open

- Judge decision under rule 7g (lane recommends hold), then maintainer-view pre-review (7e), clarity and
  priority judges, signing with C639016166787AC6 on a fork topic branch if it is sent.
- Not covered: a graphical VNC viewer (a minimal RFB client saved the whole framebuffer), running the
  salt formula itself on the stock template, IPv6 from the NetVM side, a Debian GUI qube, bare metal.

## Models

All work in this resumed lane ran on claude-opus-5-5; no step was refused or rerun on another model.
