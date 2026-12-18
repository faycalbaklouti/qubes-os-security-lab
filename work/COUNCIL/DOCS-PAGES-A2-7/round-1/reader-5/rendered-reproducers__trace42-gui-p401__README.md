# Trace 42 harness: a qube's window covering its own name and frame (`08-MEDIUM`)

A compromised qube can cover `[qube-name]` in its own window's title bar and the left, right and bottom edges of its frame. Only a thin band in the qube's colour remains visible at the top. The test runs on the default Xfce desktop (`:0`, with a 31-pixel top panel) against `qubes-gui-daemon` 4.3.18 and 4.3.20.

The three files below recorded [Trace 42 `.txt`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) and [`.cast`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.cast), with its [20 full-screen PNG screenshots](../../traces/42-shots/), on Qubes OS 4.3.2. It backs advisory [`08-MEDIUM`](../../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md), listed as `P4-01` in the workarounds.

## Expected result

For `[C-600x450@0,0]`:

| `qubes-gui-daemon` | Summary line |
|---|---|
| Stock 4.3.18 or 4.3.20, before mitigation | `framed_ovr_bad_states=5/5` (`BAD(framed+ovr+mapped)`, `border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642)`, `70.8% covered, upper_frame_rows_uncovered=7`) |
| With commit 1/2 of the [`p4-gui-x11` patches](../../patches/verified/post-saturation/p4-gui-x11/README.md), or after `qvm-features t42-gui-vm gui-override-redirect disabled` (`QVM_START_DAEMON` mode) | `framed_ovr_bad_states=0/5` (`0.0% covered`) |

## Safety and lab-assisted scope

Run these scripts **only** on an isolated test Qubes OS 4.3.2 machine, against a dedicated throwaway AppVM created with no network (`netvm=""`). Remove that AppVM right afterwards. Never run them against a qube you use for real work or on a production system.

Both sides need lab assistance:

1. Inside the throwaway qube, which needs root in the qube, `qubes-gui-agent.service` is stopped and `t42_guest_icccm` runs in its place. It uses the real Xen vchan (`libvchan_server_init(0, 6000, 4096, 4096)`) and real shared grant pages (`xengntshr_share_pages`), painted plain green (`0x00ff00`). No attack from an unmodified application running behind the stock GUI agent is shown.
2. In dom0, `t42_dom0_measure.py` connects to `:0` with `python3-xlib`, kills any running `qubes-guid` for the domain ID of the throwaway qube, and starts the `qubes-guid` binary under test by hand (runs 1 to 4 of `run_trace_42.sh`). In run 5 it passes `QVM_START_DAEMON` instead: it sets `qvm-features t42-gui-vm gui-override-redirect disabled` and starts the installed `/usr/bin/qubes-guid` through `/usr/bin/qvm-start-daemon`. Because the stock GUI agent of the qube is stopped, the `qubes.SetMonitorLayout` call of `qvm-start-daemon` in this mode waits until its `qrexec-client` process gives up or is killed by hand. This accounts for Trace 42's 651.5-second pause.

The stock packages stay untouched. `run_trace_42.sh` never overwrites `/usr/bin/qubes-guid`, and it runs `rpm -V qubes-gui-daemon` at the start and at the end.

## Files

| File | Role |
|---|---|
| [`t42_guest_icccm.c`](t42_guest_icccm.c) | Guest C program. It connects to `qubes-guid` over Xen vchan and grant pages, paints `0x00ff00`, and runs commands from stdin: `CREATE`, `MINIMIZE`, `UNMAP`, `S09`, `CONFIGURE`, `FULLSCREEN`, `PAINT`, `SETTLE`, `DESTROY`, `QUIT`. |
| [`t42_dom0_measure.py`](t42_dom0_measure.py) | dom0 Python 3 measurement script (`python3-xlib`). It drives `t42_guest_icccm` over `qvm-run --no-gui`, checks the X11 frame and `override_redirect` state, counts red `0xcc0000` border pixels and green `0x00ff00` qube pixels on `:0`, and saves the full-screen PNGs of trial 0. |
| [`run_trace_42.sh`](run_trace_42.sh) | The five-run dom0 shell driver that recorded Trace 42. It removed `t42-gui-vm` afterwards. |

The five runs use:

1. installed stock 4.3.18
2. 4.3.18 with the fix
3. the signed 4.3.20 binary
4. 4.3.20 with the fix
5. stock 4.3.18 with [`WORKAROUNDS.md §18.2`](../../advisories/WORKAROUNDS.md#182-a-qube-hiding-its-name-and-three-sides-of-its-window-frame-p4-01)

SHA-256 checksums for the three files (`sha256sum -c`):

```text
e06560897c0d2df5063e40b6041c00c98119b2f1823be6a0c35dd7530485c0c3  t42_guest_icccm.c
ed25fd071c13d19ecbe37654a7bd9efb727c1eceeac8a20cf76d0abf9d9bde72  t42_dom0_measure.py
a59675aac787a9ebbf63ecd7ba74c63c6be36ce09f0d2ec6965d03a6af6adab5  run_trace_42.sh
```

## 1. Compile `t42_guest_icccm.c`

Compile in a Fedora build qube or container with `gcc`, `pkgconf-pkg-config`, `qubes-libvchan-xen-devel`, `xen-devel` and `qubes-gui-common-devel` installed. The last one provides `<qubes-gui-protocol.h>`. Build in a temporary directory to keep the binary out of the repository:

```bash
mkdir -p /tmp/t42-build
cp t42_guest_icccm.c /tmp/t42-build/
cd /tmp/t42-build
gcc -O2 -Wall -Wextra -Werror t42_guest_icccm.c $(pkg-config --cflags --libs vchan-xen xengnttab) -o t42_guest_icccm
```

If `<qubes-gui-protocol.h>` comes from a `qubes-gui-common` checkout rather than `/usr/include`, add `-I/path/to/qubes-gui-common/include`.

## 2. Set up the throwaway qube, run one binary, clean up

On an isolated test Qubes OS 4.3.2 dom0, place `t42_guest_icccm` and `t42_dom0_measure.py` in `/var/tmp/t42/` and run `mkdir -p /var/tmp/t42/shots`. Then:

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

Compare the summary with the [expected result](#expected-result).

To run the full five-stage matrix in [`run_trace_42.sh`](run_trace_42.sh), also place the comparison binaries named at the top of that script in `/var/tmp/t42/`: `qubes-guid.plain-v4318-post-p4`, `qubes-guid.rpm-v4320` and `qubes-guid.plain-v4320-post-p4`.

Clean up in dom0:

```bash
qvm-shutdown --wait t42-gui-vm || qvm-kill t42-gui-vm || true
qvm-remove -f t42-gui-vm
rm -rf /var/tmp/t42
rpm -V qubes-gui-daemon
```

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
