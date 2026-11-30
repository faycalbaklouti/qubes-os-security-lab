# Adversarial Security & Patch Verification Report — C, Virtualization & Cross-VM Boundary Repositories

> **Second review pass (30 November 2026):** this is a first-pass review, kept unchanged as a record. Several of its statements were later refuted or downgraded, for example coverage claims, "no remaining blockers" statements and many severity ratings. The current decision for every claim is in the [second-pass ledger](adversarial-review/07-second-pass-hostile-review.md).

- **Reviewer:** Skeptical Red-Team / Qubes Security Team Adversarial Verifier (`google/gemini-4-carbon`)
- **Date:** 2026-11-29
- **Workspace Audited:** `<redacted-ip>:/srv/qubes-lab/` (`repos/`, `patches/`, `reports/phase1/`, `reports/phase2/`, `tracker/advisories/`)
- **Threat-Model Baseline:** Official Qubes OS Security Bulletin (QSB) Threat Model (`https://www.qubes-os.org/security/bulletins/` & `https://www.qubes-os.org/doc/security-model/`)
  - **In QSB Threat Model (`CONFIRMED-IN-THREAT-MODEL`):** Exploitable across a real Qubes security boundary — untrusted guest (`AppVM` / `NetVM` / `USBVM`) -> `dom0` or Stubdomain/Xen; untrusted client VM -> service/vault VM (`sys-gpg` / `sys-usb`) beyond intended policy; or `sys-net` / `sys-usb` -> client VM / `dom0`.
  - **Outside QSB Threat Model (`CONFIRMED-DEFENSE-IN-DEPTH`):** Intra-VM user->root issues (standard Qubes VMs grant passwordless root and treat each VM as a single security domain), `dom0`-local admin/CLI/XML/packaging bugs requiring prior `dom0` or `policy.Replace` privilege, hardware-failure-only kernel paths, or build-time helpers.
  - **Overstated Severity / Reachability (`DOWNGRADE`):** Real code defect, but its tracker advisory (`01-in-qubes-threat-model-qsb/` or `README.md`) overstates reachability, memory-corruption mechanics, or QSB eligibility.
  - **Non-Bug / Unreachable (`FALSE-POSITIVE`):** Claimed behavior does not occur or is dead/impossible.

---

## Executive Verdict Matrix

### A. Tracker Advisory & Threat-Model Placement Challenges (High-Priority Corrections Required)

1. **`advisories/01-in-qubes-threat-model-qsb/07-MEDIUM-qrexec-policy-lockout-and-uuid-loopback-bypass.md` (`QSB-DRAFT-06`) -> MUST MOVE OUT OF `01-in-qubes-threat-model-qsb/` (`DOWNGRADE`):**
   - Contradicts the Phase 1 audit report's own explicit conclusion (`reports/phase1/qrexec.md:5`: *"None is QSB material on current evidence"*).
   - **F1 (`PolicyAdmin.replace` `!` temp file)** is reachable **only** by callers already authorized for `policy.Replace` / `policy.include.Replace` (`dom0` by default; Qubes documentation explicitly classifies `policy.Replace` holders as `dom0`-equivalent). No untrusted qube can trigger it.
   - **F5 (`uuid:<self>` loopback)** connects a qube **only to itself** (where code inside that qube already has full execution); no cross-qube or `dom0` privilege boundary is crossed.
   - **F2 (`cmd->cmdline` NULL deref)** requires `dom0` policy to already allow a >255-byte (`NAME_MAX`) service name targeting `dom0` (impossible under default policies) and crashes only the per-call forked child.
2. **`advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-qubesdb-dom0-daemon-oob-and-framing-desync.md` (`QSB-DRAFT-04`) -> MUST MOVE OUT OF `01-in-qubes-threat-model-qsb/` & FIX TITLE/CLAIMS (`DOWNGRADE`):**
   - **Factual error on F1 ("Heap buffer underflow"):** In `qubesdb-daemon`, `qubesdb_remove(d->db, hdr->path)` is **never** passed a heap pointer. Both `handle_vchan_data()` (`daemon/db-cmds.c:702`) and `handle_client_data()` (`:798`) pass `hdr.path` inside a stack `struct qdb_hdr { uint8_t type; char path[64]; uint32_t data_len; }` (`include/qubesdb.h:123-132`). `path[-1]` is C array-subobject UB, **not** a heap buffer underflow: at runtime it reads byte offset `0` of `hdr` (`hdr.type == QDB_CMD_RM == 4 != '/'`), sets `remove_dir = 0`, fails `qubesdb_search(db, "", 1)`, and returns `0` cleanly. The `AddressSanitizer: heap-buffer-overflow` cited in the advisory came solely from the synthetic unit test (`qdb-regression.c`) passing a `malloc`'d `""` directly to `qubesdb_remove()`.
   - **Reachability error on F3:** `QDB_CMD_WATCH` and `QDB_CMD_UNWATCH` are rejected on vchan (`verify_hdr` lines 100-104); `QDB_RESP_OK` on vchan affects **only** that single guest's own dedicated `qubesdb-daemon` instance in `dom0`.
   - **Unpatched title claim:** The advisory title claims *"and Python GIL race in qubes-core-qubesdb"*, yet `qubes-core-qubesdb.patch` **does not touch `python/qubesdb.c`, `client/qdb-client.c`, or `daemon/buffer.c` at all** (leaving F2, F4, F6, F7, F8, F10b, F11, F12 unpatched).
3. **Byte-for-Byte Duplicate Advisory Across Both Threat-Model Folders (`08-MEDIUM-u2f...md` == `03-MEDIUM-u2f...md`):**
   - `advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-u2f-ctap2-disable-policy-bypass.md` and `advisories/02-outside-threat-model-worth-fixing/03-MEDIUM-u2f-in-vm-hidemu-oob-and-usb-proxy-identity.md` have **identical SHA-256 (`e9094c6b6aa1081cea4fa758af9bc46e6855c288db08be60567cdbf0291cd98e`)**.
   - **u2f-F1 (`hidemu.py` `<64`-byte UHID OOB read)** is strictly **intra-VM** (`/dev/hidraw*` inside the client AppVM) and MUST be removed from `01-in-qubes-threat-model-qsb/08-MEDIUM-u2f-ctap2-disable-policy-bypass.md`. Only **u2f-F2 (`ctap2-disable` `elif` bypass in `sys-usb`)** crosses the `AppVM -> sys-usb` boundary.
4. **TWO Genuine Patches Introduce Functional Regressions (`BROKEN`):**
   - **`qubes-vmm-xen-stubdom-linux.patch` (F8 `rootfs/init` `"$@"`)** without the paired `qubes-core-libvirt` `0003` `g_strsplit()` empty-token filter breaks HVM stubdomain boot whenever `emulator_cmdline` contains leading, trailing, or consecutive spaces (passing `""` to `qemu`, which aborts trying to open disk image `""`).
   - **`qubes-app-linux-usb-proxy.patch` (F6 `src/usb-import:87-91`)** leaves `local_busid=${port_status##* }` unconditionally executed when `grep` exits `1` (port not yet in `vhci_hcd/status`), setting `local_busid=""` so `while [ ! -e "/sys/bus/usb/devices/$local_busid" ]` tests `/sys/bus/usb/devices/` (which always exists) and **prematurely exits the attach-wait loop on the first 0.2s poll**.

---

### B. Master Finding & Patch Table

| Repo | Finding | Claimed Sev / Scope | Reviewer Verdict | Patch Quality | Key Gap / Critique |
|---|---|---|---|---|---|
| `qubes-core-qrexec` | F1 `admin.py:242-251` `!` temp file policy lockout | MEDIUM (QSB) | **DOWNGRADE** -> Defense-in-Depth | **PARTIAL** | Requires `policy.Replace` (`dom0`-equiv). Fixed `.name` temp path races concurrent `policy.Replace` calls (`unlink` in `finally` deletes peer's file before `os.replace`). |
| `qubes-core-qrexec` | F2 `qrexec-daemon-common.c:577-579` NULL `cmd` | LOW (QSB) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Untrusted VM needs wildcard `dom0` service policy (>255B name); kills per-call child only. |
| `qubes-core-qrexec` | F3 `qrexec-daemon.c:821-823` signaled child slot leak | LOW (QSB) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Affects only calling VM's own `qrexec-daemon` after 256 signaled policy helpers. |
| `qubes-core-qrexec` | F4 `parser.py:658,1289` `Ask` / `DispVMTemplate` `KeyError` | LOW (QSB) | **CONFIRMED-DEFENSE-IN-DEPTH** | **PARTIAL** | `Ask.evaluate` leaves `target=uuid:...` & `@dispvm:uuid:...` un-normalized for GUI policy agent (violating `:1922`) and still prompts on loopback `ask target=<self>`. |
| `qubes-core-qrexec` | F5 `parser.py:787-789` `uuid:<self>` loopback | LOW (QSB) | **DOWNGRADE** -> Defense-in-Depth | **PARTIAL** | Self-to-self connection crosses no VM boundary. `Ask.evaluate` still offers explicit loopback target before `AllowResolution.execute` blocks it. |
| `qubes-core-qrexec` | F6 `libqrexec/exec.c:515` `free(user)` bad-free | LOW | **DOWNGRADE** -> Defense-in-Depth | **COMPLETE** | Deprecated symbol with zero in-tree callers across all Qubes repos. |
| `qubes-core-qrexec` | F7 `qrexec-daemon.c:610-612` `policy_pending[256]` OOB | LOW | **DOWNGRADE** -> Defense-in-Depth | **COMPLETE** | Reachable only via `dom0`-local `/var/run/qubes/qrexec.<id>` socket with all 256 slots full. |
| `qubes-core-qrexec` | F8 `qrexec-agent.c:729` `sscanf` `EOF` closes uninit fd | LOW | **CONFIRMED-DEFENSE-IN-DEPTH** | **PARTIAL** | Requires malformed `dom0` frame; patch omits `ENSURE_NULL_TERMINATED(params.ident)` before `sscanf`/`LOG("%s")` and allows closing internal FDs (`SOCKET0`). |
| `qubes-core-qrexec` | F9 `qrexec_policy_exec.py:247` `--path` crash | LOW | **DOWNGRADE** (Non-security CLI bug) | **COMPLETE** | Pure `dom0` CLI typo (`args.path` -> `parsed_args.path`). |
| `qubes-core-qubesdb` | F1 `db-core.c:165` empty `QDB_CMD_RM` `path[-1]` | MEDIUM (QSB) | **DOWNGRADE** -> Defense-in-Depth (`LOW`) | **COMPLETE** | Stack `struct qdb_hdr` has `uint8_t type` at `path[-1]`, NOT heap underflow; never crashes or leaks in daemon. |
| `qubes-core-qubesdb` | F3 `db-cmds.c:750,834` `WATCH`/`UNWATCH`/`OK` body | MEDIUM (QSB) | **DOWNGRADE** -> Defense-in-Depth (`LOW`) | **PARTIAL** | `WATCH`/`UNWATCH` are local-only; `discard_data` uses blocking `read()`, stalling event loop on short body; F2/F4/F6/F7/F8/F11/F12 unpatched despite advisory title. |
| `qubes-core-qubesdb` | F5 `db-core.c:145` OOM `memcpy(NULL)` after `free` | MEDIUM (QSB) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Requires `malloc(<=3071)` failure; patch preserves existing value cleanly. |
| `qubes-core-qubesdb` | F9 `db-cmds.c:796` `memcpy(&hdr, NULL, 0)` UB | LOW | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Zero-length UB sanitizer cleanup. |
| `qubes-core-qubesdb` | F10 `db-cmds.c:123,127` unterminated path & max len | LOW | **CONFIRMED-DEFENSE-IN-DEPTH** | **PARTIAL** | Unterminated path fixed, **but** `data_len >= QDB_MAX_DATA` (`:127`) vs client `> QDB_MAX_DATA` (`qdb-client.c:676`) & `python/qubesdb.c:132` narrowing left unpatched. |
| `qubes-linux-utils` | F1 `gptfixer/gpt.c:683` `pread64` error exits `0` | MEDIUM (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Cleanly exits `EXIT_IO` (`2`). |
| `qubes-linux-utils` | F2 `gptfixer/gpt.c:706` `StartingLBA > EndingLBA` | MEDIUM (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Cleanly rejects reversed extents. |
| `qubes-linux-utils` | F4 `gptfixer/gpt.c:789` `check_gpt_header` in `assert` | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Enforced in `-DNDEBUG` builds before writing. |
| `qubes-linux-utils` | F6 `qrexec-lib/unpack.c:272` `path_dup` leak & `AT_FDCWD` | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Frees `path_dup` and guards `safe_dirfd != AT_FDCWD`. |
| `qubes-linux-utils` | F7 `qrexec-lib/unpack.c:263` negative `errno` status | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Sends positive `EILSEQ` matching regular-file path. |
| `qubes-linux-utils` | F12 `kernel-modules/genfs.c:120-135` prefix match | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Exact length + `memcmp` via `dirent_name_is()`. *(Note: repo F3, F5 `meminfo-writer.c` OOB loop, F8, F9, F10, F11 unpatched.)* |
| `qubes-core-libvirt` | F1 `0003-...patch:77-83` `<emulator type>` double-free/fail-open | MEDIUM (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Fixes `g_autofree` double-free, UAF error string, and unsigned `< 0` fail-open in `dom0` `libvirtd`. |
| `qubes-core-libvirt` | F4 `0009-...patch:96-101` graphics attrs outside tag | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **PARTIAL** | Formats into `&attrBuf` cleanly, but parser (`0009:71`) still accepts missing `domain` (`NULL`) despite mandatory RNG schema. |
| `qubes-linux-kernel` | F2 `xen-pciback-pm-suspend.patch:63` NULL `dev_data` panic | MEDIUM (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Prevents `dom0` noirq oops/`PANIC_ON_OOPS` when boot-hidden PCI device failed late init. |
| `qubes-linux-kernel` | F9 `kernel-updater.py:22,32-35` timeout & prefix match | LOW (Outside) | **DOWNGRADE** (Maintainer CI script) | **COMPLETE** | Maintainer packaging tool; tarballs are GPG-verified regardless. |
| `qubes-vmm-xen-stubdom-linux` | F3 `vchan-socket-proxy.c:345-366` `EAGAIN` `insiz=-1` | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **PARTIAL** | Fixes `read()` `EAGAIN`/`EINTR`, **but** `socket_wr()` (`:128`) still exits on `EINTR` and busy-spins 100% CPU at `:363-364` on non-blocking `EAGAIN`. |
| `qubes-vmm-xen-stubdom-linux` | F7 `vchan-socket-proxy.c` `-r`, `parse_fd`, `blocking=0` | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **PARTIAL** | `libxenvchan_fd` & `accept()` bypass `< FD_SETSIZE` before `FD_SET`; double-`close()` at `:365,426,612`; reconnect leaks stale `inbuf[0..insiz)` into next session. |
| `qubes-vmm-xen-stubdom-linux` | F8 `rootfs/init:19-28,215` `dm-argv` word-splitting | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **BROKEN** | Passing `"$@"` without fixing `libvirt` `0003:224` `g_strsplit(..., " ", 0)` passes `""` to `qemu` on doubled/leading/trailing spaces in `emulator_cmdline`, breaking HVM boot. *(F5 `xen_pt` `1<<32` & F6 IGD VBIOS also unpatched.)* |
| `qubes-app-u2f` | F1 `hidemu.py:178-180` `<64`B UHID report heap OOB read | MEDIUM (Both!) | **DOWNGRADE** -> Defense-in-Depth | **COMPLETE** | Intra-AppVM `/dev/hidraw*` only (outside QSB model); remove duplicate from `01-in-qubes-threat-model-qsb/`. Fix (`from_buffer_copy` + size check) is solid. |
| `qubes-app-u2f` | F2 `protocol.py:157-163` `ctap2-disable` `elif` bypass | MEDIUM (QSB) | **CONFIRMED-IN-THREAT-MODEL** (`LOW`/`MEDIUM`) | **COMPLETE** | Crosses `AppVM -> sys-usb` qrexec boundary when admin creates both `ctap1-disable` and `ctap2-disable`. |
| `qubes-app-u2f` | F3 `hidemu.py:80-107,300` channel wedge & table cap | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **PARTIAL** | Single valid `INIT` (`58 <= bcnt <= 7609`) with no `CONT` still wedges `cid` forever (`CTAPHID_INIT` resync on non-broadcast `cid` rejected at `:361`); eviction drops active channels. |
| `qubes-app-u2f` | F4 `protocol.py:168,302`, `ctap1.py:55` short/UTF-8 APDU | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **PARTIAL** | Hardens empty/1-byte/non-UTF-8 APDUs from `sys-usb`, **but** `ctap1.py:174,194,276,319-320,349` still uses raw `assert` on untrusted `sys-usb`/client frames. |
| `qubes-app-linux-usb-proxy` | F5 `core3ext.py:311-312` `_name` overwritten by `serial` | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **COMPLETE** | Fixes `dom0` USB device name display and QubesDB read caching. |
| `qubes-app-linux-usb-proxy` | F6 `USBDetach:61`, `usb-import:87,105` `$?` & `[[` | LOW (Outside) | **CONFIRMED-DEFENSE-IN-DEPTH** | **BROKEN** | In `usb-import:87-91`, `grep` exit `1` sets `port_status=""` -> `local_busid=""` -> `[ ! -e "/sys/bus/usb/devices/" ]` is FALSE, breaking `wait_for_attached()` immediately! Also `usb-export:153` (F7) is unpatched. |
| `qubes-app-linux-split-gpg` | F1 `src/multiplex.c:91-92` `(&untrusted_hdr)+k` 8x stack OOB | MEDIUM (QSB) | **CONFIRMED-IN-THREAT-MODEL** (QSB `MEDIUM`) | **PARTIAL** | Genuine cross-VM client->vault stack OOB write (up to +56B). `multiplex.c` `read_all()` is clean, **but** `gpg-server.c:38` (1028B `read`) and `multiplex.c:233,255` (`process_out` `write`) remain unlooped. |
| `qubes-app-linux-split-gpg` | F2 `gpg-common.h:209` `--trusted-key` & `--trust-model tofu` | MEDIUM (QSB) | **CONFIRMED-IN-THREAT-MODEL** (QSB `MEDIUM`) | **PARTIAL** | Genuine cross-client vault `trustdb.gpg` poisoning! **Remaining bypass proven live on GnuPG 2.4.4:** `allowed_trust_models[]` (`gpg-common.c:437`) still allows `--trust-model classic` (and `pgp`), which **permanently overwrites the stored trust model in `trustdb.gpg`** for subsequent default (`auto`) verifications across all clients! |
| `qubes-app-linux-split-gpg2` | F3 `splitgpg2/__init__.py:873` `char[1:2]` UID unescape | LOW (QSB) | **CONFIRMED-IN-THREAT-MODEL** (`LOW`) | **COMPLETE** | Fixes `:`/`\` corruption in vault pinentry `SETKEYDESC`. |
| `qubes-app-linux-split-gpg2` | F4 `splitgpg2/__init__.py:1283` `nocomp` curve bypass | LOW (QSB) | **CONFIRMED-IN-THREAT-MODEL** (`LOW`) | **COMPLETE** | Enforces curve allow-list before `nocomp` early return when `allow_keygen=yes`. |
| `qubes-app-linux-split-gpg2` | F5 `splitgpg2/__init__.py:647` missing `drain()` | LOW (QSB) | **CONFIRMED-IN-THREAT-MODEL** (`LOW`) | **COMPLETE** | Prevents unread client responses from growing vault RAM unboundedly. |
| `qubes-app-linux-split-gpg2` | F6 `splitgpg2/__init__.py:436` post-`Filtered` pipeline | LOW (QSB) | **CONFIRMED-IN-THREAT-MODEL** (`LOW`) | **COMPLETE** | `self.closed` stops pipelined commands from firing `request_timer` prompts after a policy violation. |
| `qubes-app-linux-split-gpg2` | F7 `splitgpg2/__init__.py:849` long UID `SETKEYDESC` | LOW (Outside) | **DOWNGRADE** -> Defense-in-Depth (`LOW`) | **COMPLETE** | Fail-closed usability issue on vault keyring UIDs; UTF-8 truncation preserves full fingerprints. |
| `qubes-app-linux-gpg-sign` | F8 `qubes-gpg-signer.c:98-100` `a-f` case-folding | LOW (QSB) | **CONFIRMED-IN-THREAT-MODEL** (`LOW`) | **COMPLETE** | Rejects non-canonical lowercase hex (`exit 16`), closing case-sensitive `deny` policy mismatch. |

---

## Detailed Per-Repository Adversarial Review

### 1. `qubes-core-qrexec` (`f54d351` vs `662cbf0`)

#### Threat-Model & Claim Challenge
- **F1 (`qrexec/policy/admin.py:242-251` — Non-atomic `!` temp file during `PolicyAdmin.replace`):**
  - *Challenge:* Rated `MEDIUM` inside `01-in-qubes-threat-model-qsb/07-MEDIUM-qrexec-policy-lockout-and-uuid-loopback-bypass.md` (`QSB-DRAFT-06`). In Qubes OS, `policy.Replace` and `policy.include.Replace` are privileged management RPCs restricted to `dom0` (or a dedicated policy-management GUI VM explicitly granted total control over qrexec policy). An untrusted AppVM, NetVM, or USBVM **cannot** invoke `_common_replace()`. An ENOSPC/crash during an administrator's own policy save is a **reliability/availability bug (`DOWNGRADE` -> `CONFIRMED-DEFENSE-IN-DEPTH`)**, not a QSB security boundary violation.
  - *Patch Critique (`PARTIAL`):* Switching `RENAME_PREFIX` from `"!"` to `"."` prevents `parser.filter_filepaths()` from loading the temporary file, and `os.replace()` + `finally: temp_path.unlink(missing_ok=True)` cleans up on write failure. **However**, `temp_path = path.with_name("." + path.name)` (`admin.py:244`) uses a **static temp filename per target policy** without locking:
    - Because `policy.Replace` runs in separate per-call processes, two concurrent `policy.Replace` calls targeting the same policy file (e.g. with `token=any` during Salt orchestration) race on `.file.policy`: Process B overwrites `.file.policy` or runs `temp_path.unlink(missing_ok=True)` in `finally:` after its own `os.replace()`, unlinking Process A's newly written `.file.policy` right before Process A calls `os.replace()` (`FileNotFoundError`)!
    - *Recommended fix:* Use `tempfile.NamedTemporaryFile(dir=path.parent, prefix="." + path.name + ".", delete=False)` so each writer owns a unique dot-prefixed inode.
- **F2 (`daemon/qrexec-daemon-common.c:577-579` — `cmd->cmdline` NULL deref):**
  - *Challenge:* In `qrexec-daemon.c:1206-1263`, `run_qrexec_to_dom0()` is reached **only after** `qrexec-policy-daemon` returns `RESPONSE_ALLOW` with `target=dom0`, and `parse_qubes_rpc_command()` returns `NULL` at `libqrexec/exec.c:603-606` only when `name_len > NAME_MAX` (`255`). No default Qubes policy grants `*` (arbitrary >255-char service names) to `dom0`, and even under a custom wildcard policy only the transient per-call forked child segfaults. `qrexec-client -l` (`qrexec-client.c:383-423`) is `dom0`-local. **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH`. **Patch:** `COMPLETE`.
- **F3 (`daemon/qrexec-daemon.c:821-829` — Signaled policy child leaks `policy_pending[]` slot):**
  - *Challenge:* `qrexec-daemon` runs one instance per VM (`remote_domain_id`), so exhausting 256 slots stalls only the calling VM itself and requires 256 policy child crashes in `dom0`. **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH`. **Patch:** `COMPLETE` (`waitpid(-1, &status, WNOHANG)` cannot return stopped children without `WUNTRACED`, so `else` accurately captures `WIFSIGNALED`).
- **F4 (`qrexec/policy/parser.py:656-660, 1295-1328` — `DispVMTemplate.expand` & `Ask.evaluate` `KeyError`):**
  - *Challenge:* Triggered only by stale admin-authored policy rules referencing deleted VMs or `ask target=@dispvm`; fails closed. **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH`.
  - *Patch Critique (`PARTIAL`):*
    1. Look at `parser.py:1922-1928` in `collect_targets_for_ask()`: `# The policy agent cannot handle UUIDs ... expansion.add(uuid_to_name(info, potential_target))`. In the F4 patch (`parser.py:1299-1324`), `target = IntendedTarget(self.target).verify(system_info=request.system_info)` returns `"uuid:<uuid>"` (for `ask target=uuid:<uuid>`) or `"@dispvm:uuid:<uuid>"` (for `ask target=@dispvm:uuid:<uuid>`) **without calling `uuid_to_name()`**! Consequently, `targets_for_ask = [target]` sends raw `uuid:` strings to `qrexec-policy-agent` and mismatches name-spelled `default_target` (or vice versa at `:1345-1368`).
    2. Explicit `ask target=<source>` or `ask target=uuid:<source>` is not filtered out of `targets_for_ask` (unlike `collect_targets_for_ask` at `:1951-1954`), prompting the user in `dom0` for an unsupported loopback call that `AllowResolution.execute()` will immediately reject after approval.
- **F5 (`qrexec/policy/parser.py:787-797` — `uuid:<self>` loopback guard bypass):**
  - *Challenge:* Even if `vm1` matches `@anyvm` and calls `qrexec-client-vm uuid:<vm1-uuid> svc`, the target is `vm1` itself — **zero cross-VM privilege is gained**. **Verdict:** `DOWNGRADE` (from QSB headline to `CONFIRMED-DEFENSE-IN-DEPTH`). **Patch:** `PARTIAL` (blocks execution in `AllowResolution.execute`, though `Ask.evaluate` still prompts when `ask target=uuid:<self>` is explicit).
- **F6 (`libqrexec/exec.c:510-517`), F7 (`qrexec-daemon.c:610-613`), F8 (`qrexec-agent.c:726-733`), F9 (`qrexec_policy_exec.py:246-247`):**
  - **F6:** Zero callers in any Qubes repo (`DOWNGRADE`, Patch `COMPLETE`).
  - **F7:** Requires `dom0`-local client connection to `/var/run/qubes/qrexec.<domid>` while all 256 `policy_pending` slots are occupied (`DOWNGRADE`, Patch `COMPLETE`).
  - **F8:** Requires malformed `MSG_SERVICE_REFUSED` from trusted `dom0` (`CONFIRMED-DEFENSE-IN-DEPTH`). **Patch `PARTIAL`:** `params.ident` (32-byte `char[32]` read directly from `ctrl_vchan` at `:726`) still lacks `ENSURE_NULL_TERMINATED(params.ident)` prior to `sscanf()` and `LOG(WARNING, "... '%s'", params.ident)`, risking a stack overread if `params.ident` contains no NUL byte, and `close(socket_fd)` still accepts arbitrary integers (e.g. `SOCKET0`).
  - **F9:** Pure `dom0` CLI bug (`DOWNGRADE`, Patch `COMPLETE`).

---

### 2. `qubes-core-qubesdb` (`8364db1` vs `0e21ba3`)

#### Threat-Model & Claim Challenge
- **F1 (`daemon/db-core.c:169-174`, `daemon/db-cmds.c:472-475` — Empty `QDB_CMD_RM` key):**
  - *Challenge:* Advisory `06-MEDIUM-qubesdb-dom0-daemon-oob-and-framing-desync.md` claims `"Heap buffer underflow on empty removal key ... Confirmed via AddressSanitizer (heap-buffer-overflow at db-core.c:165)"`. **This is false for the real daemon binary:**
    - Every production call to `qubesdb_remove()` comes from `handle_rm(d, client, &hdr)` (`db-cmds.c:477`), where `hdr` is a **stack** `struct qdb_hdr` (`db-cmds.c:702, 798`).
    - In `include/qubesdb.h:123-132`, `struct qdb_hdr` lays out `uint8_t type;` at offset `0` and `char path[64];` at offset `1`. Indexing `path[-1]` reads `hdr.type` (`QDB_CMD_RM == 4 != '/'`), never underflows the stack object or heap, finds no entry matching `""`, and returns `0`.
  - **Verdict:** `DOWNGRADE` (C subobject bounds UB `LOW`, `CONFIRMED-DEFENSE-IN-DEPTH`). **Patch:** `COMPLETE`.
- **F3 (`daemon/db-cmds.c:756-760, 845-863` — `WATCH`/`UNWATCH`/`QDB_RESP_OK` body framing):**
  - *Challenge:* `WATCH`/`UNWATCH` are blocked on vchan (`verify_hdr` lines 100-104). On vchan, `QDB_RESP_OK` with `data_len > 0` only affects that guest's own per-VM `qubesdb-daemon` in `dom0` (where the guest already controls its vchan messages). **Verdict:** `DOWNGRADE` (`CONFIRMED-DEFENSE-IN-DEPTH`).
  - *Patch Critique (`PARTIAL`):*
    1. Calling `discard_data_and_send_error(d, client, &hdr)` on local `CMD_WATCH`/`CMD_UNWATCH` invokes `read_vchan_or_client()` (`db-cmds.c:254-266`), a **blocking `read()` loop** on `client->fd`. A local client advertising `data_len = 3000` on `CMD_WATCH` without sending the body freezes the entire single-threaded `qubesdb-daemon` (including vchan sync) — i.e., `qubesdb.md` **F2**, which was left unpatched!
    2. **Advisory-vs-Patch Mismatch:** Advisory `06-MEDIUM-qubesdb...md` explicitly cites the **Python GIL race (`python/qubesdb.c`)**, blocking local socket reads (`F2`), and `buffer.c` OOM drops (`F4`), **none of which are patched in `qubes-core-qubesdb.patch`**!
- **F5 (`daemon/db-core.c:132-161` — OOM `memcpy(NULL)`):** `CONFIRMED-DEFENSE-IN-DEPTH`, Patch `COMPLETE`.
- **F9 (`daemon/db-cmds.c:806-807` — `memcpy(&hdr, NULL, 0)`):** `CONFIRMED-DEFENSE-IN-DEPTH`, Patch `COMPLETE`.
- **F10 (`daemon/db-cmds.c:122-128` — Unterminated `path` & `QDB_MAX_DATA` off-by-one):** `CONFIRMED-DEFENSE-IN-DEPTH`, Patch **`PARTIAL`**: `memchr` fixes silent key truncation, **but** `if (untrusted_hdr->data_len >= QDB_MAX_DATA)` (`db-cmds.c:127`) was not updated to `>` to match `client/qdb-client.c:676` (`value_len > QDB_MAX_DATA`) and `include/qubesdb.h:128`, nor was `python/qubesdb.c:132,141` (`Py_ssize_t` -> `unsigned int` truncation) fixed.

---

### 3. `qubes-linux-utils` (`6541d3f` vs `a760ba7`)

- **Patched Findings (F1 `gpt.c:683`, F2 `gpt.c:706`, F4 `gpt.c:795`, F6 `unpack.c:273`, F7 `unpack.c:264`, F12 `genfs.c:105`):**
  - All 6 patched findings are accurately placed outside the QSB threat model (`CONFIRMED-DEFENSE-IN-DEPTH`), and each individual hunk is **`COMPLETE`** and verified with `-DNDEBUG` and ASan/UBSan/LSan tests.
- **Unpatched Repo Findings (`PARTIAL` repo remediation):**
  - Six confirmed defects from `reports/phase1/linux-utils.md` remain **completely unpatched** in `qubes-linux-utils.patch`:
    1. **F5 (`qmemman/meminfo-writer.c:43-49`):** `while (nitems != (1<<6)-1 || !*ptr)` uses `|| !*ptr` instead of `&& *ptr`! When `/proc/meminfo` is truncated or missing any of the 6 expected fields, `*ptr == '\0'` keeps `!*ptr == 1` **true forever**, advancing `ptr += len` out-of-bounds past the buffer (or using uninitialized stack `len` if the very first `sscanf` fails!).
    2. **F3 (`gptfixer/gpt.c:512-514`):** Backup GPT `header->MyLBA != sector_offset` only warns instead of failing, using untrusted `header->MyLBA` in bounds calculations.
    3. **F8 (`kernel-modules/qubes-prepare-vm-kernel:60`):** Unquoted `$output_file` and bash syntax under `#!/bin/sh`.
    4. **F9 (`imgconverter/qubesimgconverter/__init__.py:166-178`):** `gm identify` and `gm convert` exit codes ignored, returning truncated/empty `Image` buffers on failure.
    5. **F10 & F11 (`gptfixer/gpt.c:508, 1010`):** Extended `HeaderSize > sizeof(h)` CRC mismatch and `old_sectors < 6` assertion trigger.

---

### 4. `qubes-core-libvirt` (`4b62feb` vs `7f44946`)

- **F1 (`0003-libxl-Stubdom-emulator-type.patch:72-86` — `<emulator type>` `g_autofree` double-free, UAF error report, and unsigned `< 0` fail-open):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`MEDIUM` inside `dom0` `libvirtd`; XML originates from `dom0`, not untrusted guests, so placement in `02-outside-threat-model-worth-fixing/` is exact).
  - **Patch Quality:** **`COMPLETE`** for F1 (`int emulator_type`, error reported before `tmp` goes out of scope, `return NULL` lets `g_autofree` free `tmp` once, `g_clear_pointer(&tmp, g_free)` on valid path, and `0011` patch context updated cleanly with `--fuzz=0` on `libvirt-12.8.0`). *(Warning: `0003:224` `g_strsplit()` was NOT updated for stubdom-F8 — see Section 6 below!)*
- **F4 (`0009-libxl-add-support-for-qubes-graphic-device.patch:97-101` — `domain` & `log_level` written to `buf` instead of `&attrBuf`):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`LOW`).
  - **Patch Quality:** **`PARTIAL`** (minor): Serialization into `&attrBuf` fixes XML round-tripping, **but** `virDomainGraphicsDefParseXMLQubes()` (`0009:71`) still permits `<graphics type='qubes'/>` with no `domain` attribute (`def->data.qubes_gui.domain == NULL`), violating the mandatory `<attribute name="domain">` in `domaincommon.rng` (`0009:158-160`) and passing `NULL` `domname` to `libxl`.

---

### 5. `qubes-linux-kernel` (`34b633a` vs `74975ed`)

- **F2 (`xen-pciback-pm-suspend.patch:60-65` — `xen_pcibk_suspend_noirq()` NULL `dev_data` dereference -> `dom0` kernel panic on host suspend):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`MEDIUM` `dom0` host crash when a boot-hidden `xen-pciback.hide=` PCI device failed late initialization and the laptop/host suspends under `CONFIG_PANIC_ON_OOPS=y`; not guest-triggerable).
  - **Patch Quality:** **`COMPLETE`** (`if (!dev_data) return 0;` matches the driver's sysfs callbacks and builds cleanly under `make W=1`).
- **F9 (`kernel-updater.py:22, 32-37` — Missing HTTP timeout, `'6.1'` matching `'6.12'`/`'6.18'`, empty `IndexError`):**
  - **Verdict:** `DOWNGRADE` (non-security maintainer workflow script; upstream kernel tarballs are GPG-verified).
  - **Patch Quality:** **`COMPLETE`**.

---

### 6. `qubes-vmm-xen-stubdom-linux` (`a022088` vs `33cfacf`)

- **F3 (`helpers/vchan-socket-proxy.c:375-398` — `read()` `EAGAIN` `ret = -1` added to `insiz` -> `libxenvchan_write(..., SIZE_MAX)` & `inbuf - 1` OOB):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`LOW` latent bug).
  - **Patch Quality:** **`PARTIAL`**.
    1. `socket_wr()` (`vchan-socket-proxy.c:127-129`) still executes `if (ret < 0 && errno != EAGAIN) exit(1);` **without `&& errno != EINTR`**, aborting the proxy if a signal interrupts `write()`.
    2. At vchan disconnect (`vchan-socket-proxy.c:363-364`), `while (outsiz) socket_wr(state->output_fd);` spins in a tight loop on non-blocking `output_fd` without `select()`, burning **100% CPU indefinitely** if the UNIX socket buffer is full (`EAGAIN`).
- **F7 (`helpers/vchan-socket-proxy.c:156-176, 289, 469, 488-502, 521` — `-r` optstring, `--reconnect-marker` validation, `parse_fd`, `ctrl->blocking = 0`):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`LOW`; note `ctrl->blocking = 0` fixes a real uninitialized struct field read in raw `libxenvchan` since `qubes-core-vchan-xen` sets `blocking = 1` in its wrapper while `libxenvchan` itself does not!).
  - **Patch Quality:** **`PARTIAL`**. Three concrete C bugs remain in `vchan-socket-proxy.c`:
    1. **Unchecked `FD_SET` on runtime descriptors:** `parse_fd()` checks `< FD_SETSIZE` only for CLI-supplied FD numbers; `libxenvchan_fd` (`:332, 350`) and `accept()`ed client sockets (`:577, 341, 346`) are passed directly to `FD_SET()` without checking `0 <= fd < FD_SETSIZE`.
    2. **Double-`close()` of identical socket descriptor:** `state.input_fd` and `state.output_fd` alias the **same** FD in both `connect_socket` (`:562`) and `accept` (`:577`) modes. While `:390` guards `if (state->input_fd == state->output_fd)`, lines `:365-368` (vchan disconnect), `:426-429` (reconnect marker), and `:612-615` (`main` teardown) call `close()` twice on the same FD!
    3. **Cross-session `inbuf` data leak on `--reconnect-marker` (`:417-431`):** When `reconnect_found` triggers in `data_loop()`, `outsiz` is updated to `newsiz` (`:424`), **but `insiz` is NOT reset to `0`**! Any unflushed QMP response bytes left in `inbuf[0..insiz)` from the disconnected session remain buffered and are transmitted to the newly reconnected `dom0` QMP client!
- **F8 (`rootfs/init:19-28, 178-194, 215` — `dm-argv` newline word-splitting & empty-argument loss):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`LOW`, `dom0`-controlled XenStore `dm-argv`).
  - **Patch Quality:** **`BROKEN` (REGRESSION WHEN PAIRED WITH UNPATCHED `qubes-core-libvirt` `0003:224`!)**:
    - In `qubes-core-libvirt/0003-libxl-Stubdom-emulator-type.patch:224`, `b_info->extra_hvm = g_strsplit(def->emulator_cmdline, " ", 0);` splits on single ASCII spaces without dropping empty strings — so leading, trailing, or doubled spaces in `<emulator cmdline=" -cpu  host "/>` write `""` entries into XenStore `image/dm-argv`.
    - Before `qubes-vmm-xen-stubdom-linux.patch`, `rootfs/init` expanded unquoted `$dm_args` with `IFS=$'\n'`, which silently collapsed empty lines so QEMU received `["-cpu", "host"]` and booted.
    - After `qubes-vmm-xen-stubdom-linux.patch` (with `0003` left unpatched as acknowledged in `stubdom-virt-evidence.md`), `"$@"` passes `""` verbatim as a positional argument to `qemu`, **causing QEMU to treat `""` as a disk image path and fail HVM startup (`qemu: '': Could not open '': No such file or directory`)**!
    - *Required fix:* Filter empty tokens in `libxl_conf.c` (or skip empty arguments in `rootfs/init` unless immediately preceded by an option expecting an argument).
- **Unpatched Stubdom QEMU Patches (`stubdom-virt.md` F5 & F6):**
  - **F5 (`qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:51`):** `1 << (reg->size * 8)` triggers undefined behavior (`1 << 32`) on 4-byte PCI config writes on a **guest-reachable HVM PCI passthrough path** in QEMU, alongside dword misalignment — **left completely unpatched**.
  - **F6 (`qemu/patches/0016` & `0017`):** `memory_region_unref(&dev->rom)` and `MAP_ANONYMOUS` zeroed VBIOS mapping — **left unpatched**.

---

### 7. `qubes-app-u2f` (`6199b24` vs `c3e581b`) & `qubes-app-linux-usb-proxy` (`01acd24` vs `e15ab90`)

- **Duplicate Advisory Defect:** Remove `u2f-F1`, `u2f-F3`, `u2f-F4`, `usb-proxy-F5`, and `usb-proxy-F6` from `advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-u2f-ctap2-disable-policy-bypass.md` (currently a byte-for-byte copy of `02-outside-threat-model-worth-fixing/03-MEDIUM-u2f-in-vm-hidemu-oob-and-usb-proxy-identity.md`).
- **u2f-F1 (`qubesctap/client/hidemu.py:188-197` — `<64`-byte UHID report heap OOB read):**
  - **Verdict:** `DOWNGRADE` for QSB folder -> `CONFIRMED-DEFENSE-IN-DEPTH` (intra-AppVM `/dev/hidraw*` -> `qctap-proxy` in the same AppVM).
  - **Patch Quality:** **`COMPLETE`**.
- **u2f-F2 (`qubesctap/protocol.py:157-166` — `ctap2-disable` `elif` bypass in `sys-usb`):**
  - **Verdict:** `CONFIRMED-IN-THREAT-MODEL` (`LOW`/`MEDIUM`: allows untrusted `AppVM` permitted by default `@anyvm sys-usb allow` qrexec policy to invoke CTAP2 CBOR services in `sys-usb` — including touchless `ctap.GetInfo` and `ctap.ClientPin` — when an administrator created both `/etc/qubes/ctap1-disable` and `/etc/qubes/ctap2-disable`).
  - **Patch Quality:** **`COMPLETE`**.
- **u2f-F3 (`qubesctap/client/hidemu.py:84-110, 318-322` — CTAPHID channel wedge & unbounded channels):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`LOW`).
  - **Patch Quality:** **`PARTIAL`**:
    1. Sending one valid `INIT` packet with `58 <= bcnt <= 7609` and omitting `CONT` still leaves `self.remaining > 0` forever (no transaction timeout), AND `handle_ctaphid_init` (`hidemu.py:361`) enforces `expected_cid=CTAPHID_CID.BROADCAST`, rejecting FIDO CTAPHID § 4.1.9.1.2 per-channel `CTAPHID_INIT` resynchronization with `INVALID_CHANNEL`!
    2. `create_new_channel()` (`:318-322`) evicts the oldest channel at `MAX_CHANNELS = 128` even while an active user-touch qrexec transaction is in flight on that channel.
- **u2f-F4 (`qubesctap/protocol.py:168, 306`, `ctap1.py:55` — Malformed APDU / UTF-8 handling across `sys-usb <-> AppVM`):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`LOW`).
  - **Patch Quality:** **`PARTIAL`**: `qubesctap/ctap1.py:174, 194, 276, 319-320, 349` still uses raw `assert` statements on `untrusted_ins`, `untrusted_p2`, and `untrusted_request_data` outside `CommandAPDU.__init__` (which raise unhandled `AssertionError` or disappear under `python -O` instead of raising `ApduError(APDU.WRONG_DATA)`).
- **usb-proxy-F5 (`qubesusbproxy/core3ext.py:312` — `self._serial` overwrites `self._name`):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`LOW`; physical USB device / `sys-usb` already controls both `iProduct` and `iSerialNumber`, so no new cross-VM spoofing capability beyond fixing misleading UI strings and broken caching).
  - **Patch Quality:** **`COMPLETE`**.
- **usb-proxy-F6 (`qubes-rpc/qubes.USBDetach:61-65`, `src/usb-import:87-91, 105-109` — Masked `grep` exit status & `[[` under `/bin/sh`):**
  - **Verdict:** `CONFIRMED-DEFENSE-IN-DEPTH` (`LOW`).
  - **Patch Quality:** **`BROKEN` (`wait_for_attached` false-success bug) & `PARTIAL` (F7 unpatched)**:
    1. **False-success bug in `src/usb-import:83-92` (`wait_for_attached`):**
       ```sh
       local local_busid="0-0"
       while [ ! -e "/sys/bus/usb/devices/$local_busid" ]; do
           sleep 0.2
           port_status=$(grep -- "^\\(hs\\|ss\\)\\? *$port" "$DEVPATH/status") || {
               local status="$?"
               if [ "$status" -gt 1 ]; then exit "$status"; fi
           }
           local_busid=${port_status##* }
       ```
       When `grep` exits `1` (the port line has not appeared yet in `$DEVPATH/status`), `port_status` is `""`, the `||` block does not exit (since `status == 1`), and **line 91 sets `local_busid=""`!** On the next loop iteration (line 85), `[ ! -e "/sys/bus/usb/devices/$local_busid" ]` tests `[ ! -e "/sys/bus/usb/devices/" ]` — which is **FALSE** because `/sys/bus/usb/devices/` is an existing directory! `wait_for_attached()` immediately breaks out of the loop after 0.2s and returns `0` ("attached") when the port was **missing**! *(Fix: `continue` inside the `||` block when `status -eq 1` or when `[ -z "$port_status" ]`!)*
    2. **Unpatched F7 (`src/usb-export:150-154`):** Line 153 still has a trailing `\`, passing `qubesdb-write /qubes-usb-devices ''` as arguments to `qubesdb-rm` instead of triggering the detach watch in `dom0`.

---

### 8. `qubes-app-linux-split-gpg` (`6707eea`), `qubes-app-linux-split-gpg2` (`dcb9db5`), `qubes-app-linux-gpg-sign` (`af069f3`)

- **split-gpg-F1 (`src/multiplex.c:91-92` — `(&untrusted_hdr) + total_read_len` `struct header *` 8x scaling stack buffer overflow):**
  - **Verdict:** **`CONFIRMED-IN-THREAT-MODEL` (QSB-grade `MEDIUM`)**. Genuine cross-VM untrusted-client -> GPG-vault C stack buffer overflow (`WRITE` up to `+56` bytes past 8-byte `untrusted_hdr` on segmented 8-byte multiplex header, plus uninitialized header length/fd fields). Aborts via `__read_chk` under `_FORTIFY_SOURCE` on Fedora; corrupts stack state and desynchronizes stream on unfortified/Debian builds.
  - **Patch Quality:** **`PARTIAL`**:
    1. `read_all()` in `src/multiplex.c` cleanly closes the stack overflow and short-read/EINTR handling on multiplex frames.
    2. `src/gpg-server.c:38` (`len = read(0, &untrusted_hdr, sizeof(untrusted_hdr));`) still reads the 1028-byte command header in a single unlooped `read()`, failing if qrexec/vchan segments the 1028-byte initial packet or hits `EINTR`.
    3. `src/multiplex.c:208, 233, 247, 255` (`process_out`) still writes 8-byte headers and up to 4096-byte payloads to `fd_output` using unlooped `write()` calls without handling partial writes or `EINTR`.
- **split-gpg-F2 (`src/gpg-common.h:209`, `src/gpg-common.c:434-444`, `gpg-client-wrapper:275` — `--trusted-key` & `--trust-model tofu` persistent vault trust poisoning):**
  - **Verdict:** **`CONFIRMED-IN-THREAT-MODEL` (QSB-grade `MEDIUM`)**. Verified genuine cross-client vault `trustdb.gpg` poisoning: any single permitted client VM running `qubes-gpg-client --trusted-key <keyid> -k` permanently elevates `<keyid>` to `TRUST_ULTIMATE` in the vault's shared `trustdb.gpg` for all other client VMs.
  - **Patch Quality:** **`PARTIAL` (Remaining persistent `trustdb.gpg` mutation proven live on GnuPG 2.4.4!)**:
    - Removing `opt_trusted_key` and blocking `--trust-model tofu` / `tofu+pgp` stops `TRUST_ULTIMATE` injection and `tofu.db` creation.
    - **Remaining bypass verified with GnuPG 2.4.4 on `<redacted-ip>`:** `allowed_trust_models[]` (`src/gpg-common.c:437`) still permits `"always"`, `"pgp"`, `"classic"`, `"direct"`, `"auto"`. While `always` and `direct` are per-invocation only, **running `gpg --batch --trust-model classic -k` (or `pgp`) permanently overwrites the stored trust-model byte inside the backend's `trustdb.gpg`!** Every subsequent client invocation that omits `--trust-model` (defaulting to `auto`) inherits `classic` instead of `pgp` (`[GNUPG:] TRUST_UNDEFINED 0 classic`), silently downgrading OpenPGP trust-signature (`tsign` domain/regex/depth) semantics across all clients sharing that vault!
    - *Recommended fix:* Pass `--no-auto-check-trustdb` from `gpg-server` when `--trust-model` is specified, or restrict client `--trust-model` to per-invocation models (`always`, `direct`, `auto`) unless matching the vault's configured model.
- **split-gpg2-F3 (`estream_unescape` `char[1:3]`), F4 (`check_curve_flags` before `nocomp`), F5 (`await client_writer.drain()`), F6 (`self.closed` halting pipelined commands after `Filtered`):**
  - **Verdicts:** All four cross the untrusted-client -> vault `split-gpg2` Assuan filter boundary (`CONFIRMED-IN-THREAT-MODEL`, `LOW` hardening/DoS/UI-integrity issues).
  - **Patch Quality:** All four are **`COMPLETE`**.
- **split-gpg2-F7 (`SETKEYDESC` `truncate_escaped` on UTF-8 boundary):**
  - **Verdict:** `DOWNGRADE` -> `CONFIRMED-DEFENSE-IN-DEPTH` (`LOW` usability bug on long vault keyring UIDs; previously failed closed via `AssertionError`).
  - **Patch Quality:** **`COMPLETE`** (verified `percent_plus_escape(b'...') == b'...'` is 3 bytes, UTF-8 continuation bytes `0x80..0xbf` are backed up cleanly without splitting multi-byte sequences, and full primary/subkey fingerprints are preserved).
- **gpg-sign-F8 (`qubes-gpg-signer.c:94-104` — Reject `a-f` lowercase hex fingerprints):**
  - **Verdict:** `CONFIRMED-IN-THREAT-MODEL` (`LOW` policy-canonicalization mismatch when an admin writes a case-specific `deny` rule for `+FINGERPRINT` in `dom0`).
  - **Patch Quality:** **`COMPLETE`**.

---

## Section 3: Missed C Memory-Safety & Cross-VM Boundary Audit (`qrexec`, `qubesdb`, `vchan-socket-proxy`)

All C translation units in `qubes-core-qrexec` (`daemon/`, `agent/`, `libqrexec/`), `qubes-core-qubesdb` (`daemon/`, `client/`, `python/`), `qubes-core-vchan-xen` (`vchan/`), and `qubes-vmm-xen-stubdom-linux` (`helpers/vchan-socket-proxy.c`, `helpers/add-fd.c`) were audited for missed `HIGH`/`CRITICAL` memory corruption or cross-VM boundary flaws.

**Headline Conclusion:** **No missed CRITICAL or HIGH guest->dom0 code-execution vulnerability exists** in the audited C boundary code (`qrexec-daemon`'s `sanitize_message_from_agent`, `validate_request_id`, `libqrexec/remote.c`, `libqrexec/buffer.c` `BUFFER_LIMIT` + `__builtin_add_overflow`, and `libqrexec/toml.c` are memory-safe on untrusted inputs). However, **one missed MEDIUM cross-VM guest->dom0 memory-exhaustion bug** and **five concrete LOW/defense-in-depth C memory/state defects** were identified:

### 1. [MISSED — MEDIUM, Cross-VM Guest -> dom0 DoS] Unbounded `dom0` Heap Exhaustion in `qubesdb-daemon` via Guest `QDB_CMD_WRITE`
- **Location:** `qubes-core-qubesdb/daemon/db-cmds.c:734-737` -> `handle_write()` (`:397-441`) -> `qubesdb_write()` / `qubesdb_insert()` (`daemon/db-core.c:92-161`).
- **Reachability:** Untrusted guest VM (`AppVM` / `NetVM` / `USBVM`) -> per-VM `qubesdb-daemon <domid> <vmname>` running as root in **`dom0`** over Xen vchan port `111`.
- **Root Cause:** `verify_hdr(&untrusted_hdr, 1)` (`db-cmds.c:107-109`) permits the untrusted guest vchan peer to send `QDB_CMD_WRITE` for any valid 63-byte path (`/[a-zA-Z0-9_/.:@-]{1,62}`) with up to `3071` bytes of payload (`QDB_MAX_DATA - 1`). Neither `struct qubesdb` (`qubesdb_internal.h:53-60`) nor `qubesdb_insert()` enforces **any limit on total entry count or aggregate heap bytes**!
- **Impact:** A compromised guest VM can continuously insert unique 63-byte keys with 3 KB values over vchan into its `dom0` `qubesdb-daemon`, growing `dom0` heap memory without bound at vchan ring speed (hundreds of MiB to GiBs) until `dom0` exhausts RAM or triggers the `dom0` kernel OOM killer (unless externally capped by systemd `MemoryMax=`). *(Completely missed by both `reports/phase1/qubesdb.md` and `06-MEDIUM-qubesdb...md`.)*
- **Recommended Fix:** Enforce a hard maximum entry count (e.g., `QDB_MAX_ENTRIES = 4096`) or total byte quota (e.g., `4 MiB`) in `qubesdb_insert()` / `qubesdb_write()`, especially for writes arriving from `client == NULL` (vchan).

### 2. [MISSED — LOW, C Pointer Hygiene] Uninitialized / Stale `*policy_source` Out-Parameter in `qrexec-daemon` `parse_policy_response()`
- **Location:** `qubes-core-qrexec/daemon/qrexec-daemon.c:898` and `:1094-1168`.
- **Root Cause:** Line 898 resets `*user = *target_uuid = *target = *requested_target = *service_name = NULL;`, **forgetting `*policy_source = NULL;`**. If `qrexec-policy-daemon` returns a malformed response after setting `policy_source=...` (`:974`) and `connect_daemon_socket()` falls through to the `qrexec-policy-exec` fallback (`:1109-1167`), `*policy_source` retains the stale heap pointer from the rejected response (either injecting a stale `policy_source` into the fallback decision or falsely rejecting a valid fallback response that also sets `policy_source=` at `:972`).

### 3. [MISSED — LOW, Cross-VM Guest -> dom0 UI/Process Blocking] Synchronous `system()` GUI Dialog in Root `dom0` `qrexec-daemon` on Guest `MSG_HELLO`
- **Location:** `qubes-core-qrexec/daemon/qrexec-daemon.c:212-233, 258-264` (`incompatible_protocol_error_message()`).
- **Root Cause:** When an untrusted guest sends `MSG_HELLO` with `info.version = 1` (`< QREXEC_AGENT_MIN_VERSION`), root-running `qrexec-daemon` in `dom0` executes `system("kdialog/zenity ...")` synchronously, blocking `qrexec-daemon` until the dialog is closed and letting a malicious guest spam modal `dom0` desktop dialogs across reboots (`domain_name` is safe from shell injection only when `qubesd` constrains VM names; replace `system()` with `fork()`/`execve()` + rate-limiting or desktop notifications).

### 4. [MISSED — LOW, C Memory Safety in Unpatched `qubesdb` Client & Daemon Buffer]
- **Locations:**
  - `qubes-core-qubesdb/client/qdb-client.c:410, 591`: `malloc(hdr.data_len + 1)` performs unchecked 32-bit `uint32_t` addition (`0xffffffffu + 1 == 0` -> 0-byte heap buffer followed by `read()` heap overflow if a client ever connects to an untrusted socket endpoint).
  - `qubes-core-qubesdb/daemon/buffer.c:63-69` & `db-cmds.c:197, 218`: `size + b->data_offset + b->data_count` uses signed `int` arithmetic without overflow checks, and callers ignore `buffer_append(...) == 0` on OOM, silently dropping frame bytes mid-stream.
  - `qubes-core-vchan-xen/vchan/io.c:175-179`: `xs_dir_path = strdup(ctrl->xs_path); last_slash = strrchr(xs_dir_path, '/');` dereferences `NULL` on `strdup` OOM inside `libvchan_wait()`.

### 5. [MISSED — LOW, C Buffer/FD Hygiene in `stubdom` Helpers]
- **Locations:**
  - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:417-431` (stale `inbuf[0..insiz)` leaked across `--reconnect-marker` sessions), `:365, 426, 612` (double `close()` when `input_fd == output_fd`), `:341, 346, 350` (runtime FDs unchecked against `FD_SETSIZE`).
  - `qubes-vmm-xen-stubdom-linux/helpers/add-fd.c:40`: `strncpy(addr.sun_path, argv[1], sizeof(addr.sun_path))` leaves `addr.sun_path` non-NUL-terminated when `strlen(argv[1]) >= sizeof(addr.sun_path)`.
