# qubes-app-linux-input-proxy: all tracker patches DO_NOT_SEND

Upstream main 6a517c4 (v1.0.47, 2026-10-27; same as the audit base). All three QubesOS patch files
still apply (`git apply --check`), so the code they change is unchanged.

## Does a compromised sys-usb gain anything beyond the design?
No. By design, once the user allows `qubes.InputKeyboard/Mouse/Tablet` from sys-usb, sys-usb can type
and move the pointer in dom0. The dom0 receiver (`input-proxy-receiver`, run by the qrexec services with
fixed arguments `--keyboard --mouse`, `--mouse`, `--mouse --tablet`) ANDs the sender's capabilities with
its own and registers only those. None of the patches changes what sys-usb can inject:

| Tracker patch | What it fixes | Reachable by sys-usb? | Verdict |
|---|---|---|---|
| frontiers 1/5 (fuzz build -Wall -Wextra -Werror; also resets getopt state in the fuzzer) | fuzz harness only | no (test code) | DO_NOT_SEND: harness tooling, no product change |
| frontiers 2/5 `input-proxy-arg` byte allow-list | device-controlled PHYS/UNIQ chars in QREXEC_ARG | the sender runs in sys-usb; a compromised sys-usb can call the service with any argument anyway, and qrexec-daemon already replaces invalid chars in arguments from VMs | DO_NOT_SEND: no boundary, no demonstrated user-visible failure |
| frontiers 3/5 `qubes-input-sender` service-name check, `%q` quoting | dom0-as-sender path (sys-gui-gpu setups) with a device-controlled serial; event path comes from systemd `%i` | only a USB device plugged into dom0 itself, which can already type into dom0 | DO_NOT_SEND: edge config, no gain beyond a keyboard |
| frontiers 4/5 `--name` strdup (invalid free) | `free()` of argv memory | no: no shipped service or other Qubes repo passes `--name` (grep over 204 repos) | DO_NOT_SEND: dom0-local manual use only |
| frontiers 5/5 calloc/strdup NULL checks | OOM handling | no | DO_NOT_SEND: hygiene |
| post-saturation/p5 `*_CNT` capability bits (main and r43 identical) | REL/LED codes 16..63 pass the filter | yes, but the commit message itself records that the kernel drops codes above REL_MAX/LED_MAX in `input_handle_event()` | DO_NOT_SEND: no effect |
| saturation/s4 sudoers `event[0-9][0-9]`, `[0-9][0-9][0-9]`; read_all/write_all EINTR | autostart retry (`qubes-input-trigger --all --wait-for-gui`) uses `sudo systemctl start ...@eventN` and sudoers only matches one digit | n/a (functional) | DO_NOT_SEND: only matters in a sys-usb without passwordless root (minimal templates), with a device present before the GUI session, an `ask` policy and N >= 10; not reproduced live; the same file is changed by open PR QubesOS/qubes-app-linux-input-proxy#43 (fepitre). Could be raised as a suggestion there if that PR is revisited. EINTR/0-byte write changes have no observed effect (no signal handlers interrupt these loops in practice) |
| ecosystem 40-alpine-qports-qubes-input-proxy-v2.diff | Alpine packaging (OpenRC) | not a QubesOS repo | out of this lane's scope |

Evidence tier for this verdict: source reading on 6a517c4 plus the tracker's earlier ASan/UBSan runs
(`verification/verified-patches/frontiers/build-fwupd-input-pciback-SUMMARY.md`); nothing new was
run in this pass because no item is proposed for submission.

Proposed tracker note: "qubes-app-linux-input-proxy: not sent upstream. The fixes are fuzz-harness,
OOM and dom0-local `--name` hygiene, plus a sudoers pattern for event10+ that only matters without
passwordless root; none changes what sys-usb can do beyond the input-proxy design."
