# qubes-vmm-xen release4.3: Xen hardening series, rebuilt

Repository `/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3`, branch `fix/xen-tcb-hardening`, rebuilt on `origin/release4.3` (9d37765, the shipped 4.19.6-6 packaging). The previous series (aca3554, 46f6576, 2511303, d635c94) is kept at `refs/backup/fix-xen-tcb-hardening-d635c94`.

**Evidence is build and test harness only.** Nothing in this repository can be booted live, so no change was tried on a running Qubes system.

How the evidence was produced (all on the lab host):

- **Patch application:** the package's own rpm `%prep` (`rpmbuild -bp`, which runs `%autosetup -p1`, i.e. `patch -p1 --fuzz=0` in xen.spec.in order) against xen-4.19.6.tar.gz (sha256 c95ead2c…16a9). This was done for origin/release4.3 and for every commit.
- **Builds:** for the same 14 trees, the hypervisor with the package `config`, plus tools/include, tools/libs, tools/console and tools/xl with `CONFIG_WERROR=y`.
- **Tests:** each test rebuilds the patched tree the same way, takes the real function or file from it, compiles it against small stubs and checks its behaviour.
  - Code from the tree is compiled with the package's own warning flags plus `-Werror` (Config.mk, tools/Rules.mk, xen/Makefile), so it cannot fail on a warning the package build does not enable.
  - Test drivers and stubs are compiled with `-Wall -Wextra -Werror`.
  - Both use `-fsanitize=address,undefined`, except the code-generation check in the last row.
- **Before/after:** "Before" runs a commit's tests against the patches of its parent commit, and "After" against the commit itself, both from clean worktrees.

## Results

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| 0301 (sub-page read-only MMIO) wrote allowed writes at offset 0 of the page. Fix: upstream 38d07809794e added as patch 0308 | tests/test_subpage_mmio_write.py::test_allowed_writes_land_at_their_offset | FAILED: the 4-byte write at 0x40 and the 8-byte write at 0x18 both landed at offset 0 (`page[0x000]: 11 22 33 44 55 66 77 88`) | PASSED (1 of 1) | logs/01-Backport-fix-for-the-sub-page-r-o-MMIO-write-offse.before.log, logs/01-Backport-fix-for-the-sub-page-r-o-MMIO-write-offse.after.log |
| 0602: on the client side, libxenvchan_close() unmaps the ring buffers with xengnttab_unmap() (gntshr/gnttab union mix-up) | tests/test_vchan.py::test_client_close_unmaps_buffers_with_gnttab (+ server control) | FAILED: client close called `xengntshr_unshare(gnttab-handle, read-buffer, 1)`; server control passed | PASSED (2 of 2) | logs/02-libvchan-unmap-client-ring-buffers-with-xengnttab_.before.log, logs/02-libvchan-unmap-client-ring-buffers-with-xengnttab_.after.log |
| 0606: libxl_dominfo_init() now runs before the first `goto out` | tests/test_device_remove.py::test_unparseable_backend_path_fails_the_removal_cleanly (+ dom0 control) | FAILED: `libxl_dominfo_dispose() called on a libxl_dominfo that was never initialised`, then abort (exit -6); control passed | PASSED (2 of 2) | logs/03-libxl-initialise-dominfo-before-the-first-exit-of-.before.log, logs/03-libxl-initialise-dominfo-before-the-first-exit-of-.after.log |
| 0606: a failed backend path lookup (NULL be_path) now fails the removal | tests/test_device_remove.py::test_failed_backend_path_lookup_fails_the_removal_cleanly | FAILED: AddressSanitizer `SEGV on unknown address 0x000000000000` in sscanf() | PASSED (3 of 3) | logs/04-libxl-fail-device-removal-when-the-backend-path-lo.before.log, logs/04-libxl-fail-device-removal-when-the-backend-path-lo.after.log |
| 0606: in a driver domain (xl devd, /libxl not readable, EACCES) the given backend_domid is used (k7-gemini finding, fixed) | tests/test_device_remove.py::test_driver_domain_removal_uses_the_given_backend_domid | FAILED: removal aborted with `done rc=-3` and the backend was never set to Closing | PASSED (4 of 4) | logs/05-libxl-use-the-given-backend_domid-when-libxl-canno.before.log, logs/05-libxl-use-the-given-backend_domid-when-libxl-canno.after.log |
| 1009: an escape character (xenconsole `--escape`, `xl console -e`) no longer turns ESC replacement off | tests/test_console_escape.py::test_xenconsole_esc_replacement[--escape], ::test_xl_console_passes_esc_replacement_setting[-e] (+ 4 default/-r controls) | FAILED: xenconsole printed `b'A\x1b[31mB\x1b]0;title\x07C\r\n'` (raw ESC); xl set `XEN_CONSOLE_REPLACE_ESCAPE=0`; the 4 controls passed | PASSED (6 of 6) | logs/06-xenconsole-xl-console-keep-ESC-replacement-when-e-.before.log, logs/06-xenconsole-xl-console-keep-ESC-replacement-when-e-.after.log |
| 1017: an unreadable IGD OpRegion register now fails setup instead of granting an uninitialised address | tests/test_igd_opregion.py::test_unreadable_opregion_register_grants_nothing (+ normal-grant control) | FAILED: after a short read, `mfn 0xfefef, 3 pages` (the uninitialised value) was granted to the stubdomain and the guest, `result 0` | PASSED (2 of 2) | logs/07-libxl-fail-IGD-passthrough-setup-if-the-OpRegion-r.before.log, logs/07-libxl-fail-IGD-passthrough-setup-if-the-OpRegion-r.after.log |
| 1200: the domain RCU reference is dropped on the two early -ENOMEM returns | tests/test_get_mfn_from_pfn.py::test_too_many_pfns_drops_the_domain_reference, ::test_allocation_failure_drops_the_domain_reference (+ control) | FAILED (both): `rc -12, domain references held 1` | PASSED (3 of 3) | logs/08-XENMEM_get_mfn_from_pfn-drop-the-domain-reference-.before.log, logs/08-XENMEM_get_mfn_from_pfn-drop-the-domain-reference-.after.log |
| 1200: put_gfn() now runs before the check for an unmapped pfn | tests/test_get_mfn_from_pfn.py::test_unmapped_pfn_drops_the_gfn_reference | FAILED: `rc -22, domain references held 0, gfn references held 1` | PASSED (4 of 4) | logs/09-XENMEM_get_mfn_from_pfn-drop-the-gfn-reference-for.before.log, logs/09-XENMEM_get_mfn_from_pfn-drop-the-gfn-reference-for.after.log |
| New patch 0633 (from 1203): a blocking libxenvchan_write() returns -1 when the notify fails | tests/test_vchan.py::test_blocking_write_returns_error_when_notify_fails | FAILED: AddressSanitizer heap-buffer-overflow, `READ of size 1024` starting `1 bytes before` the caller's 1500-byte buffer | PASSED (3 of 3) | logs/10-Add-patch-0633-fail-a-blocking-vchan-write-when-th.before.log, logs/10-Add-patch-0633-fail-a-blocking-vchan-write-when-th.after.log |
| New patch 0634 (from 1203): qmp_next() rejects NUL bytes | tests/test_qmp_reader.py::test_nul_byte_from_qemu_is_rejected (+ split-message control) | FAILED: AddressSanitizer heap-buffer-overflow in strncat() called from qmp_next() | PASSED (2 of 2) | logs/11-Add-patch-0634-reject-NUL-bytes-in-the-synchronous.before.log, logs/11-Add-patch-0634-reject-NUL-bytes-in-the-synchronous.after.log |
| New patch 0635 (from 1203): qmp_next() stops at QMP_MAX_SIZE_RX_BUF (1 MiB), like the async reader | tests/test_qmp_reader.py::test_unterminated_message_stops_at_the_size_limit | FAILED: `after 258 of 258 reads, largest buffer 1056769 bytes (limit 1048576)` | PASSED (3 of 3) | logs/12-Add-patch-0635-limit-the-synchronous-QMP-reader-to.before.log, logs/12-Add-patch-0635-limit-the-synchronous-QMP-reader-to.after.log |
| New patch 0636 (from 1203): array_index_nospec() in get_ioreq_server() (hardening only; no speculative leak shown) | tests/test_ioreq_nospec.py::test_get_ioreq_server_masks_the_id | FAILED: the compiled code checks and then loads with no index mask (`cmp $0x7,%esi`, `ja`, `mov (%rdi,%rsi,8),%rax`, no `sbb`); results were correct | PASSED (1 of 1): `cmp $0x8,%rax; sbb %rax,%rax; and %eax,%esi` comes before the load | logs/13-Add-patch-0636-use-array_index_nospec-in-get_ioreq.before.log, logs/13-Add-patch-0636-use-array_index_nospec-in-get_ioreq.after.log |

"Control" tests check the normal path. They pass both before and after, which shows that the harness reproduces normal behaviour and that the fix does not break it.

## Kept and dropped

Kept (13 commits, one behaviour each):

1. **0301 offset fix**, as patch 0308: a verbatim backport of upstream 38d07809794e (author Roger Pau Monné; one line).
2. **0602 client unmap:** xengnttab_unmap() on the client side. No security impact is claimed: on Linux the old path only did munmap().
3. **0606 init order:** libxl_dominfo_init() before the backend_domid lookup.
4. **0606 NULL backend path:** fail the removal, and build the state/online paths only after the check.
5. **0606 driver domain:** fall back to the path built from the given backend_domid when /libxl cannot be read. This fixes the k7-gemini finding instead of documenting it as out of scope. Checked with the harness only, not in a live driver domain.
6. **1009 escape option:** the missing `break` after the escape character option, in both xenconsole and xl.
7. **1017 short read:** `fread() != 1` is an error (`ERROR_FAIL`).
8. **1200 domain reference:** leave through `out` on the two early -ENOMEM returns.
9. **1200 gfn reference:** put_gfn() before the INVALID_MFN check.
10. **0633 vchan write:** a blocking write returns -1 when do_send()'s notify fails.
11. **0634 QMP NUL bytes:** qmp_next() rejects them.
12. **0635 QMP size limit:** qmp_next() stops at QMP_MAX_SIZE_RX_BUF.
13. **0636 ioreq clamp:** array_index_nospec() in get_ioreq_server().

Dropped:

**From aca3554:**
- **1009 C1 filter, both versions (aca3554, d635c94):** it kept no state across read() calls and stopped replacing raw 0x80-0x9f bytes. A correct filter needs a UTF-8 decoder that carries state, and nobody showed that the dom0 terminal acts on these bytes. Only the `-e` fix is kept.
- **0301 extra range checks:** the only caller passes naturally aligned writes of at most 8 bytes inside the page, so these checks can never change behaviour. Replaced by the one-line upstream fix.
- **1200 `nr_pfns == 0` -> -ENOMEM:** an unstated behaviour change; a zero-length request used to succeed harmlessly.
- **1200 `(void)p2m`, the `(int)` cast and the reindent:** only there so the old test compiled with -Wextra. The new test uses the hypervisor's own warning flags.
- **1017 rejection of OpRegion address 0:** an unstated behaviour change with no evidence behind it (domain start would fail on hosts that report no OpRegion). Address 0 still results in a grant, as before.

**From 1203** (the whole patch is replaced by 0633-0636; its `From: Qubes OS Security Audit <security@qubes-os.org>` header is gone):
- **Eager-FPU default** (should_use_eager_fpu() always true): a default policy change with a performance cost, and only a few in-use bits were shown.
- **DDP_CTRL exposure** (`/*A`, valid SPEC_CTRL bit): a default guest-policy change, and it was also missing from gen-cpuid.py deps[IBRSB].
- **Ice Lake 0x7D, Ice Lake NNPI 0x9D and Lakefield 0x8A in the ITS/RFDS lists:** not supported by upstream or by any source in the tree.
- **ioreq_server_select() clamp:** the index is computed by Xen itself.
- **ioreq map/unmap range-type clamps:** the reviews did not find them sound, and no need for them was shown.
- **qmp_next() memcpy/libxl__malloc rewrite:** once NUL bytes are rejected, the existing strndup()/strncat() copy exactly `rd` bytes, so the rewrite is not needed.

**From d635c94:**
- **0606 cosmetic changes:** the rewritten index line and the removed `-- 2.48.1` trailer.
- **Why 0606 failed at fuzz 0:** GNU patch with `--fuzz=0` lets a hunk with less trailing than leading context match only at the end of a file, which is how 46f6576's 0606 hunks 2/3 were rejected (logs/build/original-46f6576.rpmbuild-bp.log: `2 out of 3 hunks FAILED`). Edited 0606 hunks are now made with git, with symmetric context.

**Old tests:** `tests/test_xen_tcb_patches.py` (10 tests) is replaced by one test file per area, listed in the table above. Each test fails on the defect it names, and none hard-codes a path (`XEN_TARBALL`, `XEN_PACKAGING_DIR`). The old tests map as follows:
- The 0301, 1009, 1017, 1200, 0606, QMP, ioreq and 0602/vchan tests map to the files in the table. Their parts that tested dropped changes are gone: 0301 range checks, C1 filter, OpRegion 0, ITS/RFDS models.
- `test_patch1203_ddp_ctrl_and_eager_fpu` is removed together with the changes it tested.

## Tests failing only on the branch

None.

- The branch runs 24 of 24 tests passed (logs/suite-on-branch.log).
- origin/release4.3 runs 15 failed and 9 passed (logs/suite-on-origin-release4.3.log). Each of the 15 failures is a test for a defect this series fixes, and the 9 passes are the normal-path controls.

**Existing tests for touched files:** origin/release4.3 has none (no `tests/`, no `%check` in xen.spec.in). Xen's in-tree tests (tools/tests/*, tools/libs/light/test_*.c) do not exercise any touched file.

**Linter:** upstream CI (QubesOS/qubes-continuous-integration r4.3: gitlab-base, -host, -host-openqa, -vm-archlinux) runs source prep, package build, install, repro and openQA jobs, and no linter on these files. So there are no linter findings. As an extra local check, pyflakes and pycodestyle (line length 100) report nothing for tests/ (logs/lint-tests.log).

## Every commit applies and builds

| Tree | rpmbuild -bp (fuzz 0) | hypervisor (package config) | tools: include, libs, console, xl (CONFIG_WERROR=y) | Log |
|---|---|---|---|---|
| origin/release4.3 (9d37765) | exit 0 | make exit 0 | make exit 0 | logs/build/00-base.build.log, logs/build/00-base.rpmbuild-bp.log |
| 261a044 | exit 0 | make exit 0 | make exit 0 | logs/build/01-261a044.build.log, logs/build/01-261a044.rpmbuild-bp.log |
| 4aa4430 | exit 0 | make exit 0 | make exit 0 | logs/build/02-4aa4430.build.log, logs/build/02-4aa4430.rpmbuild-bp.log |
| dbebc8f | exit 0 | make exit 0 | make exit 0 | logs/build/03-dbebc8f.build.log, logs/build/03-dbebc8f.rpmbuild-bp.log |
| bb69e4e | exit 0 | make exit 0 | make exit 0 | logs/build/04-bb69e4e.build.log, logs/build/04-bb69e4e.rpmbuild-bp.log |
| bdfab84 | exit 0 | make exit 0 | make exit 0 | logs/build/05-bdfab84.build.log, logs/build/05-bdfab84.rpmbuild-bp.log |
| 70f35da | exit 0 | make exit 0 | make exit 0 | logs/build/06-70f35da.build.log, logs/build/06-70f35da.rpmbuild-bp.log |
| 888b75a | exit 0 | make exit 0 | make exit 0 | logs/build/07-888b75a.build.log, logs/build/07-888b75a.rpmbuild-bp.log |
| ddc1e0e | exit 0 | make exit 0 | make exit 0 | logs/build/08-ddc1e0e.build.log, logs/build/08-ddc1e0e.rpmbuild-bp.log |
| 3b18f98 | exit 0 | make exit 0 | make exit 0 | logs/build/09-3b18f98.build.log, logs/build/09-3b18f98.rpmbuild-bp.log |
| bba905b | exit 0 | make exit 0 | make exit 0 | logs/build/10-bba905b.build.log, logs/build/10-bba905b.rpmbuild-bp.log |
| e3a5a07 | exit 0 | make exit 0 | make exit 0 | logs/build/11-e3a5a07.build.log, logs/build/11-e3a5a07.rpmbuild-bp.log |
| f645cde | exit 0 | make exit 0 | make exit 0 | logs/build/12-f645cde.build.log, logs/build/12-f645cde.rpmbuild-bp.log |
| 9193de0 | exit 0 | make exit 0 | make exit 0 | logs/build/13-9193de0.build.log, logs/build/13-9193de0.rpmbuild-bp.log |

Before the rebuild, 46f6576 (and therefore 2511303) failed in `%prep` (logs/build/original-46f6576.rpmbuild-bp.log).

## Export and git am proof

`git format-patch --stdout origin/release4.3..fix/xen-tcb-hardening > qubes-vmm-xen-r4.3.patch` produced 13 patches, sha256 1b63ac2a4e52eafe474e9ad931de17fae83d8135cb026b69be4edf03a2a9ceff. The export has 0 matches for `security@qubes-os.org` or `ubuntu@ip-`.

On a fresh worktree at origin/release4.3: `git am exit status: 0`, and the resulting tree is identical to fix/xen-tcb-hardening (logs/git-am-proof.log).

## Final commits

`git log --format='%h %an <%ae> %s' origin/release4.3..fix/xen-tcb-hardening`:

```
9193de0 faycalbaklouti <faycalbaklouti@users.noreply.github.com> Add patch 0636: use array_index_nospec() in get_ioreq_server()
f645cde faycalbaklouti <faycalbaklouti@users.noreply.github.com> Add patch 0635: limit the synchronous QMP reader to QMP_MAX_SIZE_RX_BUF
e3a5a07 faycalbaklouti <faycalbaklouti@users.noreply.github.com> Add patch 0634: reject NUL bytes in the synchronous QMP reader
bba905b faycalbaklouti <faycalbaklouti@users.noreply.github.com> Add patch 0633: fail a blocking vchan write when the notify fails
3b18f98 faycalbaklouti <faycalbaklouti@users.noreply.github.com> XENMEM_get_mfn_from_pfn: drop the gfn reference for unmapped pfns
ddc1e0e faycalbaklouti <faycalbaklouti@users.noreply.github.com> XENMEM_get_mfn_from_pfn: drop the domain reference on early errors
888b75a faycalbaklouti <faycalbaklouti@users.noreply.github.com> libxl: fail IGD passthrough setup if the OpRegion register is unreadable
70f35da faycalbaklouti <faycalbaklouti@users.noreply.github.com> xenconsole, xl console: keep ESC replacement when -e is given
bdfab84 faycalbaklouti <faycalbaklouti@users.noreply.github.com> libxl: use the given backend_domid when /libxl cannot be read
bb69e4e faycalbaklouti <faycalbaklouti@users.noreply.github.com> libxl: fail device removal when the backend path lookup fails
dbebc8f faycalbaklouti <faycalbaklouti@users.noreply.github.com> libxl: initialise dominfo before the first exit of device removal
4aa4430 faycalbaklouti <faycalbaklouti@users.noreply.github.com> libvchan: unmap client ring buffers with xengnttab_unmap()
261a044 faycalbaklouti <faycalbaklouti@users.noreply.github.com> Backport fix for the sub-page r/o MMIO write offset
```

- **Commit messages:** every commit message ends with `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.
- **Embedded patch headers:** the new patches 0633-0636 have `From: faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, and 0308 keeps its upstream author.

## Follow-ups (not in this series)

- **Missing upstream fix:** 8dbd9966f82f ("x86: constrain sub-page access length in mmio_ro_emulated_write()") is also missing from 0301.
- **Signed-off-by:** patches 0633-0636 carry no Signed-off-by. The author must add one before submitting them upstream.

IMPROVE_COMPLETE
