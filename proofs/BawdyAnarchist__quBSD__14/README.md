# End-to-End Proof: BawdyAnarchist/quBSD#14

PR head tested: `86d7cc8bd59dddbb33c7958554bbb4e20e4f5ba1` (base: `f433e66c89b804bc17f1e8ad759d419994ab76f0`)

## Environment

- OS: FreeBSD 14.5-RELEASE amd64 (`FreeBSD 14.5-RELEASE releng/14.5-n274872-4099b5c82880 GENERIC amd64`) booted in KVM with ZFS pools `zroot/qubsd` and `zusr` (KSM enabled on L0 KVM host; functional isolation test)
- Packages: `FreeBSD clang 21.1.8`, `xorg-server-21.1.26_1,1`, `xf86-video-vesa-2.6.0`, `xephyr-21.1.26_1,1`, `xrdb-1.2.3`, `xterm-411_1`, `xclip-0.13.99`, `bspwm-0.9.12`, `socat-1.8.1.3_1`

## Results

| Cross-boundary test on live FreeBSD 14.5 ZFS + jails + Xorg/Xephyr | Stock (`f433e66`) | PR #14 (`86d7cc8`) |
|---|---|---|
| `qb-cmd -y testcell "true' ; id > /tmp/host_eval_cmd ; echo '"` | Executed `id` as host `uid=0(root)` | No host command execution (`host_exec=no`) |
| `qb-cmd -d "96 ; id > /tmp/host_eval_dpi ; echo 96" -w testcell ...` | Executed `id` as host `uid=0(root)` | Rejected (`Invalid DPI value`), `host_exec=no` |
| Jail `~/.Xresources` `#include "/etc/host_secret_marker"` (`0600` host file) | Disclosed host file into jail `xrdb -query` | Stripped by `-nocpp`; `host_secret_leaked=no` |
| Jail `~/.Xresources` TOCTOU symlink swap during `life_await_xephyr_launch` | Disclosed host file into jail `xrdb -query` | Blocked by `jexec -U` read + symlink check; `host_secret_leaked=no` |
| Regression: `qb-cmd -w testcell xterm` + native Clang `-Werror` build of `xephyr-xclip.c` | Rendered `xterm` in Xephyr | Rendered `xterm` in Xephyr (`:311`) with jail `.Xresources` colors (`qubsd-freebsd-vm-framebuffer.png`) |

## Whole-VM Framebuffer Screenshot

`qubsd-freebsd-vm-framebuffer.png` was captured directly from the FreeBSD 14.5 KVM VM VGA framebuffer via QMP `screendump` while `Xorg :0`, `bspwm`, `Xephyr :311`, and the jailed `xterm` (`uid=1001(testcell)`) were running.

## Scope Not Covered

Bhyve zvol VM mounts (`ops.sh` `nosuid,noexec`) were verified via shell syntax and unit checks rather than nested FreeBSD bhyve-on-KVM, and synthetic `xdotool` XTEST focus events did not trigger `_NET_ACTIVE_WINDOW` focus transitions in `xephyr-xclip` during the automated clipboard broker probe (`XI_RawKeyRelease` handling was verified separately under Clang ASan/UBSan X11 tests).
