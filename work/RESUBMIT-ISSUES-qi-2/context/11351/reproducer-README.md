# Trace 42 lab-assisted live Qubes OS 4.3.2 harness (`P4-01` / `08-MEDIUM`)

This folder holds the guest C test program, the dom0 X11 measurement script, and the dom0 driver script that recorded [Trace 42 `.txt`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) / [`.cast`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.cast) and its [20 full-screen PNG screenshots](../../traces/42-shots/) on Qubes OS 4.3.2 for [`08-MEDIUM`](../../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md).

**What the test checks:** on the default Xfce desktop (`:0`, 31-pixel top panel), whether a compromised qube can make one of its own windows cover the `[qube-name]` text of its title bar and the coloured frame on its left, right and bottom sides while leaving only a thin band in the qube's colour visible at the top of the window (`qubes-gui-daemon` 4.3.18 and 4.3.20).

## Safety and lab-assisted scope

- **Isolated test system and throwaway qube only:** Run these scripts **only** on an isolated test Qubes OS 4.3.2 machine against a dedicated throwaway AppVM created with no network (`netvm=""`), and remove that throwaway AppVM right afterwards. Never run them against a qube you use for real work or on a production system.
- **Lab-assisted on both sides:**
  1. **Inside the throwaway qube (needs root in the qube):** `qubes-gui-agent.service` is stopped and `t42_guest_icccm` runs in its place over the real Xen vchan (`libvchan_server_init(0, 6000, 4096, 4096)`) and real shared grant pages (`xengntshr_share_pages`) painted plain green (`0x00ff00`). No attack from an unmodified application running behind the stock GUI agent is shown.
  2. **In dom0 (test plumbing):** `t42_dom0_measure.py` connects to `:0` via `python3-xlib`, kills any running `qubes-guid` for the throwaway qube's domain ID, and starts the `qubes-guid` binary under test by hand (runs 1 to 4 of `run_trace_42.sh`), or passes `QVM_START_DAEMON` to start the installed `/usr/bin/qubes-guid` via `/usr/bin/qvm-start-daemon` after setting `qvm-features t42-gui-vm gui-override-redirect disabled` (run 5). Because the qube's stock GUI agent is stopped during the test, `qvm-start-daemon`'s `qubes.SetMonitorLayout` call in `QVM_START_DAEMON` mode waits until that `qrexec-client` process gives up or is killed by hand (the 651.5-second pause recorded in Trace 42).
- **Stock packages stay untouched:** `run_trace_42.sh` never overwrites `/usr/bin/qubes-guid` and runs `rpm -V qubes-gui-daemon` at the start and at the end.

## Files

| File | SHA-256 | Role |
|---|---|---|
| [`t42_guest_icccm.c`](t42_guest_icccm.c) | `e06560897c0d2df5063e40b6041c00c98119b2f1823be6a0c35dd7530485c0c3` | Guest C program: connects to `qubes-guid` over Xen vchan + grant pages, paints `0x00ff00`, and executes stdin commands (`CREATE`, `MINIMIZE`, `UNMAP`, `S09`, `CONFIGURE`, `FULLSCREEN`, `PAINT`, `SETTLE`, `DESTROY`, `QUIT`). |
| [`t42_dom0_measure.py`](t42_dom0_measure.py) | `ed25fd071c13d19ecbe37654a7bd9efb727c1eceeac8a20cf76d0abf9d9bde72` | dom0 Python 3 measurement script (`python3-xlib`): drives `t42_guest_icccm` over `qvm-run --no-gui`, checks X11 frame / `override_redirect` state, counts red `0xcc0000` border and green `0x00ff00` qube pixels on `:0`, and saves trial-0 full-screen PNGs. |
| [`run_trace_42.sh`](run_trace_42.sh) | `a59675aac787a9ebbf63ecd7ba74c63c6be36ce09f0d2ec6965d03a6af6adab5` | The five-run dom0 shell driver that recorded Trace 42 (installed stock 4.3.18, 4.3.18 + fix, signed 4.3.20 binary, 4.3.20 + fix, and stock 4.3.18 + [`WORKAROUNDS.md §18.2`](../../advisories/WORKAROUNDS.md#182-a-qube-hiding-its-name-and-three-sides-of-its-window-frame-p4-01)) and removed `t42-gui-vm` afterwards. |

## 1. Compile `t42_guest_icccm.c`

Compile inside a Fedora build qube or container where `gcc`, `pkgconf-pkg-config`, `qubes-libvchan-xen-devel`, `xen-devel`, and `qubes-gui-common-devel` (for `<qubes-gui-protocol.h>`) are installed. Build in a temporary directory so no compiled binary is left in the repository:

```bash
mkdir -p /tmp/t42-build
cp t42_guest_icccm.c /tmp/t42-build/
cd /tmp/t42-build
gcc -O2 -Wall -Wextra -Werror t42_guest_icccm.c $(pkg-config --cflags --libs vchan-xen xengnttab) -o t42_guest_icccm
```

*(If `<qubes-gui-protocol.h>` is read from a `qubes-gui-common` checkout rather than `/usr/include`, add `-I/path/to/qubes-gui-common/include`.)*

## 2. Isolated throwaway VM setup, single-binary run, and cleanup

On an isolated test Qubes OS 4.3.2 dom0 (with `t42_guest_icccm` and `t42_dom0_measure.py` placed in `/var/tmp/t42/` and `mkdir -p /var/tmp/t42/shots`):

```bash
# 1. Create and start an offline red throwaway AppVM:
qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm="" t42-gui-vm
qvm-features --unset t42-gui-vm gui-override-redirect 2>/dev/null || true
qvm-start t42-gui-vm
DOMID=$(qvm-prefs t42-gui-vm xid)

# 2. Copy the guest test binary in and stop the stock GUI agent inside t42-gui-vm:
qvm-run --pass-io -u root --no-gui t42-gui-vm \
  "cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm && systemctl stop qubes-gui-agent.service" \
  < /var/tmp/t42/t42_guest_icccm

# 3. Measure 5 trials on :0 against the installed /usr/bin/qubes-guid (or pass a rebuilt qubes-guid path):
python3 /var/tmp/t42/t42_dom0_measure.py t42-gui-vm "$DOMID" /usr/bin/qubes-guid run1-stock /var/tmp/t42/shots 5
```

**Expected summary line (`[C-600x450@0,0]` state):**
- **Stock `qubes-gui-daemon` 4.3.18 or 4.3.20 (before mitigation):** `framed_ovr_bad_states=5/5` (`BAD(framed+ovr+mapped)`, `border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642)`, `70.8% covered, upper_frame_rows_uncovered=7`).
- **With commit 1/2 of [`patches/verified/post-saturation/p4-gui-x11/`](../../patches/verified/post-saturation/p4-gui-x11/README.md) or after `qvm-features t42-gui-vm gui-override-redirect disabled` (`QVM_START_DAEMON` mode):** `framed_ovr_bad_states=0/5` (`0.0% covered`).

To run the full five-stage matrix in [`run_trace_42.sh`](run_trace_42.sh), also place the comparison binaries named at the top of that script (`qubes-guid.plain-v4318-post-p4`, `qubes-guid.rpm-v4320`, `qubes-guid.plain-v4320-post-p4`) in `/var/tmp/t42/`.

**Cleanup (dom0):**

```bash
qvm-shutdown --wait t42-gui-vm || qvm-kill t42-gui-vm || true
qvm-remove -f t42-gui-vm
rm -rf /var/tmp/t42
rpm -V qubes-gui-daemon
```
