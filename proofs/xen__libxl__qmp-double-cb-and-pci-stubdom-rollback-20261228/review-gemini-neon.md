# Independent Cross-Family Code & Removal-Only Shape Review: W10-3-02 & W10-3-01 (Upstream Xen `libxl`)

- **Reviewer model**: `ai-gateway/gemini/gemini-4-neon` (cross-family against Claude Sonnet 5.5 writer)
- **Date**: 2026-12-28
- **Scope**: Strict read-only code review, independent isolated sanitizer verification, `style-check` audit, and five-question removal-only shape review of both patches in `/work/` against `/work/w10/triage-w10-3.json`, `/root/.omo/agent/skills/qubes-code-quality/SKILL.md`, `/root/.omo/agent/skills/qubes-code-quality/references/repos/xen.md`, and `tools/libs/light/CODING_STYLE`.
- **Overall Verdict**: **`SHIP`** (`W10-3-02`: `ship`; `W10-3-01`: `ship`).

No repository file, ref, index, or working tree inside `/work/` was modified; all apply checks, builds, and sanitizer runs were executed in an isolated scratch directory (`/tmp/rev-w10-3-neon-iso`, removed after verification).

---

## 1. Metadata, Identity, Trailers, Tree Hashes & Zero-Fuzz Apply Verification

### 1.1 Exact Revisions, Tree Hashes & Patch Checksums

| Tree | Role / Branch | Commit SHA | `HEAD^{tree}` | Parent SHA |
|---|---|---|---|---|
| `xen-staging` | Base (`staging`) | `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` | `f54854de970af2109162b5982bdf8193febff55a` | -- |
| `xen-staging` | W10-3-02 (`w10-3-02-qmp-single-callback`) | `02d47d1aee3631349f1bed8ae0e7df4a80c0fda8` | `5fec872c1cd13b52fe5ef1ac912be897ea4c6714` | `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` |
| `xen-staging` | W10-3-01 (`w10-3-01-v2`) | `ed29a82d35d6ff9ca0d1d1610cb4e9f9515d74aa` | `99c7b8cf4b8cbdbc7144ebc3670cae391fa30ecd` | `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` |
| `xen-staging` | Combined test (`w10-3-ab`) | `85b02087ea0dde81da96c057b08f4a216db918ba` | `20681eeb480e609d31672cdfe53f35623caab0b6` | `dc39c9ca8241b427bb7c42024af0600e5b025638` (same tree `5fec872c1cd1` & message as `02d47d1aee36`) |
| `xen-4.19.6-qubes` | Base | `ef003c89764b79e83dd85dc6e383e3c077a75bc5` | `a5990739cde88b65a2ed4cb8177a464a21b4ec83` | -- |
| `xen-4.19.6-qubes` | W10-3-02 (`w10-3-02-qmp-single-callback`) | `10eda3da6ae08426b5177d747a4b3bb516e4453b` | `d786267a16282bd4707abe9bbbb86338ee9f18aa` | `ef003c89764b79e83dd85dc6e383e3c077a75bc5` |
| `xen-4.19.6-qubes` | W10-3-01 (`w10-3-01-v2`) | `583f2063dc789191d6a84ca2fe21cb94bcba6a89` | `6f3323aefae1706594901f7f1d8480435fa7ccaa` | `ef003c89764b79e83dd85dc6e383e3c077a75bc5` |
| `xen-4.19.6-qubes` | Combined test (`w10-3-ab`) | `22181e7e2ee2b5cd50303cf8efc7776c35b89831` | `94e916734f4b33196d6475e77f21e456c3c4f9f1` | `10eda3da6ae08426b5177d747a4b3bb516e4453b` |

Verified SHA-256 checksums of all four exported patch files (canonical and `qubes-4.19.6` diffs are byte-identical in message and hunks, differing only in commit SHA, blob index hashes, and hunk line numbers):

- `patches/W10-3-02/0001-libxl-don-t-call-the-libxl__ev_qmp-callback-twice.patch`: `63087491d09f1779072ab54498c5b4154944d00a7884f4956e08ae3c5a7852e4`
- `patches/W10-3-01/0001-libxl-revoke-stubdomain-access-when-a-PCI-add-fails.patch`: `7504f6b4333a0db3e21cbcdd2aee9cd631f33e6c1d765ad8b983acbd8c8f005a`
- `patches/qubes-4.19.6/W10-3-02/0001-libxl-don-t-call-the-libxl__ev_qmp-callback-twice.patch`: `033d25e082d8b7c563a3224e19bd9966a7ad2d0fe6ee5466fd03dc0378d3e69f`
- `patches/qubes-4.19.6/W10-3-01/0001-libxl-revoke-stubdomain-access-when-a-PCI-add-fails.patch`: `56c2f13bba76588ba9cf113ee0ae51fffb09eb1e7f397ca796b075caf7ef5470`

### 1.2 Upstream Xen RFC Trailer, Identity & Style Compliance

- **`Signed-off-by:` lines**: **0** across all four patch files and all branch commits (complies with C7.1 / Xen `AGENTS.md`: AI agents must not add `Signed-off-by:`; send as `[RFC PATCH]` without `Signed-off-by:` or let the human sender certify).
- **`Co-authored-by:` lines**: **0** across all four patch files and all branch commits (complies with C5.3).
- **Author and Committer**: exact `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` on every commit in both repositories.
- **Xen commit style**:
  - `W10-3-02`: subject `libxl: don't call the libxl__ev_qmp callback twice` (50 chars, `libxl:` prefix, imperative, no trailing period), body max line length 71 chars (<= 75), `Fixes: a40e753fa1fe ("libxl_qmp: Implementation of libxl__ev_qmp_*")`. (Note: local checkouts in `repo-staging/` and `/srv/qubes-lab/exp-u4/` are shallow and do not hold pre-2026 commit objects, so `a40e753fa1fe` and body citation `0f4fd6b6d805` were not re-queried via `git show` in this session.)
  - `W10-3-01`: subject `libxl: revoke stubdomain access when a PCI add fails` (52 chars, `libxl:` prefix, imperative, no trailing period), body max line length 72 chars (<= 75), no `Fixes:` tag (defensible since stubdomain PCI add without rollback dates back to 2009 and changed shape repeatedly).
  - Neither commit message contains AI tool justifications or security/reproducer prose inappropriate for Xen commit logs.
- **Code formatting (`tools/libs/light/CODING_STYLE`)**:
  - `W10-3-02`: 8 added lines, 1 deleted line; max added line width **74 cols** (<= 75); 0 tabs; 0 `//` comments; 0 trailing whitespace.
  - `W10-3-01`: 46 added lines, 3 deleted lines; max added line width **74 cols** (<= 75); 0 tabs; 0 `//` comments; 0 trailing whitespace.
- **`scripts/get_maintainer.pl` recipients** (verified on `tools/libs/light/{libxl_qmp.c,libxl_pci.c,libxl_internal.h}`): `Anthony PERARD <anthony.perard@vates.tech>`, `Juergen Gross <jgross@suse.com>`, `xen-devel@lists.xenproject.org`.

### 1.3 Clean Zero-Fuzz Application (`git apply --check` & `patch -p1 --fuzz=0`)

Note: `git apply` has no `--fuzz` option because it enforces strict zero-fuzz context matching by default; both `git apply --check --whitespace=error` and GNU `patch -p1 --fuzz=0` were executed on clean `git archive` extracts of both base SHAs:

| Target Tree | Base SHA | Patch(es) | `git apply --check --whitespace=error` | `patch -p1 --fuzz=0` | Offsets / Fuzz |
|---|---|---|---|---|---|
| `xen-staging` | `fd1959f8f6f5` | Canonical A | PASS (`rc=0`) | PASS (`rc=0`) | 0 offsets / 0 fuzz |
| `xen-staging` | `fd1959f8f6f5` | Canonical B | PASS (`rc=0`) | PASS (`rc=0`) | 0 offsets / 0 fuzz |
| `xen-staging` | `fd1959f8f6f5` | Canonical A + B | PASS (`rc=0`) | PASS (`rc=0`) | 0 offsets / 0 fuzz |
| `xen-staging` | `fd1959f8f6f5` | Canonical B + A | PASS (`rc=0`) | PASS (`rc=0`) | 0 offsets / 0 fuzz |
| `xen-4.19.6-qubes` | `ef003c89764b` | Canonical A | PASS (`rc=0`) | PASS (`rc=0`) | line offsets only (-2, -53) / 0 fuzz |
| `xen-4.19.6-qubes` | `ef003c89764b` | Canonical B | PASS (`rc=0`) | PASS (`rc=0`) | line offsets only (+78..+189) / 0 fuzz |
| `xen-4.19.6-qubes` | `ef003c89764b` | Canonical A + B | PASS (`rc=0`) | PASS (`rc=0`) | line offsets only / 0 fuzz |
| `xen-4.19.6-qubes` | `ef003c89764b` | Canonical B + A | PASS (`rc=0`) | PASS (`rc=0`) | line offsets only / 0 fuzz |
| `xen-4.19.6-qubes` | `ef003c89764b` | `qubes-4.19.6` A / B / A+B | PASS (`rc=0`) | PASS (`rc=0`) | 0 offsets / 0 fuzz |

---

## 2. Independent Code Review & Edge-Case Audit

### 2.1 W10-3-02 (`tools/libs/light/libxl_qmp.c`, `tools/libs/light/libxl_internal.h`)

- **Root cause verified**: In `qmp_ev_handle_message()` (`libxl_qmp.c:1824-1835` staging / `1771-1782` qubes), receiving a reply or command error transitions `ev->state` from `qmp_state_waiting_reply` to `qmp_state_connected` (keeping `ev->efd` armed for `POLLIN` in `qmp_ev_ensure_reading_writing()`), calls `ev->callback(egc, ev, response, rc)`, and returns `1` so `qmp_ev_callback_readable()` and `qmp_ev_fd_callback()` return immediately. If the caller leaves `ev` parked in `qmp_state_connected` across event-loop turns (`pci_add_qmp_device_add_cb()` while waiting on `&pas->timeout_retries`, and on `xen-staging` `cdrom_insert_stubdom_ejected()` and `cdrom_insert_stubdom_parse_fdset()` in `libxl_disk.c`), any subsequent `POLLHUP|POLLERR`, EOF (`r == 0`), socket error, JSON parse error, RX buffer overflow, or unexpected message enters `qmp_ev_fd_callback()` `error:`, disposes `ev`, and previously called `ev->callback(egc, ev, NULL, rc)` a second time, violating the documented single-callback contract in `libxl_internal.h:484`.
- **Fix correctness**: Sampling `connected = ev->state == qmp_state_connected;` right before `libxl__ev_qmp_dispose(gc, ev);` and guarding `ev->callback(egc, ev, NULL, rc);` with `if (!connected)` handles all six states of `libxl__qmp_state`:
  - Pending-command states (`connecting`, `capability_negotiation`, `waiting_reply`) still dispose `ev` and invoke `ev->callback` exactly once with the error code.
  - `qmp_state_connected` (no command pending) still runs `libxl__ev_qmp_dispose(gc, ev)` to deregister `ev->efd`, close `ev->cfd`, release `ev->lock` (`qmp-socket-lock`), and reset `ev` to `qmp_state_disconnected` (`Idle`) while preserving caller-owned fields (`ao`, `domid`, `callback`, `payload_fd`), without re-invoking `ev->callback`. The next `libxl__ev_qmp_send()` reconnects cleanly via `if (ev->state == qmp_state_disconnected) qmp_ev_connect()`.
  - Keeping `POLLIN` armed while `Connected` (rather than deregistering `ev->efd` on entering `Connected`) preserves draining of asynchronous QMP `EVENT` frames and prompt release of `qmp-socket-lock` on peer disconnect.
- **Caller audit across `tools/libs/light/`**: Verified every `libxl__ev_qmp_send()` and `libxl__qmp_ev_qemu_compare_version()` call site on both trees (`libxl_disk.c`, `libxl_dm.c`, `libxl_dom_save.c`, `libxl_dom_suspend.c`, `libxl_domain.c`, `libxl_pci.c`, `libxl_qmp.c`, `libxl_usb.c`). No caller expects an error callback while `Connected`. Every `libxl__qmp_ev_qemu_compare_version()` call (`libxl_disk.c:1095, 1486`, `libxl_qmp.c:1128` staging) runs synchronously inside a callback immediately following a QMP response while `ev->state == qmp_state_connected` (never after yielding to the event loop without a fresh `_send()`). In `xen-staging` `libxl_disk.c`, `cdrom_insert_stubdom_ejected()` and `cdrom_insert_stubdom_parse_fdset()` both reconnect on their next `libxl__ev_qmp_send("query-fdsets")` (re-reading `qemu_version` before `cdrom_insert_addfd_cb()` compares it) or idempotently dispose `cis->qmp` in `cdrom_insert_done()`.

### 2.2 W10-3-01 (`tools/libs/light/libxl_pci.c`)

- **Root cause verified**: For an HVM guest with a PV stubdomain, `libxl__device_pci_add()` runs `do_pci_add(egc, stubdomid, pas)` first, which grants BAR `ioport`/`iomem` and `pirq`/`irq` permissions to `stubdomid` in `pci_add_dm_done()` and registers the device in `stubdomid`'s PCI backend via `libxl__device_pci_add_xenstore()`. Any later failure (`libxl__device_pci_add_xenstore()` backend wait timeout, `device_pci_add_stubdom_wait()` timeout, QMP `device_add` / `query-pci` failure, or `xc_assign_device()` failure) went to `device_pci_add_done()`, which deleted only `/libxl/pci/<bdf>/domid` and leaked `stubdomid`'s hypervisor hardware permissions and backend entry.
- **Fix correctness**:
  - Recording `pas->stubdomid = stubdomid`, `libxl_device_pci_copy(CTX, &pas->stubdom_pci, &pas->pci)`, and `pas->stubdom_pci.vfunc_mask = 0` at entry to `device_pci_add_stubdom_wait()` captures the exact single function added to `stubdomid` even when `rc != 0` (partial grants before `libxl__device_pci_add_xenstore()` failed) and before `device_pci_add_stubdom_done()` mutates `pas->pci.func`/`vdevfn`/`vfunc_mask` for `LIBXL_PCI_FUNC_ALL`.
  - In `device_pci_add_done()`, `if (rc && pas->stubdomid)` clears `pas->stubdomid = 0` before invoking `libxl__device_pci_remove_common(egc, stubdomid, &pas->stubdom_pci, true, stubdom_aodev)` (preventing recursion), stashes original `rc` in `aodev->rc`, and re-enters `device_pci_add_done()` via `device_pci_add_stubdom_removed()` to report the original `rc` regardless of rollback outcome.
  - Because `force == true`, even on the primary W10-3-01 attack path where `libxl__device_pci_add_xenstore()` failed before writing `dev-N` into xenstore (`do_pci_remove()` sees `!attached` and passes `ERROR_INVAL` to `pci_remove_detached()`), `if (rc && !prs->force) goto out;` does NOT trigger, so `pci_remove_detached()` still revokes all BAR `ioport`, `iomem`, and `pirq`/`irq` permissions on `stubdomid`, resets the device, skips `xc_deassign_device` (`isstubdom == true`), and does not recurse (`libxl_get_stubdom_id(CTX, stubdomid) == 0`).
  - **Memory lifetime & initialization**: `pas` is zero-allocated with `GCNEW(pas)`. Verified in generated `_libxl_types.c` that `libxl_device_pci_dispose()` performs `free(p->name); memset(p, 0, sizeof(*p));`, which is a safe no-op when `device_pci_add_stubdom_wait()` never ran (`pas->stubdom_pci.name == NULL`). `libxl_device_pci_copy()` copies every field identically to existing `GCNEW`-backed copies at `libxl_pci.c:1558, 2220`. `libxl__device_pci_remove_common()` allocates `prs` on `aodev->ao`'s gc (`STATE_AO_GC(aodev->ao)`), not `egc->gc`.
  - **Qubes 4.19.6 coldplug compatibility**: Checked `xen-4.19.6-qubes` `libxl_pci.c:1723-1728, 1748`. When `starting == true` on an HVM guest with a stubdomain, Qubes skips `do_pci_add(egc, stubdomid, pas)` and jumps directly to `device_pci_add_stubdom_done(egc, pas, 0)`, leaving `pas->stubdomid == 0` so coldplug failure cannot wrongly undo step 1's stubdomain attachment. When `starting == false` (live `qvm-pci attach`), `device_pci_add_stubdom_wait()` runs and sets `pas->stubdomid`, enabling rollback on failure.
  - **Named PCI device check**: `name2bdf()` resolves `pci->name` via `/libxl/pci/<bdf>/name`, which remains intact during rollback (`pci_info_xs_remove(..., "domid")` only removes `domid`).
  - **Scope transparency**: Commit message explicitly states guest-side permissions on late failure are unchanged; pre-existing defects in touched functions (`libxl_fork.c:692` NULL `ao` UBSan, unconditional `pci_info_xs_remove` on early failure, Qubes `allow_interrupt_control` sysfs attribute) are appropriately kept out of this minimal patch.

---

## 3. Independent Compilation & Isolated ASan/UBSan Harness Verification

All builds and runs below were performed independently from clean `git archive` extracts of `xen-staging` (`fd1959f8f6f5`) and `xen-4.19.6-qubes` (`ef003c89764b`) in `/tmp/rev-w10-3-neon-iso`, applying the canonical patches (`patches/W10-3-02/...`, `patches/W10-3-01/...`) via `git apply --whitespace=error`, with an isolated copy of the harness redirecting `H_WORK_ROOT`/`H_SANDBOX_ROOT` into `/tmp/rev-w10-3-neon-iso/sandbox`.

### 3.1 Compiler Checks (`-Wall -Werror -Wshadow`, `debug=n/y`, `-Wextra` Delta)

- **Harness compilation**: every harness object (`h_time`, `h_osevent`, `h_loop`, `h_xc`, `h_xs`, `h_sys`, `h_qmp`, `h_main`, `stubs-{staging,qubes}`) compiled cleanly with **0 warnings / 0 errors** under `gcc -g -O1 -std=gnu99 -D_GNU_SOURCE -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer`.
- **`libxenlight.a` compilation** (real tree sources, both `debug=n` and `debug=y`, tree flags including `-Wall -Werror -Wshadow`): **PASS** for all variants on both trees; distinct `libxl_qmp.o` / `libxl_pci.o` MD5 hashes confirmed across `base`, `fixA`, `fixB`, `fixAB`.
- **`-Wextra` warning count delta vs unpatched base (gcc)**:
  - `xen-staging`: `libxl_qmp.c` `11 -> 11` (**delta 0**); `libxl_pci.c` `21 -> 21` (**delta 0**).
  - `xen-4.19.6-qubes`: `libxl_qmp.c` `11 -> 11` (**delta 0**); `libxl_pci.c` `23 -> 23` (**delta 0**).

### 3.2 Independent 26-Scenario Sanitizer Matrix (208 Runs Across Both Trees)

In addition to all 23 scenarios in `tests/harness/h_main.c`, three independent scenarios were added in the isolated copy:
- `stubdom-leak-xs-add-fails-not-attached`: exercises the exact primary `W10-3-01` attack path from `triage-w10-3.json` (compromised S1 already holds P1 and moves `backend/pci/6/0/state` to `5` before `libxl_device_pci_add`, causing `libxl__device_pci_add_xenstore()` to fail in `libxl__wait_for_backend()` before writing `dev-1`, so `do_pci_remove` sees `!attached`).
- `stubdom-attach-then-detach-regression` (+ `-empty-stub`): runs normal `libxl_device_pci_add` followed by `libxl_device_pci_destroy` on H1+S1, verifying normal attach and detach succeed cleanly with both H1 and S1 permissions and xenstore fully restored.

Results were **identical on `xen-staging` (`fd1959f8f6f5`) and `xen-4.19.6-qubes` (`ef003c89764b`)**:

| Scenario | `base` | `fixA` | `fixB` | `fixAB` | Observed Pre-Fix (`base`) Failure |
|---|---:|---:|---:|---:|---|
| `qmp-once-after-eof` | FAIL | PASS | FAIL | PASS | `phase1_cb_count 2` (`rc0=0`, `rc1=-26`) on EOF while `Connected` |
| `qmp-multi-command-reuse` | PASS | PASS | PASS | PASS | ok (regression: 3 cmds, 1 accept, 3 callbacks) |
| `qmp-error-while-pending` | PASS | PASS | PASS | PASS | ok (regression: single error callback when pending) |
| `qmp-error-reply-then-garbage` | FAIL | PASS | FAIL | PASS | `cb_count 2` on malformed JSON while `Connected` |
| `pci-add-device-add-error-then-eof` | FAIL | PASS | FAIL | PASS | `etimes` self-loop (`step=14`) + ASan `heap-use-after-free` (`libxl_event.c:1534`) |
| `pci-add-device-add-error-then-eof-eof1500` | FAIL | PASS | FAIL | PASS | ASan `heap-use-after-free` (`libxl_event.c:1534`) |
| `pci-add-device-add-error-then-eof-empty-stub` | FAIL | PASS | FAIL | PASS | ASan `heap-use-after-free` (`libxl_event.c:1534`) |
| `pci-add-device-add-eof-and-fail` | FAIL | FAIL | FAIL | PASS | ASan `heap-use-after-free` (`fixA` alone leaks S1 perms) |
| `pci-add-device-add-eof-and-fail-empty-stub` | FAIL | FAIL | FAIL | PASS | ASan `heap-use-after-free` (`fixA` alone leaks S1 perms) |
| `stubdom-leak-guest-stage-fails` | FAIL | FAIL | PASS | PASS | S1 leaked P2 IOMEM/IOPORT/IRQ grants & `dev-1` |
| `stubdom-leak-guest-stage-fails-empty-stub` | FAIL | FAIL | PASS | PASS | S1 leaked P2 IOMEM/IOPORT/IRQ grants & backend |
| `stubdom-leak-multifunction-guest-stage-fails` | FAIL | FAIL | PASS | PASS | S1 leaked multifunction func-0 grants & `dev-1` |
| `stubdom-leak-multifunction-guest-stage-fails-empty-stub` | FAIL | FAIL | PASS | PASS | S1 leaked multifunction func-0 grants & backend |
| `stubdom-leak-wait-timeout` | FAIL | FAIL | PASS | PASS | S1 leaked P2 grants after 60s backend wait timeout |
| `stubdom-leak-wait-timeout-empty-stub` | FAIL | FAIL | PASS | PASS | S1 leaked P2 grants after 60s backend wait timeout |
| `stubdom-leak-xs-add-fails-not-attached` *(new)* | FAIL | FAIL | PASS | PASS | S1 leaked P2 grants when `xs_add` failed before export |
| `stubdom-add-success-regression` | PASS | PASS | PASS | PASS | ok (normal attach regression) |
| `stubdom-add-success-regression-empty-stub` | PASS | PASS | PASS | PASS | ok (normal attach regression) |
| `stubdom-add-success-multifunction-regression` | PASS | PASS | PASS | PASS | ok (multifunction attach regression) |
| `stubdom-add-success-multifunction-regression-empty-stub` | PASS | PASS | PASS | PASS | ok (multifunction attach regression) |
| `stubdom-attach-then-detach-regression` *(new)* | PASS | PASS | PASS | PASS | ok (`add_rc 0`, `rem_rc 0`, `s1_restored 1`, `h1_restored 1`) |
| `stubdom-attach-then-detach-regression-empty-stub` *(new)* | PASS | PASS | PASS | PASS | ok (`add_rc 0`, `rem_rc 0`, `s1_restored 1`, `h1_restored 1`) |
| `stubdom-early-failure-untouched` | PASS | PASS | PASS | PASS | ok (`s1_xc_calls 0`) |
| `stubdom-early-failure-untouched-empty-stub` | PASS | PASS | PASS | PASS | ok (`s1_xc_calls 0`) |
| `stubdom-guest-assign-fails` | FAIL | FAIL | PASS | PASS | S1 leaked P2 grants after `xc_assign_device` failure |
| `stubdom-guest-assign-fails-empty-stub` | FAIL | FAIL | PASS | PASS | S1 leaked P2 grants after `xc_assign_device` failure |
| **Total PASS** | **10/26** | **15/26** | **19/26** | **26/26** | **0 UBSan errors; 0 ASan errors on `fixA`/`fixAB`** |

### 3.3 Decisive Verbatim Evidence from Independent Runs

**`W10-3-02` (`pci-add-device-add-error-then-eof`, `xen-staging` base vs `fixA`)**:
```text
[base]
KEY etimes_violation_first after-fd@step=14: tqe_prev mismatch at idx=0 (self_loop=1)
libxl: error: libxl_pci.c:1163:pci_add_qmp_device_add_cb: Domain 5:Retrying PCI add 1
libxl: error: libxl_pci.c:1163:pci_add_qmp_device_add_cb: Domain 5:Retrying PCI add 2
==620815==ERROR: AddressSanitizer: heap-use-after-free on address 0x518000000360
READ of size 4 at 0x518000000360 thread T0
    #0 in libxl_osevent_occurred_timeout .../tools/libs/light/libxl_event.c:1534
SUMMARY: AddressSanitizer: heap-use-after-free .../libxl_event.c:1534 in libxl_osevent_occurred_timeout

[fixA]
KEY ao_done 1
KEY ao_rc 0
KEY qmp_accepts 2
KEY qmp_device_add_cmds 2
KEY qmp_query_pci_cmds 1
KEY etimes_violations 0
SCENARIO pci-add-device-add-error-then-eof: PASS
```
(Identical `self_loop=1` + ASan `heap-use-after-free` at `libxl_event.c:1534` on `xen-4.19.6-qubes` base, and `PASS` with `etimes_violations 0` on `qubes-fixA`.)

**`W10-3-02` single-callback & reuse (`qmp-once-after-eof`, `qmp-multi-command-reuse`)**:
- `base`: `phase1_cb_count 2` (`phase1_rc0 0`, `phase1_rc1 -26`, `total_cb_count 3`) -> `FAIL`.
- `fixA`: `phase1_cb_count 1` (`phase1_rc0 0`, `total_cb_count 2`, `qmp_accepts 2`) -> `PASS`; `qmp-multi-command-reuse`: `cb_count 3`, `qmp_accepts 1`, `qmp_query_version_cmds 3`, `etimes_violations 0` -> `PASS` on both trees.

**`W10-3-01` primary attack path (`stubdom-leak-xs-add-fails-not-attached`, `xen-4.19.6-qubes` base vs `fixB`)**:
```text
[base]
KEY s1_perms_match_before 0
KEY s1_before dom=6 iomem=[0xfd000..0xfd003] ioport=[0xd000..0xd01f] irq=[18] pirq=[18] assigned=[]
KEY s1_after dom=6 iomem=[0xfd000..0xfd003,0xfe000..0xfe00f] ioport=[0xd000..0xd01f,0xe000..0xe03f] irq=[17,18] pirq=[17,18] assigned=[]
KEY xs_num_devs 1
KEY xs_dev1 NULL
KEY xs_p2_domid NULL
SCENARIO stubdom-leak-xs-add-fails-not-attached: FAIL S1 leaked P2 permissions when xs_add failed before export

[fixB]
KEY s1_perms_match_before 1
KEY s1_after dom=6 iomem=[0xfd000..0xfd003] ioport=[0xd000..0xd01f] irq=[18] pirq=[18] assigned=[]
XC_LOG[5] dom=6 xc_domain_iomem_permission(mfn=0xfe000,nr=0x10,allow=0) allow=0 rc=0
XC_LOG[6] dom=6 xc_domain_ioport_permission(port=0xe000,nr=0x40,allow=0) allow=0 rc=0
XC_LOG[7] dom=6 xc_physdev_unmap_pirq(pirq=17) allow=0 rc=0
XC_LOG[8] dom=6 xc_domain_irq_permission(pirq=17,allow=0) allow=0 rc=0
SCENARIO stubdom-leak-xs-add-fails-not-attached: PASS
```

**`W10-3-01` normal attach + detach regression (`stubdom-attach-then-detach-regression`, `fixAB` on both trees)**:
- `add_rc 0`, `rem_rc 0`, `s1_restored 1`, `h1_restored 1`, `h1_still_assigned 0`, `xs_num_devs 1`, `xs_dev0 0000:04:00.0`, `xs_dev1 NULL`, `xs_p2_domid NULL`, `etimes_violations 0`, 19 balanced `XC_LOG` calls (grants on dom 6 + dom 5, `xc_assign_device`, then revokes + `xc_deassign_device` on dom 5, then revokes on dom 6) -> `PASS`.

---

## 4. Five-Question Removal-Only Shape Review (C5.5)

### Patch A (`W10-3-02`, `libxl_qmp.c` + `libxl_internal.h`) -- Verdict: `ship`

- Reviewed `HEAD^{tree}`: `5fec872c1cd13b52fe5ef1ac912be897ea4c6714` (`xen-staging`), `d786267a16282bd4707abe9bbbb86338ee9f18aa` (`xen-4.19.6-qubes`).
1. **Smallest change that fixes the symptom, and does the diff do only that?** Yes: 3 lines of C (`bool connected;`, `connected = ev->state == qmp_state_connected;` before `_dispose()`, `if (!connected)` guarding `ev->callback()`), one 72-column inline comment, and two lines documenting the `Connected` error transition in `libxl_internal.h` (`8 insertions(+), 1 deletion(-)`). `ev->state` must be sampled before `libxl__ev_qmp_dispose()` resets it to `qmp_state_disconnected`, and `_dispose()` must still run before `ev->callback()` so `ev` is `Idle` on callback entry.
2. **Owner of the state and every place in the diff computing/filtering/scheduling the same thing:** `qmp_ev_fd_callback()` (`tools/libs/light/libxl_qmp.c:1495-1503` staging / `1442-1450` qubes) owns turning QMP FD errors into user callbacks. No other place in the diff checks `qmp_state_connected` or duplicates callback gating; all `Connected` callers (`libxl_pci.c`, `libxl_disk.c`) are fixed at the single owner.
3. **Existing helper, constant, or fixture already doing part of it (and what was searched):** Grepped `tools/libs/light/` for `qmp_state_connected` and `libxl__ev_qmp`. No predicate helper exists; `libxl_qmp.c` tests `ev->state == qmp_state_connected` directly (lines `298, 1265, 1945, 1964`) and calls `libxl__ev_qmp_dispose(gc, ev)` directly, both reused here.
4. **Hunks, branches, or tests to delete:** None. Every line is needed, <= 74 columns, and non-redundant.
5. **Changes beyond the bug:** None. Pending-command (`Active`) paths, error logging, resource teardown, and state transitions are unchanged.

### Patch B (`W10-3-01`, `libxl_pci.c`) -- Verdict: `ship`

- Reviewed `HEAD^{tree}`: `99c7b8cf4b8cbdbc7144ebc3670cae391fa30ecd` (`xen-staging`), `6f3323aefae1706594901f7f1d8480435fa7ccaa` (`xen-4.19.6-qubes`).
1. **Smallest change that fixes the symptom, and does the diff do only that?** Yes (`46 insertions(+), 3 deletions(-)`). Exceeding the 30-line C3.1 heuristic is justified because `libxl__device_pci_remove_common()` is asynchronous and requires: `stubdomid`, `stubdom_pci` (single-function snapshot before `device_pci_add_stubdom_done()` mutates `pas->pci`), and `stubdom_aodev` in `pci_add_state` (7 lines); recording in `device_pci_add_stubdom_wait()` (9 lines); completion callback `device_pci_add_stubdom_removed()` (8 lines); rollback dispatch in `device_pci_add_done()` (18 lines); `libxl_device_pci_dispose(&pas->stubdom_pci)` (1 line); and moving the forward declaration of `libxl__device_pci_remove_common()` (3 added / 3 deleted). Factoring out a synchronous permission-revoker from `pci_remove_detached()` would churn more code and still fail to remove the stubdomain xenstore entry when connected.
2. **Owner of the state and every place in the diff computing/filtering/scheduling the same thing:** `pci_add_state` / `device_pci_add_done()` (`tools/libs/light/libxl_pci.c:1733-1749` staging / `1886-1902` qubes) owns the two-stage add rollback decision, and `libxl__device_pci_remove_common()` (`2206` / `2421`) owns per-domain PCI detachment. Zero BAR/IRQ/xenstore revocation logic is duplicated.
3. **Existing helper, constant, or fixture already doing part of it (and what was searched):** Grepped `tools/libs/light/libxl_pci.c` and `libxl_device.c` for `device_pci_remove`, `stubdom_aodev`, `libxl__prepare_ao_device`, and `libxl_device_pci_copy`. Patch B reuses `libxl__device_pci_remove_common(..., force=true, ...)`, `libxl__prepare_ao_device()`, `libxl_device_pci_copy()`, and `libxl_device_pci_dispose()` in the exact same pattern as `pci_remove_detached()` (`2162-2177` / `2378-2393`).
4. **Hunks, branches, or tests to delete:** None. Every struct field, copy/dispose line, callback, and moved prototype is necessary; omitting `pas->stubdom_pci` + `vfunc_mask = 0` would reintroduce the wrong-function rollback bug on `LIBXL_PCI_FUNC_ALL`.
5. **Changes beyond the bug:** Only moves the existing `static` forward declaration of `libxl__device_pci_remove_common()` upward (`1836 -> 1540` staging / `2025 -> 1687` qubes) to avoid a duplicate prototype. No unrelated formatting or behavior changes.

---

## 5. `style-check` Verification

Command: `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind commit-msg [--repo QubesOS/xen] <msg-file>` (run identically on both `xen-staging` and `xen-4.19.6-qubes`):

- **`W10-3-02`**: **`0 failures, 1 warnings`** (`rc=0`).
  - Only warning: `WARN issue-ref: 'Fixes: a40e753fa1fe': the builder's issue notifier counts only 'Fixes ' or 'Closes ' followed by a space`. This is a Qubes-builder false positive on Xen's mandatory upstream `Fixes: <12-char-sha> ("subject")` tag format (`docs/process/sending-patches.pandoc`), not a defect.
- **`W10-3-01`**: **`0 failures, 0 warnings`** (`rc=0`).

Also ran `style-check --kind shape --repo QubesOS/xen` on isolated clones:
- **`W10-3-02`**: **`0 failures, 0 warnings`** (`size: 9 changed non-test code lines`, trees `5fec872c1cd13b52fe5ef1ac912be897ea4c6714` / `d786267a16282bd4707abe9bbbb86338ee9f18aa`).
- **`W10-3-01`**: **`0 failures, 1 warnings`** (`WARN size: 49 changed non-test code lines`, justified in Section 4 above; trees `99c7b8cf4b8cbdbc7144ebc3670cae391fa30ecd` / `6f3323aefae1706594901f7f1d8480435fa7ccaa`).

---

## 6. Final Verdict & Remaining Upstream Gates

- **Code & Shape Review Verdict**: **`SHIP`** for both `W10-3-02` and `W10-3-01` at the exact `HEAD^{tree}` hashes recorded in Section 1.1.
- **Submission gates outside this code review** (per `triage-w10-3.json` and workspace rules):
  1. Live Qubes OS 4.3.2 / `xenlab` reproduction remains an open pre-filing gate before opening `QubesOS/qubes-issues` tickets or sending upstream Xen mail.
  2. Public/mailing-list cover prose must be written by `claude-sonnet-5-6` / `claude-sonnet-5-5`, and upstream Xen patches sent as `[RFC PATCH]` without `Signed-off-by:` (or signed off by the human sender).
