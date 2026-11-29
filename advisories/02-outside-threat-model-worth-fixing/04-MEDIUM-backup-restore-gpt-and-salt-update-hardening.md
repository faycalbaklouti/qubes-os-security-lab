# QSB-DRAFT-07: Backup paranoid-restore cleanup failure, tar2qfile silent error truncation, template key path confinement, GPT repair exit-code/NDEBUG flaws, and Salt dom0 cache-clean status swallowing

- **Date:** 2026-11-29
- **Components:**
  - `QubesOS/qubes-core-admin-client` (base `5b0fa85`, fixed in `e602ba5`)
  - `QubesOS/qubes-core-agent-linux` (base `573c5c0`, fixed in `1dc2f83`)
  - `QubesOS/qubes-linux-utils` (base `a760ba7`, fixed in `6541d3f`)
  - `QubesOS/qubes-mgmt-salt-dom0-update` (base `320420b`, fixed in `7cf56a0`)
- **Severity:** **MEDIUM** (backup isolation teardown leak, silent restore truncation, key-path confinement bypass, boot GPT integrity/error handling, dom0 update freshness)
- **Audit Reports:** [audit/phase1/core-agent.md](../../audit/phase1/core-agent.md), [audit/phase1/linux-utils.md](../../audit/phase1/linux-utils.md), [audit/phase2/admin-salt.md](../../audit/phase2/admin-salt.md)
- **Verified Patches & Evidence:**
  - [patches/qubes-core-admin-client.patch](../../patches/qubes-core-admin-client.patch)
  - [patches/qubes-core-agent-linux.patch](../../patches/qubes-core-agent-linux.patch)
  - [patches/qubes-linux-utils.patch](../../patches/qubes-linux-utils.patch)
  - [patches/qubes-mgmt-salt-dom0-update.patch](../../patches/qubes-mgmt-salt-dom0-update.patch)
  - [patches/core-agent-admin-client-evidence.md](../../patches/core-agent-admin-client-evidence.md)
  - [patches/qubesdb-linux-utils-evidence.md](../../patches/qubesdb-linux-utils-evidence.md)

## Summary

1. **Paranoid backup restore aborts teardown on first cleanup RPC error (`qubesadmin/backup/dispvm.py:367-380, 221-227`) — MEDIUM:**
   In `qvm-backup-restore --paranoid-mode`, if discarding the management tag in `finally:` raises an RPC error, execution aborts before killing/deleting the temporary untrusted restore DispVM, closing the pipe that revokes backup storage access, finalizing tags, and releasing the restore lock. An empty restore log also raises `IndexError` (`dispvm.py:326-333`).
2. **`qvm-template` key allow-list checks unnormalized string prefix (`qubesadmin/tools/qvm_template.py:504-520`) — LOW (CWE-22):**
   `_is_file_in_repo_templates_keys_dir()` checks `os.path.isfile(path) and path.startswith("/etc/qubes/repo-templates/keys/")` without resolving `..` or symlinks, allowing a symlink or traversal path inside a repo definition to exfiltrate arbitrary dom0 files into the untrusted `qvm-template` qrexec payload.
3. **`tar2qfile` silently ignores `INVALID_HEADER` / `MEMORY_ALLOC_FAILED` and exits 0 (`qubes-core-agent-linux/qubes-rpc/tar2qfile.c:893-899, 727, 762-770, 674`) — MEDIUM:**
   Parse errors and OOM returns from `ustar_rd()` fall out of the state machine, draining stdin to EOF and exiting 0 while leaking `path`/`dirbuf`/`dirs_headers_sent` on `realloc` failure. Filter matching also lacks a path-component boundary (`vm1` matches `vm10/...`).
4. **GPT repair tool exits 0 on partition table read error & drops validation under `-DNDEBUG` (`qubes-linux-utils/gptfixer/gpt.c:681-684, 706-716, 789`) — MEDIUM:**
   `pread64() == -1` calls `err(EXIT_SUCCESS, ...)` (exit 0); reversed partition extents (`StartingLBA > EndingLBA`) are accepted; `check_gpt_header()` is invoked inside `assert(...)`, completely disappearing in `-DNDEBUG` builds. In `qrexec-lib/unpack.c:262-275`, invalid directory names send negative errno over an unsigned wire status field, and new directory creation leaks `path_dup` and calls `close(AT_FDCWD)`.
5. **Salt dom0 updater reports failed metadata cache expiration as success (`qubes-mgmt-salt-dom0-update/update/dnf-cleancache:2-6`, `_modules/qubes_dom0_update.py:1227-1236`) — MEDIUM:**
   `dnf-cleancache` returns the exit code of `echo` (0) even when `qubes-dom0-update --clean expire-cache` fails, and `refresh_db()` discards the clean status and returns `True`, masking stale metadata during automated security updates.
6. **Additional hardened issues:** `vm-file-editor.c:195` opened `/tmp/mimeopen.log` read-only (`O_RDONLY`) with mode `0666`; `qubes.GetAppmenus` used `eval echo "~$user"`; `qubes.GetImageRGBA` leaked `/tmp/qimg-*` on error; `qvm-template-repo-query` lacked `..` key-path guard and unquoted `shuf`; `qubesadmin/base.py:125` failed on malformed qubesd error frames; `qvm_notes.py:155` interpolated unquoted temp path into `shell=True`; `genfs.c:131` accepted filename prefixes.

## Real-Life Impact

- **Backup restore exposure:** When restoring untrusted or damaged backups in paranoid mode, an early RPC hiccup during teardown can leave the untrusted restore DispVM alive with its backup-access token still active and the global restore lock stuck.
- **Silent security-update staleness:** Automated Salt-managed dom0 security patching (`qubesctl state.highstate`) can believe metadata cache expiration succeeded and skip newly published QSB security updates when cache cleanup failed.
- **Silent backup corruption & disk-boot validation gaps:** Corrupt backup tar streams exit 0 from `tar2qfile`; failing disk reads during `gptfixer` boot preparation exit 0 and release-mode `-DNDEBUG` builds skip post-conversion GPT header verification before writing to disk.

## Affected Systems

All Qubes OS R4.2 and R4.3 systems running the affected versions of `qubes-core-admin-client`, `qubes-core-agent-linux`, `qubes-linux-utils`, and `qubes-mgmt-salt-dom0-update`.

## Patching & Verification

All four repositories are patched and independently verified on AWS (`<redacted-ip>`):
- `qubes-core-admin-client` (`e602ba5`): **163/163 pytest passed** (24 subtests).
- `qubes-core-agent-linux` (`1dc2f83`): **28/28 ASan/UBSan/LSan C checks + 8/8 script tests passed**.
- `qubes-linux-utils` (`6541d3f`): **26/26 ASan/UBSan C checks (`gpt-test`, `gpt-test-ndebug`, `unpack-test`, `genfs-test`) + `validator-test` passed**.
- `qubes-mgmt-salt-dom0-update` (`7cf56a0`): `sh -n` clean + **7/7 pytest passed**.
