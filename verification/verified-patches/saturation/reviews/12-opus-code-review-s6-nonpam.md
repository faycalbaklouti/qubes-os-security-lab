# Lane S6 code review: 14 repositories, 20 patch files

- **Date:** 2026-12-04
- **Reviewer:** `anthropic/claude-opus-5-5` (skeptical maintainer review and regression check). This is a single-model review. It does **not** replace the required `claude-fable-5-2` + direct `gemini-4-carbon` adversarial sign-off.
- **Patches reviewed:** `/srv/qubes-lab/runs/saturation-20261204/lane-s6/patches/`. All of them except `qubes-app-yubikey-main.patch` (S6-09, excluded as instructed).
- **Workspace:** `/srv/qubes-lab/runs/saturation-20261204/verify-opus-s6-code/`. Fresh GitHub clones are in `src/`, the base and patched worktrees are in `trees/`, test scripts are in `tests/`, and raw output is in `logs/`. Nothing in `/srv/qubes-lab/tracker/` or `/srv/qubes-lab/repos/` was modified.
- **Upstream freshness:** `git ls-remote` against GitHub today shows the same `main` and `release4.3` heads that the lane recorded for all 14 repositories (`logs/upstream-refs-ls-remote.txt`).
- **Live Qubes lab:** not used. No dom0 contact, no live reproduction claimed, and live package freshness was not checked. Every result below comes from source review, real builds, upstream test suites, or container end-to-end runs of the real binaries and scripts. Each section states which.

---

## 1. Bottom line (most important first)

| # | Patch | Verdict | Plain-English reason |
|---|---|---|---|
| 1 | `qubes-core-agent-linux-main.patch` (S6-01 part) | **Do not merge: functional regression** | After the first file copy into a qube, `~/QubesIncoming/<qube>` stays bind-mounted. The user then cannot delete or rename that folder ("Device or resource busy") until the next copy happens. On both branches, file copies also fail completely if `~/QubesIncoming` is a symlink, which worked before. When I rebuilt the lane's own unit test against the published patch, its Test 6 fails. |
| 2 | `qubes-core-agent-linux-r43.patch` (S6-01 part) | **Needs a decision before merge** | No leftover-mount bug on this branch. Copies into a symlinked `~/QubesIncoming` now fail, though, and the lane's own Test 6 fails here too. |
| 3 | `qubes-core-qrexec-{main,r43}.patch` | **Needs work: breaks the upstream test suite** | `qrexec/tests/socket/daemon.py::TestDaemon::test_new_style_request` passes before the patch and fails after it, on both branches. Upstream CI would reject the patch as it stands. On top of that, the "QSB candidate" label is overstated and two claims are false (orphaned DispVMs; the `KeyError: 'guivm'` crash). |
| 4 | `qubes-app-linux-usb-proxy-main`, `qubes-app-linux-split-gpg2-main`, `qubes-app-linux-split-gpg-main` | **Do not stack on `verified/`** | These three do not apply on upstream plus `tracker/patches/verified/`, not even with `git am -3`. They depend on second-pass top-level tracker patches that are not in `verified/`. |
| 5 | Lane findings text | **Correct before publishing** | Wrong or overstated claims in S6-07a (dom0 parser), S6-07b, S6-11, S6-13, S6-16, S6-05, S6-03, S6-04, S6-02 and S6-15. Details are in section 3 and section 4. |
| 6 | The other 13 patch files, plus the firewall half of `qubes-core-agent-linux` | **Code OK, no regression found** | They build, upstream tests give the same results before and after, and the end-to-end checks pass. Small behavior changes and nits are noted per patch. |

**QSB check:** none of the findings in these 14 repositories meets the project's strict QSB bar. Four items that the lane put in Part I should move to `advisories/02-outside-threat-model-worth-fixing/`: S6-03, S6-02, S6-07a and S6-15. Nothing here justifies contacting the Qubes security team.

---

## 2. Does it stack cleanly? (`git am --whitespace=error`)

Script: `stack.sh`. Logs: `logs/stack.log` and `logs/stack-3way-verified-only.log`. Tree SHAs: `logs/tree-shas.txt`.

- **A (what the task asked for):** fresh upstream `origin/<branch>`, then every relevant patch from `tracker/patches/verified/`, then the lane patch.
- **B (what the lane actually used):** the same as A, plus the second-pass top-level tracker patches (`tracker/patches/qubes-core-agent-linux.patch`, `qubes-linux-utils.patch`, `qubes-app-linux-usb-proxy.patch`, `qubes-app-linux-split-gpg.patch`, `qubes-app-linux-split-gpg2.patch`).

| Patch | A: on `verified/` only | B: on lane baseline | Notes |
|---|---|---|---|
| core-agent-linux main | OK | OK (tree = lane branch) | Applies either way. |
| core-agent-linux r43 | OK | OK | |
| core-qrexec main / r43 | OK / OK | OK / OK | Baseline: 11331a + h02. |
| core-qubesdb main / r43 | OK / OK | OK / OK | Baseline: 11322-01 + 11322-02. |
| core-vchan-xen main / r43 | OK / OK | OK / OK | Baseline: 11327b. |
| linux-utils main | OK | OK | Applies either way. |
| linux-utils r43 | OK | OK | Baseline: imgconverter frontier. |
| **usb-proxy main** | **FAIL** (`qubes.USBDetach:58`, `src/usb-import:84`), also fails with `-3` | OK | Needs second-pass `qubes-app-linux-usb-proxy.patch`. |
| usb-proxy r43 | OK | OK | |
| u2f main | OK | OK | Baseline: h07. |
| **split-gpg2 main** | **FAIL** (`splitgpg2/__init__.py:258`), also fails with `-3` | OK | Needs second-pass `qubes-app-linux-split-gpg2.patch`. |
| **split-gpg main** | **FAIL** (`gpg-client-wrapper:235`), also fails with `-3` | OK | Needs second-pass `qubes-app-linux-split-gpg.patch`. |
| split-ssh, pdf-converter | OK | OK | Baseline: frontier patches. |
| img-converter, snapd-helper, shutdown-idle | OK | OK | No baseline patches. |

Totals: **A = 17 of 20 apply cleanly, B = 20 of 20.** In B, `git diff --check` is clean and every patched tree is byte-identical to the lane's `fix/lane-s6-*` branch.

To fix the three failures, either verify the three second-pass patches and promote them into `verified/`, or rebase the three lane patches so they apply on `verified/` alone.

---

## 3. Threat-model placement

| Finding | Lane placement | Recommended | Why |
|---|---|---|---|
| S6-03 qrexec policy-socket fallback | QSB candidate | **02, non-QSB** | It only matters for Qubes Air `RemoteVM` relays, which are experimental and not in default installs. It also needs dom0's own policy daemon to be unreachable or to return a malformed reply. A qube cannot cause either. It has not been demonstrated. |
| S6-02 firewall with scoped IPv6 DNS | QSB-adjacent | **02, non-QSB** | All of these must hold at once: IPv6 is enabled for the client qube (the `ipv6` feature is off by default), that qube's netvm is the one running NetworkManager (usually only `sys-firewall` or qubes attached directly to `sys-net`), the upstream network advertises a link-local DNS server, and the user changes the firewall while that entry exists. IPv4 rules are not affected. Evidence is a container network-namespace model, not a live Qubes run. |
| S6-07a gptfixer | QSB-adjacent ("dom0/storage VM parser") | **02 robustness fix, no security impact** | The claim is false. `gptfix` ships in `qubes-kernel-vm-support` and runs inside the qube's own initramfs, on that qube's own disk (`dracut/simple/init.sh:32`, `dracut/full-dmroot/qubes_cow_setup.sh:59`, `initramfs-tools/qubes_vm:20`). No trust boundary is crossed. |
| S6-15 u2f/CTAP | QSB-adjacent | **02, functional bug, no security impact demonstrated** | The main problem is broken FIDO2 framing. A crash caused by an oversized reply from `sys-usb` is denial of service only, and `sys-usb` can always deny service anyway. |
| S6-01, S6-04 to S6-14, S6-16, S6-17 | Non-QSB | Non-QSB (agree) | S6-01 is related to the historic upstream issue QubesOS/qubes-issues#8633 (setuid `qfile-unpacker`). The lane should cite it. |

---

## 4. Per-patch review

### 4.1 `qubes-core-agent-linux` (S6-01 `qfile-unpacker`, S6-02 firewall)

**S6-02 firewall (both branches): code OK.**
- Upstream `qubesagent/test_firewall.py` (+ `test_firewall_leaks.py` on main) passes before and after: 29/29 on main, 25/25 on r43 (`logs/t02-firewall-dns.log`).
- The rules generated from these `/etc/resolv.conf` contents now pass a real `nft -c`: `nameserver fe80::1%wls6`, tab-separated lines, and inline comments. Before the patch they failed with syntax errors or crashed with `IndexError`. A missing `resolv.conf` no longer crashes either.
- NetworkManager really does write `%<ifname>` after link-local IPv6 DNS servers. See `verify-opus-s6/ext/nm-dns-manager.c`, `merge_one_l3cd()`, lines 618–625. Qubes sets NetworkManager to `rc-manager=file` (`network/nm-30-qubes.conf`), so that line ends up in `/etc/resolv.conf`.
- The other verifier's network-namespace run (`verify-opus-s6/logs/s6-02-netns-packet-test.log`, Fedora 41 container, real `nft` and kernel) shows the effect:
  - Before the fix, tightening an IPv6 qube from accept to drop leaves the old `accept` chain in the kernel (3/3 pings still leave).
  - After the fix, 0/3 leave.
  - Before the fix, a qube that reconnects while the scoped entry is present gets no IPv6 at all. The fix repairs that too.
  - Its Fedora 44 runs never started (`exit=125`), so that evidence is Fedora 41 only.

**S6-01 `qfile-unpacker`: regressions.** Evidence: real setuid binary and real `qfile-agent`, built with `-Wall -Wextra -Werror`, run as uid 1000 in a privileged Fedora 41 container on a real kernel (`tests/t01-qfile-unpacker-e2e.sh`, `logs/t01-qfile-unpacker-e2e.log`, `logs/t01b-leftover-mount-effect.log`).

| Test | main before | main after | r43 before | r43 after |
|---|---|---|---|---|
| 4 normal copies: mounts left on `~/QubesIncoming/work` | 0,0,0,0 | **1,0,1,0** | 0,0,0,0 | 0,0,0,0 |
| After one copy, user runs `rm -rf` or `mv` on the folder | works | **"Device or resource busy"** | works | works |
| `~/QubesIncoming` is a user-owned symlink | copy works | **copy fails** ("Not a directory") | copy works | **copy fails** |
| uid 1000 runs `qfile-unpacker 1000 /mnt/victim` (root tmpfs) | **tmpfs unmounted** (pre-fix bug confirmed) | refused | not unmounted | refused |
| Two copies at the same time | 0 mounts left | **1 mount left** | 0 | 0 |
| Explicit-directory mode (as used by `qvm-backup-restore`) | 0 mounts left | **1 mount left** | 0 | 0 |

- **Cause of the main-branch leak:** `is_mounted_same_dev()` stats `"."`. The process's working directory is the folder *underneath* the bind mount it just created, so the function never sees that mount and never unmounts it. On the next copy, `openat()` crosses into the leftover mount, which is why that copy finds it and unmounts it. That gives the alternating 1,0,1,0 pattern. The r43 code still calls `umount2(".")` unconditionally, and that call follows mounts on the last path component, so r43 does not leak.
- **The lane's evidence does not hold up:** `tests/test_s6_01_qfile_unpacker.c` replaces `mount`, `umount2`, `statx`, `fstat` and `chroot` with stubs, so it cannot see real mount behavior. I rebuilt it against the published patch (`logs/t01c-lane-unit-test-rerun.log`) and it **fails Test 6** ("user-owned ~/QubesIncoming symlink failed") on both branches. The lane's archived log, which shows all 7 tests passing, cannot be reproduced from the published patch.
- Smaller points:
  - The new error messages print an unrelated errno ("error type: No such process").
  - A pre-fix issue the other verifier observed: an unprivileged user can make the binary bind-mount a root-owned directory onto itself while it runs. This has negligible impact.
- **Recommendation:**
  - Look the directory up by name from its parent, for example `statx(parent_fd, name, AT_SYMLINK_NOFOLLOW, …)`, or re-open it after mounting.
  - Decide explicitly whether a symlinked `~/QubesIncoming` stays supported. Upstream's `realpath()` made it work.
  - Add a real-mount end-to-end test.
  - Another verifier has a candidate fix in `verify-opus-s6/s6-01/fix-main-on-top-of-lane.diff`. I did not evaluate it.

### 4.2 `qubes-core-qrexec` (S6-03 daemon, S6-04 policy CLI): identical code on main and r43

Upstream suite results: real `libqrexec`, agent and daemon built with clang, upstream `-Werror`, ASan + UBSan, `BACKEND_VMM=socket` (`logs/t03-*`, per-file output in `logs/t03/`).

| Test file | main before → after | r43 before → after |
|---|---|---|
| `socket/daemon.py` | 47/47 → **46/47** | 47/47 → **46/47** |
| policy parser / `policy_exec` / `policy_daemon` / admin / utils / `legacy_convert` / graph | identical (107/35/39/10/7/10/8) | identical (r43 layout: 107/39/9/7/8/10 + cli 35) |
| `admin_client`, `qubes_policy`, `qubes_policy_admin`, `socket/agent.py` (hangs) | fail the same way before and after (environment problem) | `socket/agent.py` hangs before and after |

- **Regression:** the failing test, `test_new_style_request`, sends `MSG_TRIGGER_SERVICE4` with a non-empty source qube and relies on the fallback to `qrexec-policy-exec`, because the test has no `policy.sock`. The patched daemon logs `Refusing fallback to qrexec-policy-exec when requested_source 'domain_name' is set` and refuses the call: message type 515 instead of the expected 512.
  - Normal calls are not affected, because `qrexec-client-vm` sends an empty source unless `--source-qube` is given (`agent/qrexec-client-vm.c:263-267`).
  - Failing closed is a reasonable direction, but the patch must update this test. Keep a fallback test with an empty source, and add a test that checks refusal when a source is set.
  - The lane's evidence ran only the policy tests ("142/142"), not the socket daemon tests.
- **Freeing `result` right after parsing is safe.** `parse_policy_response()` copies every field with `strdup()`. The deleted comment that said otherwise was out of date.
- **Claim corrections:**
  - **"Orphaned DispVM when `admin.vm.Start` fails": false.** qubesd's `DispVM.start()` already kills or deletes a disposable whose start fails: core-admin `main`, `qubes/vm/dispvm.py` lines 1161–1193; `release4.3`, lines 985–1000 (`await self.cleanup()`). The patch's extra `admin.vm.Kill` is redundant. When the target is a qube *name* rather than a UUID, it could in theory kill a new disposable that reused the name. That is low risk, but consider dropping the call or limiting it to UUID targets.
  - **"Leaks `buf` on every DispVM call":** true, but the leak happens in a short-lived per-request process, so it has no practical impact.
  - **S6-04 `KeyError: 'guivm'`: not reproducible with real data.** core-admin's `internal.GetSystemInfo` always includes a `guivm` key; for a `RemoteVM` its value is `None` (`qubes/api/internal.py`, around line 150). What really happens before the patch is that `ask` rules for a relayed `RemoteVM` source are always denied without a prompt (also seen in `verify-opus-s6/logs/s6-04-realshape.log`, case A). The patch makes those rules prompt in the relay qube's GuiVM. That is a design change maintainers must agree to, not a crash fix.
  - **"`uuid:` relayvm references fail the comparison": unreachable.** `GetSystemInfo` always reports `relayvm` as a name.
  - **`qrexec-policy-exec --path` crashing with `AttributeError`:** real (the bug dates from 2018). It is a trivial CLI bug, and the fix is correct.
- `verify-opus-s6/logs/s6-03-04-qrexec-suite-*.log` contains only "BUILD OK" lines and no test results, so that run was incomplete. The run above completes it.

### 4.3 `qubes-core-qubesdb` (S6-05): code OK, one intended behavior change

Logs: `logs/t05-qubesdb.log`, test `tests/t05-qubesdb.sh` with `tests/fakeqdb.py`.
- **Builds:** client and Python binding build with `-Wall -Wextra -Werror`. The daemon builds with gcc, `-Werror` and ASan/UBSan. clang fails on the upstream Makefile's `-pie` flag both before and after the patch.
- **Functional check:** the real `libqubesdb`, the Python binding and the `qubesdb-*` tools were run against a fake daemon that speaks the real wire protocol. Read, missing key, `-e` default, raw mode, list, multiread, write, rm and `-w` watch all behave the same before and after, on both branches.
- **Intended change:** Python `read()` with an invalid path (no leading `/`, or 64 characters or more) now always raises `qubesdb.Error(EINVAL)`. Before, it usually returned `None` because of a stale `errno`. Low risk, but callers will see the difference.
- **Nits:**
  - `qdb_open()` overwrites `ENOMEM` with `EINVAL` when `malloc` fails.
  - `buffer_append()` silently drops data instead of disconnecting the client at the (practically unreachable) 2 GiB limit.
  - Some r43 multiread error paths still leak.
- **Claim correction:** the findings headline "heap buffer overflow" requires a malicious local `qubesdb-daemon`, and that daemon already limits data to 3072 bytes for anything coming from a VM. The patch's own commit message correctly says "no security impact". Non-QSB is correct.

### 4.4 `qubes-core-vchan-xen` (S6-06): code OK

- Builds with gcc and clang under the Makefile's `-Wall -Wextra -Werror` on both branches (`logs/t06-vchan-build.log`).
- Every in-tree caller I found (qrexec agent and client, qubesdb, gui-agent, pulse/pipewire, stubdom, Windows tools) passes valid domain IDs and non-negative ports, so the new checks break nothing.
- Non-QSB is correct.

### 4.5 `qubes-linux-utils` (S6-07a gptfixer, S6-07b meminfo-writer): code OK, claims need fixing

- **gptfixer:** the upstream `gptfixer/test.sh` uses real loop devices, 4096- and 512-byte sectors, and compares exact output. It passes before and after on main (both baselines) and on release4.3 (`logs/t07b-gptfixer-upstream-test.log`). One run on baseline B failed only because bash printed two pipeline traces in a different order; three reruns pass for both base and patched.
- **S6-07a claim is false:** `gptfix` runs inside the qube's own initramfs (see section 3), and the boot scripts treat a failure as non-fatal. The patch's commit message ("guest initramfs gptfix") is accurate; `findings.md` is not.
- **meminfo-writer:** `parse()` gives identical results before and after on the host's real `/proc/meminfo` and on a Qubes-shaped sample (same `used_mem` and `used_swap`). The patch removes a misaligned-load bug that UBSan reports, and fixes an out-of-bounds read and a hang that happen only on synthetic input without swap lines (`logs/t07-linux-utils.log`).
- **S6-07b claim correction:** `findings.md` says the program segfaults "whenever `/proc/meminfo` lacks swap lines (e.g. swap disabled)". Linux always prints `SwapTotal:` and `SwapFree:`, as `0 kB` when there is no swap, so a real system never hits this. The patch's own commit message says so correctly.

### 4.6 `qubes-app-linux-usb-proxy` (S6-08): code OK, stacking issue on main

- Upstream unit tests (TC_30 dom0 extension and TC_40 scripts, run with upstream core-admin and qrexec): 18/18 on main and 11/11 on r43, before and after (`logs/t08-usb-proxy-upstream-tests.log`). TC_00 and TC_20 need a live Qubes system.
- The new validation matches what the kernel and dom0 actually use:
  - The kernel prints vhci ports as `%04u`, so the trailing-space `grep` change does nothing in practice, but it is harmless.
  - `usb_device_re` uses the `_` form, so devices behind hubs (`1-1.2`) still work.
  - The cache rollback is correct.
- The typo in `usb-export cleanup()` is real, but its effect is small. `qubesdb-rm` still removes `connected-to` and `x-pid`, and removing `/qubes-usb-devices` still fires the dom0 watch. The only visible effect was a non-zero exit code.

### 4.7 `qubes-app-u2f` (S6-15): code OK, main claims confirmed

- Upstream `qubesctap/tests`: 73/73 before and after with `python3-fido2` 1.1.2 (`logs/t15-u2f-upstream-tests.log`).
- **Protocol-level end-to-end check** (`tests/t15-u2f-fido2-client-e2e.py`, `logs/t15-u2f-fido2-client-e2e.log`): the real `python-fido2` `CtapHidDevice` client talks to the real `qubesctap` HID emulator through an in-memory pipe of 64-byte HID reports, with canned replies standing in for `sys-usb`.
  - **Before:** CTAP2 `authenticatorGetInfo` over `CTAPHID_CBOR` is rejected by the client (`INVALID_COMMAND`), because the reply is framed as `CTAPHID_MSG`. A refused CTAP2 command gets no reply at all, so the client times out.
  - **After:** `GetInfo` succeeds, and a refused command gets an immediate CTAP error.
- The multi-credential change is a real functional fix. Since upstream commit `0df9e9b` (September 2026), `sys-usb` trims the allow list to one credential per call. Stopping at the first `NO_CREDENTIALS` therefore breaks sign-in for accounts that have several registered keys.

### 4.8 `qubes-app-linux-split-gpg2` (S6-13): code OK, premise of the headline is false

- Upstream tests: 33 passed, 1 skipped, before and after, with GnuPG 2.4.5 (`logs/t13-split-gpg2-upstream-tests.log`).
- **The premise is false** (`logs/t13-split-gpg2-agent-and-sexpr.log`). A real `gpg-agent` 2.4.5 on the restricted socket answers `OK` to `SIGKEY`/`SETKEY` for *any* well-formed keygrip, including one it does not hold. It only answers `ERR` for malformed hex, and split-gpg2 rejects that before forwarding. So "gpg-agent returns ERR on SETKEY/SIGKEY (normal multi-key probing)" does not happen; the change is defensive only.
- **`_parse_sexpr` rewrite:** on 8,004 generated and mutated inputs, results are identical for 7,837. The other 167 are malformed inputs that now raise `ValueError` instead of `Filtered`; both end the connection.
- Splitting long `D` lines is valid Assuan. The subkey pipe fix is fine, and dotted VM names are fine.

### 4.9 `qubes-app-linux-split-gpg` (S6-12): code OK

- Builds with gcc and clang under the Makefile's `-Werror`. `test_trust_options.py` passes 14/14 before and after (`logs/t12-split-gpg.log`).
- **End-to-end:** the real client and real server talk through a fake qrexec transport (direct exec), with real GnuPG.
  - Exit codes are passed through identically before and after (0, 2 and 0).
  - An argument containing U+10FFFD is rejected before the patch ("must be printable UTF-8") and accepted after.
- The new multiplexer check matches what the server actually sends: the exit status always comes with length 0 and `fd_num` between −256 and −1.

### 4.10 `qubes-app-linux-split-ssh` (S6-14): code OK, small behavior change

Evidence: the real `start-forwarder`, run as root with stub tools (`tests/t14-split-ssh-forwarder-e2e.sh`, `logs/t14-split-ssh-forwarder-e2e.log`).
- Normal setup works before and after. The socket is user-owned `0600` inside a user-owned `0700` directory, and `qrexec-client-vm` now receives `-- <vault> qubes.SshAgent+<agent>`.
- **Pre-fix bug confirmed:** if the user replaces `~/.split-ssh` with a symlink to a root-owned directory, the root service changes that directory's owner to the user (`/srv/rootonly` became user-owned `700`). After the fix nothing is chowned, and the forwarder fails closed because socat cannot bind.
- **Behavior change to document:** the vault target must now be a plain qube name or `@default`. Targets such as `@dispvm:…` are refused.
- Putting shell metacharacters in `/rw/config/split-ssh-vault` did not inject commands even before the fix: the value sits inside single quotes, and socat's `EXEC` does not use a shell. The file is writable only by root anyway.

### 4.11 `qubes-app-linux-pdf-converter` (S6-16): code OK, one claim is a no-op

- Upstream unit tests: 110 passed and 1 failed, both before and after (`logs/t16-pdf-upstream-tests.log`). The failure is `test_005_unreadable_directory_raises_badpath`, which cannot pass when the tests run as root in a container.
- **Undocumented fix:** I ran the GNOME wrapper under `dash` with stub tools. Upstream **drops the OCR language completely**: the background job's `$(cat "$ocr_args_file")` races with the `rm -f` that runs immediately after, and loses every time ("cat: No such file"). The patched wrapper passes `--ocr-lang <lang> -- <file>`. `findings.md` should mention this.
- **Claim correction (no-op hunk):** asyncio's `StreamReader.readline()` already turns `LimitOverrunError` into `ValueError`, and both callers of `recvline()` already catch `ValueError`. The "DispVM leak on lines over 64 KiB" claim is not supported. The lane's test mocks `readline()` to raise `LimitOverrunError`, which the real `readline()` never does.
- The fix for archiving across filesystems (`shutil.move`, for files in `/tmp`) is real. The new check against NUL bytes in passwords is harmless.

### 4.12 `qubes-app-linux-img-converter` (S6-17): code OK

Evidence: the wrappers run under `dash` with stub tools (`logs/t17-img-converter.log`).
- **Before:** a relative filename starting with `-` fails at `mv` ("invalid option"), and a failed DispVM conversion still returns exit code 0.
- **After:** both are fixed. The normal path is unchanged, and the temporary directory is removed.
- `qvm-convert-img-gnome` (the hyphen-named script) is **not installed** by the Makefile or the spec, and it points to a `/usr/libexec` path that does not exist. Its `[[` fix therefore has no user impact; consider deleting the file instead.
- Nautilus passes absolute paths, so the leading-dash case only affects command-line use. "Option injection" overstates it; it is a usability bug.

### 4.13 `qubes-app-linux-snapd-helper` (S6-11): code OK, injection claim is false

Logs: `logs/t11-snapd-mount.log`. Generated units were compared before and after, using the real `systemd-escape`.
- **Parallel-instance snaps:** `firefox_work_4800.snap` was mounted at `/snap/firefox/work_4800` before (wrong) and at `/snap/firefox_work/4800` after (correct). Symlinked `.snap` files are now skipped, and an empty directory no longer prints an error.
- **Claim correction:** filenames containing newlines **cannot** inject directives into the unit files. `read` splits the input at newlines, so each piece lands in the middle of a `Description=`, `What=` or `Where=` value. A test file named `x_1\nOptions=rw,suid.snap` produced a bogus unit with zero injected directive lines. The directory is writable only by root anyway. This is a functional fix only.

### 4.14 `qubes-app-shutdown-idle` (S6-10): code OK

- Upstream tests: 6/6 before and after (`logs/t10-shutdown-idle.log`).
- With a mocked `pyudev` network qube that already has `lo` and `eth0`:
  - **Before:** the first `vif` being added and the last `vif` being removed never wake the monitor. A duplicate remove raises `KeyError`, and `poll()` returning `None` raises `AttributeError`.
  - **After:** both events wake the monitor and nothing raises.
- **Impact is only a slower wake-up.** The monitor re-checks `is_idle()`, which looks at the real `vif` devices, at least every 15 minutes, so a network qube in use is not shut down.

---

## 5. Process notes

- All 20 patch files carry the `Co-authored-by: sisyphus-dev-ai` trailer. A secret scan of the 20 files (private keys, AWS keys, GitHub tokens) found nothing.
- The commits are on `fix/lane-s6-*` branches, not `fix/security-hardening`, and the patches are not yet exported to `/srv/qubes-lab/patches/<repo>.patch` as the workspace rules require for final delivery.
- `findings.md` says it ran "full upstream test suite regression runs". For qrexec it did not: the socket daemon tests were not run, and they are the ones that catch the regression.

## 6. Limits of this review

- No live Qubes OS 4.3.2 run. Everything is source review, real builds, upstream tests, or container end-to-end tests of the real binaries and scripts.
- In this container, qrexec's `socket/agent.py` hangs both before and after the patch, so it gave no signal. The `admin_client`, `qubes_policy` and `qubes_policy_admin` failures are the same before and after (environment problem).
- The usb-proxy TC_00/TC_20 tests and the pdf-converter `integ.py` tests need a live Qubes system and were not run.

## 7. How to reproduce

```sh
cd /srv/qubes-lab/runs/saturation-20261204/verify-opus-s6-code
bash stack.sh                                  # stacking A/B -> logs/stack.log
for b in main release4.3; do for s in base s6; do
  podman run --rm --privileged --security-opt label=disable -v $PWD:/w:ro localhost/verify-opus-s6-code-fc41 \
    bash /w/tests/t01-qfile-unpacker-e2e.sh ag-$b-$s /w/trees/ag-$b-$s /w/trees/lu-$b
done; done                                     # S6-01 leftover mount / symlink regression
podman run --rm -v $PWD:/w:ro -v $PWD/logs/t03:/logs localhost/verify-opus-s6-code-fc41-py \
  bash /w/tests/t03-qrexec-suite.sh qx-main-s6   # see logs/t03/t03-qx-main-s6/qrexec_tests_socket_daemon.py.log
podman run --rm -v $PWD:/w:ro localhost/verify-opus-s6-code-fc41-py3 bash -c \
  'cd /w/trees/u2f-main-base && PYTHONPATH=$PWD python3 -B /w/tests/t15-u2f-fido2-client-e2e.py'
```

The container images are tagged `localhost/verify-opus-s6-code-fc41{,-py,-py2…-py7}` on the AWS host. They are Fedora 41 with gcc 14.3.1, clang 19.1.7, Python 3.13.9, GnuPG 2.4.5, nftables 1.0.9 and python3-fido2 1.1.2. The `Containerfile`s are in `img/`.
