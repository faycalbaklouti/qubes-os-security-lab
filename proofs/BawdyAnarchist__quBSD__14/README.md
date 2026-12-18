# quBSD#14, earlier head `86d7cc8`: host commands and host-file reads from jails, before and after

On the tested quBSD base, two crafted arguments to its command tool each ran a command as root on the host. The X resources file of a jail could also show a root-only host file inside the jail, through an `#include` line or a symlink swap. This record tests an earlier version of the pull request, head `86d7cc8` on base `f433e66`. With that head none of the four cases worked, and a normal `xterm` from the jail still opened in Xephyr.

The runs used FreeBSD 14.5 with ZFS and real jails, in a VM under KVM, with Xorg on the VGA framebuffer of the VM and one Xephyr per jail. The full output is in [`trace-before-stock.log`](trace-before-stock.log) and [`trace-after-pr14.log`](trace-after-pr14.log).

This head is no longer the pull request. Upstream fixed most of what it changed in its own commits on 12 December 2026 (`ac75170` to `ff1a077`). The audit's [comment on quBSD#13](https://github.com/BawdyAnarchist/quBSD/issues/13#issuecomment-7655564174) lists the state of each item. [BawdyAnarchist/quBSD#14](https://github.com/BawdyAnarchist/quBSD/pull/14) is now a two-line clipboard fix at head `33d8fc0d`, open on 18 December 2026. Its test is in the [rebased record](../BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md).

## Result

| Test | Base `f433e66` | Head `86d7cc8` |
|---|---|---|
| 1a: quote breakout in a `qb-cmd` command | ran `id` as host root | `id` didn't run on the host |
| 1b: commands in the `-d` DPI value | ran `id` as host root | rejected, `id` didn't run on the host |
| 2a: `#include` of a host file in the X resources | host file shown in the jail | stripped by `-nocpp` |
| 2b: symlink swap of the X resources while Xephyr starts | host file shown in the jail | blocked by a `jexec -U` read and a symlink check |
| Normal use: `qb-cmd -w testcell xterm` | `xterm` opened in Xephyr | `xterm` opened in Xephyr with the jail colours |

Test inputs:

- Test 1a ran `qb-cmd -y testcell "true' ; id > /tmp/host_eval_cmd ; echo '"`.
- Test 1b ran `qb-cmd -d "96 ; id > /tmp/host_eval_dpi ; echo 96" -w testcell ...`.
- Test 2a put `#include "/etc/host_secret_marker"` into the jail `~/.Xresources`. The host file has mode `0600`.
- Test 2b swapped the jail `~/.Xresources` for a symlink to the same host file while `life_await_xephyr_launch` waited.

On the base, the host file showed up in `xrdb -query` inside the jail. With the head, test 1b printed `Invalid DPI value`. Every test logged `host_exec=no` or `host_secret_leaked=no`. The lines from [`trace-before-stock.log`](trace-before-stock.log):

```text
[stock] TEST 1a (_CMD quote-breakout eval on host): rc=0 host_exec=YES_HOST_ROOT_EXEC(uid=0(root) gid=0(wheel) groups=0(wheel),5(operator))
[stock] TEST 1b (-d DPI eval injection on host): host_exec=YES_HOST_ROOT_EXEC(uid=0(root) gid=0(wheel) groups=0(wheel),5(operator)) msg=Xft.dpi: 96 
testcell: created
[stock] TEST 2a (jail .Xresources #include host file): host_secret_leaked=YES_LEAKED_HOST_FILE xrdb=*secretHash:	SUPERSECRET_HOST_MASTER_PASSWD_HASH;XTerm*background:	black;
testcell: created
[stock] TEST 2b (jail .Xresources TOCTOU symlink swap race): host_secret_leaked=YES_LEAKED_HOST_FILE xrdb=*secretHash:	SUPERSECRET_HOST_MASTER_PASSWD_HASH;
```

The same tests from [`trace-after-pr14.log`](trace-after-pr14.log):

```text
[patched] TEST 1a (_CMD quote-breakout eval on host): rc=0 host_exec=no
[patched] TEST 1b (-d DPI eval injection on host): host_exec=no msg=  Invalid DPI value: 96 ; id > /tmp/host_eval_dpi ; echo 96 
testcell: created
[patched] TEST 2a (jail .Xresources #include host file): host_secret_leaked=no xrdb=XTerm*background:	black;
testcell: created
[patched] TEST 2b (jail .Xresources TOCTOU symlink swap race): host_secret_leaked=no xrdb=;
```

The host command in tests 1a and 1b was `id`, so "didn't run on the host" is about that command. A native Clang `-Werror` build of `xephyr-xclip.c` is also reported for this run. That claim is only in [the summary written for the pull request](tested-paragraph.md), and its log is not in this folder.

## Screenshot of the whole VM screen

[`qubsd-freebsd-vm-framebuffer.png`](qubsd-freebsd-vm-framebuffer.png) was taken from the VGA framebuffer of the FreeBSD 14.5 VM with the QMP command `screendump`. It shows the screen while `Xorg :0` and `Xephyr :311` were running. The window manager was bspwm, and the jailed `xterm` ran as `uid=1001(testcell)`.

## Environment

- FreeBSD 14.5-RELEASE amd64 in a VM under KVM, with the ZFS pools `zroot/qubsd` and `zusr`. Its kernel is `FreeBSD 14.5-RELEASE releng/14.5-n274872-4099b5c82880 GENERIC amd64`.
- KSM was on in the KVM host. This is a functional isolation test, and it makes no timing claim.
- The compiler was FreeBSD clang 21.1.8.

The packages, as the log header lists them:

```text
xorg-server-21.1.26_1,1
xf86-video-vesa-2.6.0
xephyr-21.1.26_1,1
xclip-0.13.99
xrdb-1.2.3
xterm-411_1
scrot-2.0.0
xdotool-4.20260303.1,1
socat-1.8.1.3_1
bspwm-0.9.12
libX11-1.8.14_1,1
libXi-1.8.4_1,1
libXfixes-6.0.2_1
```

The full commits are `86d7cc8bd59dddbb33c7958554bbb4e20e4f5ba1` for the head and `f433e66c89b804bc17f1e8ad759d419994ab76f0` for the base.

## Not covered

- The VM volumes that `ops.sh` mounts for bhyve, with `nosuid,noexec`. They were checked with shell syntax and unit checks, not in a nested bhyve on KVM.
- The clipboard broker. In the automated clipboard probe, synthetic XTEST focus events from `xdotool` didn't trigger focus transitions in `xephyr-xclip`. Those are `_NET_ACTIVE_WINDOW` transitions, and without them the probe gave no result for the broker. The `XI_RawKeyRelease` handling was checked separately in Clang ASan and UBSan tests, the C harness of the [quBSD#13 record](../BawdyAnarchist__quBSD__issue-13/README.md). The live test of the clipboard fix is in the [rebased record](../BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md).

## Files

- [`trace-before-stock.log`](trace-before-stock.log): the run on the base commit.
- [`trace-after-pr14.log`](trace-after-pr14.log): the run on head `86d7cc8`.
- [`traces.md`](traces.md): the same output in folded blocks.
- Two more logs in [this folder](./): both runs in one log, and the clipboard probe with the Xephyr display it used.
- [`qubsd-freebsd-vm-framebuffer.png`](qubsd-freebsd-vm-framebuffer.png): the screenshot.
- [`tested-paragraph.md`](tested-paragraph.md): the summary of this run written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
