# Hostile review of lane-s8 (12 findings / 13 IDs, 7 patches)

- **Reviewer:** `anthropic/claude-opus-5-5` (opposite-family check of lane-s8). **This is not** the `claude-fable-5-2` + `gemini-4-carbon` adversarial review that AGENTS.md requires before publication. That review is still outstanding.
- **Date:** 2026-12-04. **Host:** `ssh aws` = `<aws-ec2-id>` (m8i.4xlarge, us-west-2, 61 GiB). This is *not* the instance named in AGENTS.md (`<aws-ec2-id>`), and it is *not* the forbidden `<aws-ec2-id>`.
- **Writes:** only under `verify-opus-s8/`. Nothing in `lane-s8/`, `tracker/`, `repos/`, or dom0 was modified. The systemd tests used transient units, which were stopped (0 left).
- **Evidence tiers used below:**
  - **LIVE-KERNEL** = a real kernel boot (QEMU/KVM) or real kernel netns packets.
  - **LIVE-SYSTEMD** = real PID 1 behaviour.
  - **REAL-CODE** = the shipped script or library run in a harness.
  - **SOURCE** = reading code only.
  - **TRUTH-TABLE** = preprocessor evaluation.
  - **INSTRUMENTED** = a race window widened on purpose.

## Bottom line (plain English)

1. **The only HIGH finding (S8-TIR-01, "kernel panic on first TCP connection under kCFI") is false.** I built a real Clang kCFI kernel and loaded the *unpatched* tirdad on it with `cfi=kcfi oops=panic`. The hook was provably active and handled 124 TCP connections without a panic (40 plain, 4 reused-tuple probes, 80 forced-syncookie). A positive control (LKDTM) on the same kernel does panic, so kCFI enforcement was really on.
2. **Two patches break things and must not ship as they are:**
   - **`qubes-core-admin-addon-kicksecure.patch`:** under real qubesd event dispatch, every change to the `kicksecure` feature raises `TypeError`. That includes a new Kicksecure template's own `qubes.FeaturesRequest`, which then aborts before core applies `qrexec`/`gui`/`vmexec`.
   - **`sdwdate-gui.patch`:**
     - `DirectoryMode=0700` locks the normal workstation client out of its own socket (`PermissionError`).
     - The new name checks reject valid Qubes VM names that contain a dot.
     - The patch no longer applies to current upstream (`3b694602`).
3. **Two patches need a small fix first:**
   - **`tirdad.patch`:** it fails to build on Linux 6.19.0–6.19.6.
   - **`tor-ctrl.patch`:** its new symlink check can still be raced, so a shared save directory still gets a victim file overwritten with key material.
4. **Confirmed with live before/after evidence:**
   - TIR-02: SYN-cookie connections stall (19 of 40 per family before the fix, 0 after).
   - WF-01: IPv6 UDP and ICMPv6 egress from the workstation.
   - WF-02: real, but narrower than claimed.
   - QW-01.
   - AG-02: the X25519 key can be read during a race window (3 of 3 tries before the fix, 0 of 3 after).
   - TC-01: the key file is created `0644`.
   - KS-01: all four sub-claims reproduce against upstream.
5. **No finding meets the QSB bar.** After recalibration, nothing is above LOW–MEDIUM.

## Verdict table (most important first)

| ID | Lane claim | Verdict | Evidence (tier) | Required action |
|---|---|---|---|---|
| S8-KS-01 | dom0 tag desync (4 sub-claims) | **Claims PASS · patch REGRESSION** | Real qubes-core-admin dispatch (REAL-CODE) | Apply `fixes/kicksecure-handler-signature-fix.diff`. The lane test must use real `fire_event`. |
| S8-SG-02 | socket `0666` / root `qrexec-client-vm` | **REFUTE (no exposure) · fix REGRESSION** | systemd 255 transient units (LIVE-SYSTEMD) | Drop `DirectoryMode=0700` (`fixes/sdwdate-gui-fix-on-top-of-lane.diff`) |
| S8-TIR-01 | HIGH kCFI panic | **REFUTE** | Clang kCFI 6.18.65 boot + LKDTM control (LIVE-KERNEL) | Withdraw. Keep the union return type as hygiene only. |
| S8-SG-01 | `user` redirects a root qrexec `connect()` | **PARTIAL: premise true, no impact shown** | qrexec C source (SOURCE) + relay run (REAL-CODE) | Re-label as hardening. Rebase onto `3b694602`. Fix the name regexes. |
| S8-TIR-03 | backport detection / prototype / errno | **PARTIAL PASS + build regression** | Real Kbuild + TRUTH-TABLE | Apply `fixes/tirdad-api-selection-fix.diff` |
| S8-TC-01 | `0644` key, `onion.tmp` symlink, prefix bypass | **PARTIAL** (key mode PASS; prefix claim not shown; residual race) | REAL-CODE + INSTRUMENTED race | Apply `fixes/tor-ctrl-fix-on-top-of-lane.diff`. Narrow the wording. |
| S8-TIR-02 | random `ts_off` breaks SYN cookies / PAWS | **PASS (now LIVE)** | Same kCFI kernel, forced syncookies (LIVE-KERNEL) | Fix the "CVE-2026-23247 netns isolation" wording (that CVE is about port leakage) |
| S8-WF-01 | IPv6 non-TCP bypasses workstation output filter | **PASS** | Two-netns packets, pre/post (LIVE-KERNEL) | None (severity LOW–MEDIUM, defense in depth) |
| S8-AG-02 | X25519 key exposed during `tee` | **PASS** | Exact upstream command sequence vs a second uid (REAL-CODE race) | None. Validation part is hardening only (admin-supplied input). |
| S8-QW-01 | `replace-ips` follows symlinks / FIFO hang | **PASS** | Real `replace_ip()` as root, 6 hostile home layouts (REAL-CODE) | Optional one-liner `fixes/qubes-whonix-privdrop-ordering.diff` |
| S8-WF-02 | external-only ports open on internal iface | **PASS (narrower)** | Three-netns packets (LIVE-KERNEL) | Wording: UDP/non-TCP only, opt-in settings only → LOW |
| S8-SG-03 | postinst uses "nonexistent" `sdwdate.conf` | **PASS (description wrong)** | SOURCE | `sdwdate.conf` exists (from `sdwdate`); the fix is still right. No security impact. |
| S8-AG-01 | `anon-verify` missing `has.bsh` | **PASS (cosmetic)** | Lane test re-run pre/post (REAL-CODE) | LOW. The "nounset crash" is unreachable as shipped. |

## Patch disposition

| Patch | Ship as-is? | What must change |
|---|---|---|
| `qubes-core-admin-addon-kicksecure.patch` | **NO** | Handler parameters must be named `feature`/`value` (`fixes/kicksecure-handler-signature-fix.diff`) |
| `sdwdate-gui.patch` | **NO** | Rebase on upstream `3b694602`; remove `DirectoryMode=0700`; use the Qubes name rule `^[A-Za-z][A-Za-z0-9_.-]{0,30}$` (`fixes/sdwdate-gui-fix-on-top-of-lane.diff`) |
| `tirdad.patch` | **NO** (small fix) | Make header detection authoritative and exclude 6.19.0–6.19.6 (`fixes/tirdad-api-selection-fix.diff`) |
| `tor-ctrl.patch` | **NO** (small fix) | Reject group/world-writable save dirs; exclusive `noclobber` create (`fixes/tor-ctrl-fix-on-top-of-lane.diff`) |
| `whonix-firewall.patch` | yes | none |
| `anon-gw-anonymizer-config.patch` | yes | none |
| `qubes-whonix.patch` | yes | optional one-line reorder |

---

## 1. S8-KS-01: claims real, patch breaks qubesd (REGRESSION)

**What I ran.** `tests/test_ks_real_dispatch.py` and `tests/test_ks_collateral.py` import the real `qubes-core-admin` (`2f4ebb5d`, 2026-12-03). They create real `TemplateVM`/`AppVM` objects with its test pool, and instantiate the extension exactly the way qubesd does (handlers land on `qubes.vm.BaseVM`). Every action goes through the real `features[...] =`, `del features[...]`, `fire_event[_async] (`"features-request"`)`, `template =`, and `apply_deferred_template()` code paths.

**Why the lane test passed.** qubesd calls handlers as `func(self, event, **kwargs)` (`qubes/events.py:148`). `features.py` passes `feature=`, `value=`, `oldvalue=` by keyword. The patch named the parameters `_feature`/`_value`. The lane test called the handlers positionally (`ext.on_kicksecure_feature_set(vm, "...", "kicksecure", "1")`), so it never exercised real dispatch.

```
pre   S1 qvm-features <tpl> kicksecure 1: ok | child tag=False            <- claim confirmed (no propagation)
pre   S4 features-request {kicksecure: '0'}: ok | feature now='1'          <- claim confirmed
pre   S5 halted app: template ks -> whonix-gw: ok | stale tag present=True <- claim confirmed
pre   S6 running app: template plain -> ks | active_template=plain-tpl-6 tag=True  <- premature tag confirmed
post  S1 qvm-features <tpl> kicksecure 1: RAISED TypeError: ...on_kicksecure_feature_set() got an unexpected keyword argument 'feature' [at events.py:148]
post  S2 features-request {kicksecure: '1'}: RAISED TypeError: ... (same)
post  S3 qvm-features --unset <tpl> kicksecure: RAISED TypeError: ...on_kicksecure_feature_delete() got an unexpected keyword argument 'feature'
fixed S1..S6: ok | child tag=True | '0' ignored | stale tag removed | deferred while running, applied after shutdown
```

**Collateral damage.** This is the same `await fire_event_async(...)` path as `qubes/api/misc.py:78`:

```
pre    features-request -> ok     | applied: kicksecure='1', qrexec='1', gui='1', os-distribution='kicksecure', vmexec='1'
post   features-request -> RAISED TypeError | applied: kicksecure='1', qrexec=None, gui=None, os-distribution=None, vmexec=None
fixed  features-request -> ok     | applied: kicksecure='1', qrexec='1', gui='1', os-distribution='kicksecure', vmexec='1'
```

In plain English: with the lane patch in dom0, the first `qubes.FeaturesRequest` from a newly installed Kicksecure template fails. Core never records that the template has `qrexec`/`gui`/`vmexec`, and `app.save()` is skipped. It also self-heals inconsistently: the in-memory `kicksecure=1` suppresses the next event, until qubesd restarts.

**Surgical fix** (`fixes/kicksecure-handler-signature-fix.diff`, same names as core's `services.py`/`vm_config.py`):

```diff
     def on_kicksecure_feature_set(
-        self, vm, _event, _feature, _value, oldvalue=None
+        self, vm, _event, feature, value, oldvalue=None
     ):
...
-    def on_kicksecure_feature_delete(self, vm, _event, _feature):
+    def on_kicksecure_feature_delete(self, vm, _event, feature):
         """Revoke sdwdate-gui-client tag when kicksecure feature is removed."""
+        # pylint: disable=unused-argument
```

**Severity.** The tag only gates sdwdate-gui status messages, so this is LOW (non-QSB). Running children and DispVMs of DVM templates are still skipped until qubesd restarts; that is not a regression.

**Reproduce:** `cd /tmp && python3 $V/tests/test_ks_real_dispatch.py $V/src/ks-{pre,post,fixed} label` and `python3 $V/tests/test_ks_collateral.py ...`

## 2. S8-SG-02: no exposure, and the fix locks out the real client (REGRESSION)

**Why there was no exposure.** The socket lives in `/run/user/<uid>/`, which Qubes creates `0700` and owned by the user, so its own `0666` mode is unreachable by anyone else. `gateway` is read only from root-owned `/etc/sdwdate-gui.d` and `/usr/local/etc/sdwdate-gui.d`.

**Why the fix breaks things.** On a workstation, the system socket unit starts before the user session, so systemd creates `/run/user/1000/sdwdate-gui` itself. `SocketUser=` only chowns the socket node, not the parent directories. I tested this with transient units on systemd 255. Debian trixie's 257 uses the same code path: `socket_address_listen(..., s->directory_mode, ...)` → `mkdir_parents_label()`. The client connects as uid 1000 exactly like `sdwdate_gui_client.py`:

```
--- case=a-upstream
drwxr-xr-x root:root a/1000/sdwdate-gui
srw-rw-rw- root:root a/1000/sdwdate-gui/sdwdate-gui-server.socket
  RESULT: connect as uid 1000 -> OK
--- case=b-lane-patch  (SocketUser=1000 SocketGroup=1000 SocketMode=0600 DirectoryMode=0700)
drwx------ root:root b/1000/sdwdate-gui
srw------- ubuntu:ubuntu b/1000/sdwdate-gui/sdwdate-gui-server.socket
  client Path.exists() raised: PermissionError Permission denied
  RESULT: connect as uid 1000 -> FAILED: Permission denied
--- case=c-proposed-fix  (same, without DirectoryMode)
drwxr-xr-x root:root c/1000/sdwdate-gui
srw------- ubuntu:ubuntu c/1000/sdwdate-gui/sdwdate-gui-server.socket
  RESULT: connect as uid 1000 -> OK
```

`open_connection()` calls `Path.exists()` outside its `try`, so the client crashes on `PermissionError`.

**Fix:** delete `DirectoryMode=0700`; see the diff in §4. The `runuser` change is harmless hardening, but it needs a rebase.

## 3. S8-TIR-01 / 02 / 03: tirdad

### Setup

- Linux **6.18.65** (`tcb/dl/linux-6.18.65.tar.xz`), built with Clang 18.1.3: `CONFIG_CFI=y`, `CFI_PERMISSIVE=n`, `LIVEPATCH=y`, `FINEIBT=y`, `LKDTM=y`.
- Booted under QEMU/KVM with `cfi=kcfi oops=panic panic=-1`. security-misc sets exactly `cfi=kcfi` (`40_kernel_hardening.cfg:241`).
- Upstream tirdad (`53fd435`) and the lane-patched tirdad, each built against that kernel with the same compiler.
- Artifacts and SHA-256 sums are in `kcfi/artifacts/`. The kernel is rebuildable with `kcfi/build-kernel.sh`.

### TIR-01: refuted

Positive control on the same kernel:

```
=== dmesg: SMP alternatives: CFI: Using rehashed retpoline kCFI
[0.630461] CFI failure at lkdtm_indirect_call+0x1b/0x30 (target: lkdtm_increment_int+0x0/0x30; expected type: 0x351530c7)
[0.705340] Kernel panic - not syncing: Fatal exception
```

Unpatched tirdad (`u64` return type) on the same kCFI kernel:

```
=== livepatch enabled=1 transition=0
=== dmesg: livepatch: 'tirdad': patching complete
XFER v4 n=20 ok=20 ...   XFER v6 n=20 ok=20 ...
TSOFF v4 same-4-tuple ts_off drift: client=-998186014 ms server=1314699750 ms -> RANDOM-PER-CALL   <- hook really runs
XFER v4 n=40 ok=21 fail_accept=0 fail_data_stalled=19
XFER v6 n=40 ok=21 fail_accept=0 fail_data_stalled=19
=== TEST_DONE mode=pre (no panic)
```

**Why it can't panic.** The kCFI type hashes really do differ: `__cfi_secure_tcp_seq_and_ts_off` = `0xee92a121` versus the hook's `0x631c5bce` (`logs/tirdad-kcfi-hashes.log`). But the hash is checked only at *indirect* call sites.

- Livepatch switches to the new function with `ftrace_regs_set_instruction_pointer()` (`kernel/livepatch/patch.c:121`) and the trampoline's `RET` (`arch/x86/kernel/ftrace_64.S:254`).
- Every one of the six references to `secure_tcp{,v6}_seq_and_ts_off` in vmlinux is a direct `call`/`jmp`, and none takes the address.

The userland harness only "trapped" because it added an indirect call the kernel never makes. The union return type is still good hygiene, and `static_assert` will catch future API drift. Note it as hygiene with no stability or security impact shown. (On s390x, an aggregate return would change the ABI, but that path was not tested.)

### TIR-02: PASS, upgraded to live

The pre-fix result above versus post-fix:

```
TSOFF v4 ... client=0 ms server=0 ms -> DETERMINISTIC     TSOFF v6 ... -> DETERMINISTIC
XFER v4 n=40 ok=40 fail_accept=0 fail_data_stalled=0      XFER v6 n=40 ok=40 ...
=== TEST_DONE mode=post (no panic)          (no-module baseline: also 40/40)
```

The mechanism is confirmed in 6.18.65 source. The SYN-ACK takes `ts_off` from call #1 (`tcp_input.c:7501-7505`). The cookie ACK recomputes it with call #2 (`syncookies.c:385-391`). When the two differ, the client's PAWS check drops the server's data. This only bites when cookies are actually sent (`tcp_syncookies=1`: SYN-queue overflow) with timestamps on, so it is a reliability bug, LOW–MEDIUM.

**Correct the rationale.** CVE-2026-23247 ("tcp: secure_seq: add back ports to TS offset") is about leaking the source port through a per-host `ts_off`. It has nothing to do with netns isolation, and the kernel's own hash has no `net_hash_mix`. Adding it is harmless.

**Key timing and SMP.** The SipHash key is seeded before `klp_enable_patch()`. The ftrace text-poke IPIs and the klp transition barriers order it before any caller can run. It is wiped in `hook_exit()`, which runs only after the patch is disabled and the module reference dropped. OK.

### TIR-03: partial PASS, with a build regression

- **Version list.** The fixed releases match the CVE record (6.1.191, 6.6.160, 6.12.94, 6.18.17, **6.19.7**, 7.0). But the patch ORs the version fallback with header detection, and `>= 6.18.17` also matches 6.19.0–6.19.6. Those kernels lack the new API, so the build fails (`logs/tirdad-api-selection-truth-table.log`: `6.19.0 / 6.19.6 ... MISMATCH -> build break`; the fixed logic has 0 mismatches).
- **Legacy-branch prototype claim: real.** With the legacy branch forced and real Kbuild default flags (which include `-Werror=strict-prototypes`):

  ```
  legacy-branch pre  clang-6.18.65  default Kbuild flags: rc=2
  tirdad.c:54:12: error: a function declaration without a prototype is deprecated in all versions of C [-Werror,-Wstrict-prototypes]
  legacy-branch post clang-6.18.65  default Kbuild flags: rc=0     (gcc: both rc=0)
  ```

- **Kbuild `-Werror` (requested check): no new warnings.**
  - GCC on host 7.0, `KCFLAGS="-Wall -Wextra -Werror"`: clean, pre and post.
  - Clang 6.18.65, `W=1 KCFLAGS=-Werror`: clean, pre and post.
  - GCC `W=1` shows the same pre-existing `_s_out` `-Wsuggest-attribute=format` hint before and after. tirdad's AGENTS.md forbids touching `_s_out`.
  - (Clang plus `-Wextra` errors inside the kernel's own `kasan-checks.h`, identically pre and post.)
- **Fix** (`fixes/tirdad-api-selection-fix.diff`; host 7.0 Kbuild `-Wall -Wextra -Werror` rc=0 and emits `TIRDAD_HAS_SEQ_AND_TS_OFF=1`):

  ```diff
  -ccflags-y += -DTIRDAD_HAS_SEQ_AND_TS_OFF
  +ccflags-y += -DTIRDAD_HAS_SEQ_AND_TS_OFF=1
  +else
  +ccflags-y += -DTIRDAD_HAS_SEQ_AND_TS_OFF=0
  ...
  -#if defined(TIRDAD_HAS_SEQ_AND_TS_OFF) \
  -  || (LINUX_VERSION_CODE >= KERNEL_VERSION(6, 1, 191) && ...
  +#if defined(TIRDAD_HAS_SEQ_AND_TS_OFF)
  +#if TIRDAD_HAS_SEQ_AND_TS_OFF
  +#define TIRDAD_USE_SEQ_AND_TS_OFF 1
  +#endif
  +#elif (LINUX_VERSION_CODE >= KERNEL_VERSION(6, 1, 191) && ...
  -  || LINUX_VERSION_CODE >= KERNEL_VERSION(6, 18, 17)
  +  || (LINUX_VERSION_CODE >= KERNEL_VERSION(6, 18, 17) && LINUX_VERSION_CODE < KERNEL_VERSION(6, 19, 0)) \
  +  || LINUX_VERSION_CODE >= KERNEL_VERSION(6, 19, 7)
  ```

**Reproduce:** `tests/test_tirdad_live_kcfi.sh lkdtm none pre post` (about 40 s per boot) and `tirdad-logic/truth.sh`.

## 4. S8-SG-01 / SG-03: sdwdate-gui

### Stale base

Upstream moved from `bd100709` (2026-09-15, the lane's mirror) to `3b694602` (2026-12-04). The changes touch `postinst`, `ConnectCheck`, the proxy, the proxy helper, and the units, and `git apply --check` of the lane patch **fails** on upstream. Upstream already fixed two SG-01 sub-claims (the helper now waits forever and uses `ln -s --force`). The root-created symlink, the unrestricted socket unit, and the `sdwdate.conf` typo are all still present upstream.

### SG-01 premise: true in source

- `QREXEC_SERVICE_PATH` is `/run/qubes-rpc:/usr/local/etc/qubes-rpc:/etc/qubes-rpc`, so `/run` wins. The lane's helper `rm -f` of the old link correctly covers in-place upgrades.
- `find_file()` follows a symlinked service with `stat()`.
- When the fork server isn't used (the `nogui:` prefix, or the gateway user simply killed their own `qrexec-fork-server`), the root `qrexec-agent` child runs `qubes_connect()` (`libqrexec/exec.c:807-829`, `agent/qrexec-agent.c:691-708`).

### SG-01: no impact shown

- Every redirected connection first receives qrexec's `"<service+arg> <source>\0"` header.
- The attacker needs a cooperating client VM *and* the gateway `user`.
- The obvious root-only target is Tor's control socket. It still needs cookie auth and closes on pre-auth garbage.
- So: hardening, "no security impact demonstrated".

### SG-01 patch problem: valid dotted names refused (REAL-CODE)

```
anon-whonix    valid Qubes VM name=True  -> relay rc=0 server saw: sdwdate-gui.Connect anon-whonix
anon-whonix.2  valid Qubes VM name=True  -> relay rc=1 server saw: NO CONNECTION
work.tor       valid Qubes VM name=True  -> relay rc=1 server saw: NO CONNECTION
(with fix: all four rc=0, server saw the right name)
```

Qubes' own rule is `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` with at most 31 characters (`qubes/vm/__init__.py`), and the sdwdate-gui server accepts dots too.

### Things checked and found fine

- The relay header matches what the server parses (`split(" ")[1]`).
- qrexec gives executable services separate stdin/stdout socketpairs (`exec.c:261-262`), so `set_blocking(stdin, False)` doesn't affect stdout.
- The policy (`80-whonix.policy`) sets no `user=root`.

### SG-03

The fix is right, but `sdwdate.conf` is *not* "nonexistent": the `sdwdate` package ships it (`d /run/sdwdate ...`), and sdwdate-gui `Depends: sdwdate`. Today's postinst re-applies sdwdate's tmpfiles instead of its own. No security impact.

### Fix on top of the lane patch (`fixes/sdwdate-gui-fix-on-top-of-lane.diff`), plus a rebase onto `3b694602`

```diff
-REMOTE_DOMAIN_RE = re.compile(r"^[A-Za-z0-9_-]{1,63}$")
+REMOTE_DOMAIN_RE = re.compile(r"^[A-Za-z][A-Za-z0-9_.-]{0,30}$")
 SocketMode=0600
-DirectoryMode=0700
-if ! [[ "${target_vm}" =~ ^[A-Za-z0-9_-]{1,31}$ ]]; then
+if ! [[ "${target_vm}" =~ ^[A-Za-z][A-Za-z0-9_.-]{0,30}$ ]]; then
```

## 5. S8-TC-01: tor-ctrl (PARTIAL)

`tests/test_tor_ctrl_adversarial.sh` checks *where the key ends up*, not just the exit code. The attacker is a separate uid (4243, via `setpriv`):

```
pre    A[mode]: rc=0 mode=644 | B[file symlink]: rc=0 key-in-save/ID=yes key-in-sibling=no | C[dir symlink]: rc=0 key-in-sibling=YES | D[shared-dir race]: rc=0 victim=Port=80 Flags=Detach,|250-ServiceID=aaaa victim-mode=644
post   A[mode]: rc=0 mode=600 | B: rc=1 ... | C: rc=1 key-in-sibling=no | D[shared-dir race]: rc=0 victim=Port=80 Flags=Detach,|250-ServiceID=aaaa victim-mode=600
fixed  A[mode]: rc=0 mode=600 | B: rc=1 ... | C: rc=1 key-in-sibling=no | D[shared-dir race]: rc=1 victim=IMPORTANT-CONFIG| victim-mode=644
```

- **A (key mode): PASS.** security-misc forces sudo `umask=0022`.
- **B (the lane's own Test 3) shows no bypass.** `mv` onto a *file* symlink replaces the link, and the key stays in the save directory. Only a *directory* symlink (C) redirects the key, and planting one requires write access to the save directory.
- **D:** with the lane patch, a symlink planted between its `rm` and its non-exclusive `: >` is followed. The victim gets truncated, chmod-ed, and overwritten with key material. This is INSTRUMENTED (a 1 s delay in a `safe-rm` wrapper) and only matters for non-sticky group/world-writable save directories (`fs.protected_symlinks` already covers sticky `/tmp`).
- **Fix** (`fixes/tor-ctrl-fix-on-top-of-lane.diff`):

  ```diff
  +    save_dir_stat="$(stat -L -c '%u %a' -- "${permanent_onion_save%*/}")" || error_msg "Cannot stat permanent onion save directory: ${permanent_onion_save}"
  +    if [ "${save_dir_stat%% *}" != "$(id -u)" ] || (( 8#${save_dir_stat##* } & 8#022 )); then
  +      error_msg "Permanent onion save directory must be owned by the current user and not group/world-writable: ${permanent_onion_save}"
  +    fi
  ...
  -    ( umask 0077 && : > "${onion_tmp_file}" )
  -    chmod 0600 -- "${onion_tmp_file}"
  +    ( set -o noclobber && umask 0077 && : > "${onion_tmp_file}" ) || error_msg "Could not exclusively create temporary onion file: ${onion_tmp_file}"
  ```

## 6. S8-WF-01 / WF-02: whonix-firewall (PASS)

`tests/test_wf_live.sh` runs real nftables in kernel netns, with real NDP (no static neighbor entry), comparing upstream `989ce72` and the patch:

```
WS pre  full                 TCP6->gw:9050=OK  UDP6 sendto=sent    ICMPv6-echo=REPLY-RECEIVED  DNS6->gw:53=dns-ok  gw-wire: UDP6-to-2001:db8::99 RECEIVED-ON-WIRE
WS pre  timesync-fail-closed TCP6->gw:9050=OSError: [Errno 113] No route to host   (NDP hits the final reject)
WS post full                 TCP6->gw:9050=OK  UDP6 sendto=EPERM   ICMPv6-echo=blocked  DNS6->gw:53=dns-ok  gw-wire: DNS6-to-gateway only
WS post timesync-fail-closed TCP6->gw:9050=OK  (NDP accepted; DNS blocked as designed)
GW pre  EXTERNAL_UDP_OPEN_PORTS=51820   from-ext: udp:51820=DELIVERED  from-ws(INTERNAL): udp:51820=DELIVERED
GW pre  EXTERNAL_OPEN_ALL=true          from-ext: udp:51821=DELIVERED tcp:7777=CONNECTED  from-ws(INTERNAL): udp:51821=DELIVERED tcp:7777=blocked
GW post EXTERNAL_UDP_OPEN_PORTS=51820   from-ext: DELIVERED  from-ws(INTERNAL): udp:51820=blocked
GW post EXTERNAL_OPEN_ALL=true          from-ext: udp=DELIVERED tcp=CONNECTED  from-ws(INTERNAL): udp=blocked tcp=blocked
pre  outgoing_allow_ip_list with IPv6 -> firewall rc=1 (nft syntax error on "::ffff:2001:db8::99"; whole ruleset not loaded)
post outgoing_allow_ip_list with IPv6 -> firewall rc=0 (native "ip6 daddr" rule)
```

**WF-01.**
- In Qubes, `setup-ip` pins the gateway neighbor (`nud permanent`), so NDP only matters in non-Qubes Whonix. The patch's NDP accept is required there, and it also fixes IPv6 to the gateway in `timesync-fail-closed` mode.
- Both sys-whonix and the non-Qubes gateway drop forwarded non-Tor traffic, so this is defense in depth only: LOW–MEDIUM.
- Optional: hosts never send `nd-router-advert`/`nd-redirect`, so those two can be dropped from the output allow-list.

**WF-02.**
- All new TCP from the internal interface is redirected to TransPort (`iifname eth1 tcp ... redirect to :9040`), and ICMP is dropped earlier. So "all Gateway ports" is wrong: only non-TCP (UDP) services were exposed, and only with the opt-in settings. LOW.
- `iifname "${ext_if_item}"` reaches nft unquoted, the same as the existing `EXTERNAL_OPEN_PORTS` rule, and is emitted once per external interface.
- Caveat: do not use port 5300 in tests; it is Tor's DNSPort, which is intentionally open internally.

## 7. S8-QW-01: qubes-whonix (PASS)

**Composition.** Upstream master `a5f1775` (fresh) plus `tracker/patches/verified/frontiers/qubes-whonix-main.patch` (`git am`, 4 commits) is identical to `repos/qubes-whonix@fix/security-hardening` (0-line diff). The lane patch `git am`s cleanly on top and passes `py_compile`.

**What I ran.** `tests/test_qw_privdrop.py` runs the real `replace_ip()` as root. The workstation's real order is kept: two `/home/user` files, then root-only files, then the root-only `ip_file`.

```
baseline file-symlink->root torrc | ... root file written THROUGH the user's symlink (IP substitution, mode/owner kept)
baseline fifo xchat.conf          | root files after /home: NOT-UPDATED | ip_file=MISSING | Hung: HUNG >5s (blocked in open)
post     <all 6 hostile layouts>  | euid=0 egid=0 | root files after /home: UPDATED torrc=0o600 0:0 | ip_file=written
```

**The `seteuid` restore works in every realistic exception path.** That includes `EACCES` while privileges are dropped (a read-only user directory), `ELOOP` from file and directory symlinks, a FIFO, and the target being a directory. Root-only edits later in the same process (`torrc`, `simple_ping.py`, `ip_file`) all succeed.

**Theoretical nit, fault injection only.** If `seteuid()` failed right after `setegid()` on the *last* `/home` file, `egid` would stay at the user's gid, and `ip_file` would be created `0:4242`. `write_file_atomic` re-chowns real system files, so they are unaffected. The fix is a one-line reorder (`fixes/qubes-whonix-privdrop-ordering.diff`):

```diff
                 if os.geteuid() == 0:
+                    dropped_privs = True
                     os.setegid(owner_gid)
                     os.seteuid(owner_uid)
-                    dropped_privs = True
```

**Impact.** A constrained write (only old IP → new IP inside a root file that already contains the old IP), plus a boot delay. LOW–MEDIUM, non-QSB.

## 8. S8-AG-01 / AG-02: anon-gw-anonymizer-config (PASS)

`tests/test_ag_key_race.sh` replays the exact upstream sequence (`sudo -u <tor_user> tee <file>; chmod 0600 <file>`). An unprivileged second uid polls for the file:

```
upstream   try 1..3: final mode 600 | attacker read: abcdefgh.onion:descriptor:x25519:SECRETKEY1..3
lane-patch try 1..3: final mode 600 | attacker: could not open
```

- `openssl genpkey -out` already creates `0600`. Only the `tee`'d `.base32` and `.auth_private` files had the window, inside `0755` directories.
- The `hsname`/`client`/port validation is hardening, because that input comes from the root admin.
- AG-01: helper-scripts ships no standalone `has` command, so upstream prints `has: command not found` and skips Qubes detection. The `$qubes_type_of_vm` nounset crash is unreachable as shipped. The fix is cosmetic (wording of `anon-verify` output): LOW.

## Freshness

Checked with `git ls-remote` on 2026-12-04:

| Repo | Lane base | Upstream HEAD | Fresh? |
|---|---|---|---|
| tirdad | `53fd435` | `53fd435` | yes |
| whonix-firewall | `989ce72` | `989ce72` | yes |
| qubes-whonix | `a5f1775` | `a5f1775` | yes |
| **sdwdate-gui** | **`bd10070` (2026-09-15)** | **`3b69460` (2026-12-04)** | **NO — lane patch does not apply** |
| tor-ctrl | `38d752d` | `38d752d` | yes |
| anon-gw-anonymizer-config | `d85b013` | `d85b013` | yes |
| qubes-core-admin-addon-kicksecure | `a889f19` | `a889f19` | yes |

`/srv/qubes-lab/repos/sdwdate-gui` itself is stale and should be refreshed by whoever owns `repos/`. I did not touch it.

## Not verified / limits

- **No live Qubes test.** dom0 and sys-whonix were not touched, as instructed. Package freshness of the live 4.3.2 lab is **unverified**.
- **WF tests** use Linux netns, not real Qubes VMs.
- **kCFI** was tested on x86-64 / 6.18.65 / `cfi=kcfi` only. FineIBT mode, arm64, s390x, and the 6.12 series were not booted. The same ftrace-`RET` reasoning covers FineIBT.
- **SG-01's root `connect()`** is source-level only. No qrexec binary was run.
- **The TC-01 race (case D) is instrumented.** AG-02 replays the exact command sequence, not the full script (which needs a running Tor).
- **systemd** was tested on 255. v257's source shows the same parent-directory behaviour.

## Files

Everything is under `/srv/qubes-lab/runs/saturation-20261204/verify-opus-s8/`:

- **`tests/`:**
  - `test_tirdad_live_kcfi.sh`
  - `test_wf_live.sh`
  - `test_wf_allowlist_v6.sh`
  - `test_qw_privdrop.py`
  - `test_sdwg_socket_dirmode.sh`
  - `test_sdwg_relay_names.py`
  - `test_tor_ctrl_adversarial.sh`
  - `test_ag_key_race.sh`
  - `test_ks_real_dispatch.py`
  - `test_ks_collateral.py`
- **`logs/`:** one log per test above, plus `kcfi-kernel-build.log`, `tirdad-kcfi-hashes.log`, `tirdad-werror.log`, `tirdad-legacy-branch.log`, `tirdad-api-selection-truth-table.log`, and `tirdad-fixed-kbuild-7.0.log`.
- **`fixes/`:** `kicksecure-handler-signature-fix.diff`, `sdwdate-gui-fix-on-top-of-lane.diff`, `tirdad-api-selection-fix.diff`, `tor-ctrl-fix-on-top-of-lane.diff`, `qubes-whonix-privdrop-ordering.diff`.
- **`kcfi/`:** `build-kernel.sh`, `artifacts/` (bzImage, kernel.config, System.map, Module.symvers, `tirdad-{pre,post}.ko`, SHA256SUMS), and `live/` (initramfs, `tcptest.c`, init).
- **`src/`:** throwaway clones (upstream, patched, and fixed variants) used by the tests.
