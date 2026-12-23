# Bug-Class Audit Checklist: Q44-G-0080

Target chunk: `Q44-G-0080` (`r44`, class `G`, 684 lines, 13 functions)
Files audited:
- `qubes-vmm-xen-stubdom-linux/helpers/add-fd.c:1-92`
- `qubes-vmm-xen-stubdom-linux/helpers/qusb.sh:1-9`
- `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:1-583`

## (a) C memory & integer safety
- **Checked:**
  - `add-fd.c:23,40`: `addr` uninitialized before `strncpy(addr.sun_path, argv[1], sizeof(addr.sun_path))` (no forced NUL if `strlen(argv[1]) >= 108`); non-issue under hardcoded `"/tmp/qemu.qmp"` from `rootfs/init:203`.
  - `add-fd.c:27,59-69`: `control[CMSG_SPACE(sizeof(int))]` uninitialized, but `msg.msg_controllen` is narrowed to `cmsg->cmsg_len = CMSG_LEN(sizeof(int))` after writing all header fields and `fd`.
  - `add-fd.c:71`: signed/unsigned comparison `sendmsg(...) != datalen` (`ssize_t` vs `size_t`); `-1` promotes to `SIZE_MAX != datalen`, exits via `err()`.
  - `add-fd.c:75-88`: `buf[4097]`, `read(..., sizeof(buf)-1)` returns `[-1, 4096]`, `buf[len] = 0` is strictly in bounds (`<= 4096`).
  - `vchan-socket-proxy.c:103-133` (`vchan_wr`, `socket_wr`): `insiz -= ret; memmove(inbuf, inbuf + ret, insiz)` and `outsiz -= ret; memmove(outbuf, outbuf + ret, outsiz)`. Safe while `0 <= insiz/outsiz <= BUFSIZE`, but `vchan_wr` checks `!insiz` rather than `insiz <= 0`, turning a negative `insiz` from `data_loop` into `(size_t)-1` in `libxenvchan_write()` and `~SIZE_MAX` in `memmove()`.
  - `vchan-socket-proxy.c:162-175, 198-211`: `strlen(path_or_fd) >= sizeof(addr.sun_path)` strictly bounds `strcpy(addr.sun_path, path_or_fd)`. (Cosmetic `%zd` vs `size_t` format specifier at lines `163, 199`.)
  - `vchan-socket-proxy.c:344-366` (`data_loop`): **DEFECT FOUND (`LEAD Q44-G-0080-01`)**. On `read()` returning `-1` with `errno == EAGAIN`, execution continues past line `346`: line `349` passes `-1` as `%.*s` precision (`--verbose` is enabled in `rootfs/init:212`), reading `inbuf + insiz` as an unbounded NUL-terminated string across `.bss`; line `364-365` (`if (ret) insiz += ret;`) decrements `insiz` to `-1`; line `366` calls `vchan_wr()` with `(size_t)-1` (crashing in `memmove()` if any byte writes, or leaving `insiz == -1` so the next `read()` targets `inbuf - 1` for `8193` bytes).
  - `vchan-socket-proxy.c:380-392`: `memrchr` reconnect-marker arithmetic verified in bounds: `reconnect_found != NULL` implies `ret >= 1` and `reconnect_found` lies within `[outbuf + outsiz, outbuf + outsiz + ret - 1]`, so `ret - 1 >= 0` and `0 <= newsiz < BUFSIZE`.
  - `vchan-socket-proxy.c:344, 368`: `FD_ISSET(state->input_fd, &rfds)` and `FD_ISSET(state->output_fd, &wfds)` omit `!= -1` guards (latent UB if either FD were `-1`; unreachable today because every `-1` assignment immediately breaks/returns).
  - `vchan-socket-proxy.c:458`: `strtol(optarg, NULL, 0)` narrowed to `int` before `[0, 255]` range check and lacks `endptr` validation (CLI-only, hardcoded `--reconnect-marker=1` in `rootfs/init:212`).

## (b) Shared memory & double-fetch
- **Checked:**
  - `vchan-socket-proxy.c:286-291` (`discard_buffers`) and `vchan-socket-proxy.c:370-404` (`data_loop`): both poll `libxenvchan_data_ready(ctrl)` (reads `prod - cons` in the shared `struct vchan_interface` page) and then call `libxenvchan_read(ctrl, ...)`.
  - **DEFECT FOUND (`LEAD Q44-G-0080-04`)**: In `discard_buffers()` (line `286`), `while (libxenvchan_data_ready(ctrl))` has no byte or iteration limit. Because `libxenvchan_read()` still drains when `srv_live == 0`, an untrusted vchan peer (compromised stubdomain against the identical upstream Xen dom0 client-mode copy) can set `srv_live = 0` and continuously advance `right.prod` in the shared page while keeping `prod - cons <= ring_size`, pinning `discard_buffers()` in a 100%-CPU infinite loop forever before `main():568` can call `libxenvchan_close()`.
  - `data_loop:370-403`: If a malicious vchan peer races `prod` backwards between `libxenvchan_data_ready()` and `libxenvchan_read()`, `libxenvchan_read()` returns `0` (when `ctrl->blocking == 0`), `memrchr(..., 0)` returns `NULL`, no OOB occurs, and only `just_connected` flips prematurely to `false`.
  - `main:478, 547`: `state.ctrl->blocking` is never explicitly set to `0`; relies on `libxenvchan` (which in upstream Xen 4.19 allocates `ctrl` with `malloc()`, leaving `blocking` uninitialized — known `ADV:31-MEDIUM` Bug 2 / `qubes-vmm-xen#224`).

## (c) Path, filename & filesystem safety
- **Checked:**
  - `add-fd.c:40, 45-47`: connects to `argv[1]` (`"/tmp/qemu.qmp"`) and parses `/dev/fd/%d` or `/proc/self/fd/%d` from `argv[2]` (`"/dev/fd/4"`), hardcoded in `rootfs/init:203`.
  - `qusb.sh:5, 7`: writes to `/tmp/qmp/qemu.in` FIFO created by PID 1 on a private `tmpfs` (`rootfs/init:8, 110, 121`). No untrusted non-root local users exist in the stubdom; QEMU runs seccomp-sandboxed and already owns the other end of `/tmp/qmp/qemu.in`.
  - `vchan-socket-proxy.c:162-181, 198-221`: `connect_socket()` connects to `/tmp/qemu.qmp` (hardcoded in `rootfs/init:212`); `listen_socket()` calls `bind()` without `unlink()` (fails safely with `EADDRINUSE` rather than following symlinks).
  - Result: clean for path/filesystem safety.

## (d) Protocol framing & escaping
- **Checked:**
  - `add-fd.c:86`: `strstr(buf, argv[4])` searches for `"42"` in QMP replies; a split across the 4096-byte boundary or `"42"` in QEMU's banner could mis-sync (functional fragility only; runs at boot before guest execution).
  - `qusb.sh:3-7`: builds JSON `device_add` / `device_del` using `BUSID="busid-$MAJOR-$MINOR"`. `MAJOR` and `MINOR` are kernel-formatted decimal integers (`%u`) from `dev_uevent()`, never USB descriptor strings; cannot inject JSON quotes or control characters.
  - `vchan-socket-proxy.c:377-399, 562-569`: **DEFECT FOUND (`LEAD Q44-G-0080-02`)**. `--reconnect-marker` (`0x01`) is scanned on incoming vchan data unconditionally (even in `--mode=client`, violating `usage():58-60`'s `send(client)/expect(server)` contract), `insiz` is not cleared when a reconnect marker resets `/tmp/qemu.qmp` (leaking stale QEMU `inbuf` bytes into the new dom0 QMP session), `insiz`/`outsiz` are not cleared between client-mode sessions in `main():568-569`, and in server mode when `just_connected && outsiz > 0`, a second reconnect marker at byte 0 matches `reconnect_found == outbuf + outsiz` (line `380`) and is silently stripped instead of triggering a reconnect, merging two QMP sessions.

## (e) Command & option injection (Shell/C/Python)
- **Checked:**
  - `qusb.sh:3-8`: `$ACTION` and `$BUSID` are double-quoted everywhere (`[ "$ACTION" == "bind" ]`, `'"$BUSID"'`). No `eval`, unquoted expansion, or globbing. `mdev.conf` (`rootfs/gen:92`) restricts execution to `bus/usb/00[1-9]/00[2-9]`.
  - `add-fd.c:10-15, 50`: fixed format strings (`%s`).
  - `vchan-socket-proxy.c:437`: missing `r:` in `getopt_long` short-option string (`"m:vs:"`), minor CLI bug (short `-r` fails; `rootfs/init:212` uses long `--reconnect-marker=1`).
  - Result: no command or option injection defects.

## (f) Policy, authorization & state machine
- **Checked:**
  - `add-fd.c`: executes once at stubdom boot (`rootfs/init:203`) before `vchan-socket-proxy` starts (`rootfs/init:212`) to hand `/dev/hvc1` (FD 4) to QEMU via `SCM_RIGHTS` for save/migration.
  - `qusb.sh`: only active in full stubdom (`xen-hvm-stubdom-linux-full`) when dom0 authorizes USB attachment via `qubes.USBAttach` -> `usb-import` -> `vhci-hcd`. (Omits `hostbus`/`hostaddr` in `device_add`, a functional multi-device quirk within the same HVM stubdom rather than a cross-boundary authorization bug.)
  - `vchan-socket-proxy.c:334-337, 394-397, 573-576`: double `close()` when `state->input_fd == state->output_fd` (always true for UNIX sockets at lines `523, 538`); single-threaded so returns `EBADF` rather than racing another thread's FD.
  - `vchan-socket-proxy.c:377-399`: reconnect-marker state-machine defects documented in `LEAD Q44-G-0080-02`.

## (g) Network & firewall
- **Checked:**
  - None of the three files in `Q44-G-0080` (`add-fd.c`, `qusb.sh`, `vchan-socket-proxy.c`) touch `nftables`/`iptables`, routing, `vif+` interfaces, DHCP, DNS, or IPv4/IPv6 packets. All I/O is local `AF_UNIX` sockets/FIFOs and Xen vchan/XenStore.
  - Result: not applicable / clean.

## (h) Error paths & resource exhaustion
- **Checked:**
  - `vchan-socket-proxy.c:126-128` (`socket_wr`), `332-333` & `353-356` (`data_loop`), `423-583` (`main`): **DEFECT FOUND (`LEAD Q44-G-0080-03`)**.
    1. `while (outsiz) socket_wr(state->output_fd);` (lines `332-333`) busy-spins at 100% CPU when `output_fd` is `O_NONBLOCK` and full (`EAGAIN`).
    2. `while (insiz) { vchan_wr(state->ctrl); libxenvchan_wait(state->ctrl); }` (lines `353-356`) unconditionally blocks in `libxenvchan_wait()` even after `vchan_wr()` drains `insiz` to `0`, allowing a silent vchan peer to permanently wedge the proxy on local socket EOF.
    3. No `SIGPIPE` ignore / `MSG_NOSIGNAL` anywhere in `vchan-socket-proxy.c`, and `socket_wr():127` calls `exit(1)` on `EPIPE`/`ECONNRESET`/`EINTR`. A peer closing the UNIX socket mid-write permanently kills `vchan-socket-proxy` (which has no respawn loop in `rootfs/init:212`).
    4. `discard_buffers():286-291` unbounded drain loop (`LEAD Q44-G-0080-04`).
    5. `main():556-560` exits `main()` (`ret = 0`) if the 1-byte reconnect marker write fails when the vchan write ring is full.
  - `vchan-socket-proxy.c:323-325`: `select()` exits on `EINTR` instead of retrying (minor reliability issue).
  - `add-fd.c`: exits on all error paths; short-lived boot helper.
  - `qusb.sh`: exits after a single `<PIPE_BUF` atomic write to `/tmp/qmp/qemu.in`.

## (i) Historical QSB & duplicate check
- **Checked:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `stubdom`, `vchan-socket-proxy`, `add-fd`, `qusb`, `mdev`, `usb-host`, `qmp`, and `vchan`.
  - Relevant prior entries:
    - `ADV:31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp` (`history.tsv:172`), Bug 2 (`libxenvchan` uninitialized `ctrl->blocking`, open PR `QubesOS/qubes-vmm-xen#224`) and Bug 3 (`vchan-socket-proxy` `EAGAIN` `insiz` underflow, client-mode reconnect-marker abuse, FD double-close; local patch `ref/tracker/patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch`, **not sent upstream** and **still unfixed** in both `r44` and `r43`).
    - `ref/tracker/audit/phase2/stubdom-virt.md` (F3: `EAGAIN` `insiz` underflow; F7: CLI `-r`/strtol/blocking issues).
  - **New gaps identified beyond prior records:**
    1. `LEAD Q44-G-0080-01`: prior review dismissed `EAGAIN` reachability by looking only at dom0 client mode (`libxl` -> proxy); in stubdom server mode (`rootfs/init:212`), `input_fd` connects to seccomp-sandboxed QEMU with `--verbose` enabled, and Linux `CONFIG_UNIX=y` (`CONFIG_AF_UNIX_OOB`) provides a potential peer-controlled `MSG_OOB` path to `select()`->`EAGAIN` (needs kernel 6.18.62 verification).
    2. `LEAD Q44-G-0080-02`: server-mode `just_connected && outsiz > 0` double-reconnect merge at `vchan-socket-proxy.c:380` was not covered in `m2-04`.
    3. `LEAD Q44-G-0080-03`: 100%-CPU disconnect busy-spin (`332-333`), unconditional `libxenvchan_wait()` hang after `insiz` drains on socket EOF (`353-356`), and fatal `SIGPIPE`/`EPIPE` handling (`126-128`) are all **new** (absent from `history.tsv`, `ADV:31-MEDIUM`, and `m2-04`).
    4. `LEAD Q44-G-0080-04`: unbounded `discard_buffers()` drain loop (`286-291`) allowing a compromised stubdom to spin the identical dom0 client-mode proxy at 100% CPU forever is **new** (absent from `history.tsv`, `ADV:31-MEDIUM`, and `m2-04`).
  - `r43` comparison: `diff -u` confirmed all three files in `Q44-G-0080` are byte-for-byte identical between `r43` and `r44`.
