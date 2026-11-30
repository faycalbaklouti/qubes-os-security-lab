> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [Backup, disk tools and Salt](../../advisories/02-outside-threat-model-worth-fixing/05-LOW-backup-restore-gpt-and-salt-update-error-handling.md).

# Phase 1 - qubes-core-agent-linux defensive review

Repo: /srv/qubes-lab/repos/qubes-core-agent-linux @ 573c5c0 (read-only). Line numbers verified with `cat -n`.
Scope: qubes-rpc/tar2qfile.c, qfile-agent.c, qopen-in-vm.c, vm-file-editor.c, qubes-rpc shell scripts; static reports in /srv/qubes-lab/reports/static/qubes-core-agent-linux/.
Trust model used: tar2qfile output and qfile-agent output are re-validated by the receiver (qubes-linux-utils qrexec-lib/unpack.c, `qubes_pure_validate_file_name_v2`). Arguments to qubes.Backup/Restore/RestoreById/TemplateDownload come from dom0 and are treated as trusted.
Test baseline: `run-tests` only builds qubes-rpc and runs Python unittest (qubesagent/test_*.py). **No C unit tests exist** for any qubes-rpc binary. The only script test is qubesagent/test_getimgrgba.py.
Method: everything below was confirmed by reading code. Nothing was compiled or executed on this host (write scope is this file only).

## Summary

| # | Sev | Class | Location |
|---|-----|-------|----------|
| F1 | MEDIUM | Unhandled error state / silent truncation | tar2qfile.c:893-899, 440-445, 696-770 |
| F2 | MEDIUM | Metadata/symlink loss on write-back | qopen-in-vm.c:86, 94-95 |
| F3 | LOW | realloc leak (cppcheck) | tar2qfile.c:727 |
| F4 | LOW | realloc leak + inconsistent state (cppcheck) | tar2qfile.c:762-770 |
| F5 | LOW | Wrong fd access mode | vm-file-editor.c:195-201 |
| F6 | LOW | Path truncation of whole path | qopen-in-vm.c:94 |
| F7 | LOW | Prefix filter without component boundary | tar2qfile.c:674 |
| F8 | LOW | Silently skipped tar header types | tar2qfile.c:632-661, 193-231 |
| F9 | LOW | 1-second change detection | vm-file-editor.c:227 |
| F10 | LOW | /tmp hygiene, quoting, unconstrained path | GetImageRGBA, qvm-template-repo-query, GetAppmenus, qubes.Restore |

---

## F1 - tar2qfile: INVALID_HEADER / MEMORY_ALLOC_FAILED never handled. Rest of archive silently dropped, exit 0
**Severity:** MEDIUM. **Class:** protocol-parsing / unhandled error state.
```c
// tar2qfile.c:893-899
		if (current==NEED_READ) {
			current = ustar_rd(fd, &hdr, buf, &sb, filters);
...
		if (current==NEED_SKIP || current==NEED_SKIP_FILE) {
```
```c
// tar2qfile.c:440-445
  if (ustar_id (buf, BLKMULT) < 0) {
...
    return INVALID_HEADER;
```
**Root cause.** `ustar_rd` can return `INVALID_HEADER` (444) or `MEMORY_ALLOC_FAILED` (698, 722, 729, 766, 770). `tar_file_processor` only handles NEED_SYNC_TRAIL, NEED_READ, NEED_SKIP and NEED_SKIP_FILE. Once `current` holds either error value, no branch matches. The `while (read_all(...))` loop at 881 keeps reading to EOF without parsing anything. `main` then calls `notify_end_and_wait_for_result()` (1013) and returns 0.
- A corrupt or checksum-mismatched header, or an OOM, ends extraction early and silently, and the process still reports success.
- dom0 does detect missing files ("Not found in archive", restore.py:1287), but the error is reported as a missing file rather than a parse or OOM failure.
- This is also why the NULL slot from F4 is currently unreachable.

**Coverage:** none.
**Patch design.** Add `if (current == INVALID_HEADER || current == MEMORY_ALLOC_FAILED) gui_fatal(...)` right after the `ustar_rd` call, or `default: gui_fatal` in a switch over the state, so the process exits non-zero with a specific message.
**Tests.** Link tar2qfile against stub `write_headers`/`copy_file_with_crc` and feed in-memory archives: (a) a header with a corrupted chksum gives a non-zero exit; (b) an `LD_PRELOAD` malloc fail-after-N shim gives a non-zero exit; (c) a valid 2-file archive gives exit 0 with both headers emitted.

## F2 - qopen-in-vm: write-back via mkstemp+rename drops mode/ownership and replaces symlinks
**Severity:** MEDIUM (user data correctness). **Class:** path/symlink handling.
```c
// qopen-in-vm.c:94-95
    if (asprintf(&tempfile, "%.248s.XXXXXX", fname) != -1) {
        tmpfd = mkstemp(tempfile);
// qopen-in-vm.c:86
    if (rename(tempfile, fname))
```
**Root cause.** `mkstemp` creates the file with mode 0600, and `rename` puts that new inode in place of the original. After an edit in a DispVM:
- the file loses its original permission bits (for example, an executable script loses +x, and 0644 becomes 0600), its group and its xattrs/ACLs;
- if `fname` is a symlink, the link is replaced by a regular file and the target stays unmodified;
- hard links are split.

There is no `fsync` before `rename`.
**Coverage:** none.
**Patch design.**
- `realpath(fname)` (or `open(fname)` + `/proc/self/fd`) to resolve symlinks first, and create the temp file in the resolved file's directory.
- `fstat` the original and apply `fchmod(tmpfd, st.st_mode & 07777)`, plus a best-effort `fchown`.
- `fsync(tmpfd)` before `rename`.
**Tests.** Call `recv_file()` with stdin stubbed: (a) a 0755 file keeps 0755; (b) a symlink still shows S_IFLNK and its target is updated; (c) empty input leaves the original unchanged with no temp file left.

## F3 - tar2qfile: realloc leak of `path` (cppcheck tar2qfile.c:727, CONFIRMED)
**Severity:** LOW (OOM only). **Class:** memory leak / realloc misuse.
```c
// tar2qfile.c:727-729
			path = realloc(path, sizeof (char) * (pathsize+1+len_last_token+1));
			if (path == NULL)
				return MEMORY_ALLOC_FAILED;
```
**Root cause.** On failure the old `path` block becomes unreachable, and `dirbuf` (malloc at 696) leaks on every early return: 722, 729, 766 and 770. The impact is bounded because the process then stops making progress (F1).
**Coverage:** none.
**Patch.** `char *np = realloc(path, n); if (!np) { free(path); free(dirbuf); return MEMORY_ALLOC_FAILED; } path = np;`, or a single `goto out_oom` cleanup label freeing both.
**Test.** A fail-after-N malloc shim with N swept over 1..k on a nested path such as `a/b/c/f`. Run it under ASan/LSan and assert no leak reports plus a non-zero exit (with F1 fixed).

## F4 - tar2qfile: realloc leak of `dirs_headers_sent` and inconsistent `n_dirs` (cppcheck :764, CONFIRMED)
**Severity:** LOW. **Class:** memory leak / state corruption / latent NULL deref.
```c
// tar2qfile.c:762-770
			if (n_dirs >= INT_MAX || __builtin_mul_overflow(sizeof(char *), ++n_dirs, &new_alloc_size))
				gui_fatal("Too many directories already sent");
			dirs_headers_sent = realloc(dirs_headers_sent, new_alloc_size);
			if (dirs_headers_sent == NULL)
				return MEMORY_ALLOC_FAILED;
			size_t len = strlen(path) + 1;
			dirs_headers_sent[n_dirs-1] = malloc(len);
			if (dirs_headers_sent[n_dirs-1] == NULL)
				return MEMORY_ALLOC_FAILED;
```
**Root cause.**
- `n_dirs` is incremented inside the overflow check, before allocation succeeds.
- If realloc fails, the whole table and all its strings leak, and `n_dirs` overstates the table.
- A malloc failure at 768 leaves a counted NULL slot, which the `strcmp` at 748 would dereference. It is unreachable today only because of F1.

**Coverage:** none.
**Patch.** Compute the size with `n_dirs + 1`, `realloc` into a temporary pointer, `strdup(path)` into a local, and increment `n_dirs` only after both succeed. On failure, free `path`/`dirbuf`.
**Test.** The same malloc-shim sweep as F3.

## F5 - vm-file-editor: /tmp/mimeopen.log opened read-only, then used as stdout
**Severity:** LOW. **Class:** fd/open-flag defect.
```c
// vm-file-editor.c:195-201
            log_fd = open("/tmp/mimeopen.log", O_CREAT | O_APPEND | O_NOFOLLOW, 0666);
...
            dup2(log_fd, 1);
```
**Root cause.** No access mode is given, so it defaults to `O_RDONLY` (0). The child's stdout is read-only: every stdout write by qubes-open/xdg-open fails with EBADF and the log is always empty. The `dup2` return value is unchecked. The mode is 0666, which is umask-dependent.
**Coverage:** none.
**Patch.** `O_WRONLY | O_CREAT | O_APPEND | O_NOFOLLOW | O_CLOEXEC, 0600` and check `dup2`.
**Test.** A stub qubes-open (overridable path) echoes a marker: assert it appears in the log.

## F6 - qopen-in-vm: `%.248s` truncates the full path, not the basename
**Severity:** LOW. **Class:** path-handling edge case.
**Code:** qopen-in-vm.c:94 (above).
**Root cause.** The 248-byte cap is meant to keep the temp *name* under NAME_MAX, but it is applied to the whole path. For paths over 248 bytes the temp file can land in an ancestor directory. Then a cross-device `rename` fails (EXDEV), `gui_fatal` fires and the edit is stranded; or `mkstemp` fails and the user is wrongly told the file is in a "read-only directory" (74-77).
**Coverage:** none.
**Patch.** Split with `dirname`/`basename` on copies, and build `<dir>/.<basename truncated to 200>.XXXXXX`. Better still, `open(dir, O_DIRECTORY)` and use `mkostempsat`/`openat` + `renameat`.
**Test.** A 300-byte nested path: assert the temp file is created in `dirname(fname)`.

## F7 - tar2qfile: filter is a raw byte-prefix match
**Severity:** LOW. **Class:** boundary validation.
```c
// tar2qfile.c:674
		if (strncmp(untrusted_namebuf, filters->filters[i], strlen(filters->filters[i])) == 0) {
```
**Root cause.** The filter `dom0-home` also matches `dom0-home2/...`. dom0 passes some filters without a trailing slash (qubes-core-admin-client restore.py:2016, `os.path.dirname(vm_info.subdir)`). Combined with the early exit at 900-912 ("all filters matched"), a sibling entry with the same prefix can count as the first match. dom0's handlers ignore unexpected files, so the impact is extra data transfer and possible early termination. An empty filter string (two spaces in the qubes.Restore paths line) matches everything.
**Coverage:** none.
**Patch.** Match only if `name[len] == '\0' || name[len] == '/' || filter[len-1] == '/'`, and reject empty filters in `main`.
**Test.** Filter `vm1` over `vm1/a`, `vm10/b`: only `vm1/a` is emitted.

## F8 - tar2qfile: AREGTYPE, GNU long names and base-256 sizes silently mishandled
**Severity:** LOW. **Class:** protocol-parsing.
```c
// tar2qfile.c:657-661
    case AREGTYPE:
...
	break;
```
**Root cause.**
- `AREGTYPE` ('\0') regular files fall through to `return NEED_SKIP` (863) and are never extracted.
- `LONGNAMETYPE` ('L', 637-651) is skipped, so the following entry is emitted under its truncated 100/255-byte name.
- `asc_ul` (193-231) returns 0 for GNU base-256 size fields (leading byte 0x80). Data blocks are then parsed as headers, and resync via F1 silently stops.

Archives produced by qvm-backup (chunked, short names, '0' type) avoid all three, so this is a correctness and robustness issue, not a live failure.
**Coverage:** none.
**Patch.** Treat AREGTYPE like REGTYPE. Reject 'L'/'K'/'x' entries and base-256 sizes (first byte & 0x80) with `gui_fatal` instead of guessing.
**Test.** Hand-built 512-byte headers for each case.

## F9 - vm-file-editor: change detection uses whole-second st_mtime
**Severity:** LOW. **Class:** logic / data loss edge.
```c
// vm-file-editor.c:227
    if (stat_pre.st_mtime != stat_post.st_mtime)
```
**Root cause.** A save within the same second as the copy (scripted edits, fast editors) is not sent back.
**Patch.** Compare `st_mtim` (sec+nsec), `st_size` and `st_ino` (rename-on-save editors).
**Test.** A stub qubes-open that edits immediately: assert the content is sent back.

## F10 - shell script hygiene (LOW, hardening)
- **qubes.GetImageRGBA:13-14, 28-30, 52-57.** `set -e`, but the `/tmp/qimg-*` cleanup only runs at the end, so a failing `gm`/`rsvg-convert` leaves temp files behind. Fix: an EXIT trap after the first mktemp. Test: in test_getimgrgba.py (which currently covers only SVG and the missing-file case), send an invalid stdin image and assert no `qimg-*` remains under `TMPDIR`.
- **qvm-template-repo-query:39-43.** The wrapper `filename` is written verbatim (`mkdir -p` + redirect) and is not confined to `$repodir/keys/`. The input is from dom0. Fix: a `case` guard on the prefix and rejection of `..`.
- **qvm-template-repo-query:95.** `urls=( $(shuf -e "${urls[@]}") )` re-splits unquoted, so glob characters are expanded. Fix: `readarray -t urls < <(printf '%s\n' "${urls[@]}" | shuf)`.
- **qvm-template-repo-query:71-72.** A predictable `/tmp/qvm-template-<hash>` in shared /tmp, relying on `fs.protected_symlinks`. Use `$XDG_RUNTIME_DIR` instead.
- **qubes.GetAppmenus:21.** `eval echo "~$user"`. Fix: `getent passwd -- "$user" | cut -d: -f6`.
- **qubes.Restore:4, 6, 16-17, 32-33.** Paths are logged raw (RestoreById:41 sanitizes them), there is no EXIT trap for the tmpdir/fifo, and paths are split on spaces. Fix: mirror RestoreById:41 and add a trap.

## Reviewed and found clean / dismissed
- qfile-agent.c:98-115: empty arguments are rejected, `--` is honoured, dirname/basename use separate copies, and the receiver re-validates names.
- qopen-in-vm.c:28-40: the `strncpy`/`strncat` arithmetic stays within the 256-byte buffer, which is zero-initialised.
- vm-file-editor.c:56-59, 101-119, 134, 219: the domain is checked, the filename uses an allowlist with `/` fatal, files use `mkdtemp`+`O_EXCL`, and `system()` formats only an int.
- tar2qfile.c:463-480, 831: name assembly is guarded by static_asserts (MAX_PATH_LENGTH 16384). The pad read is at most 511 bytes into a 513-byte buffer. `asc_ul` reads at most 36 bits, so `to_skip` cannot overflow.
- **Dismissed:** directory-mode inheritance at tar2qfile.c:781. unpack.c:270-283 creates directories as 0700 and applies the mode only on a second send, which tar2qfile never makes.
- **By design:** `eval "set -- $args"` (qubes.Backup:20, qubes.Restore:21, qubes.RestoreById:59). The input is dom0-only and the risk is documented.
- **Clean:** qubes.ShowInTerminal (path regex at 7, umask 0077), qubes.OpenURL (scheme allowlist), and qvm-open-in-vm (`$qopen_opts` intentionally unquoted).

## Static-analysis triage
**cppcheck.txt (4 entries)**
1. qfile-agent.c:33 `invalidPrintfArgType_sint`: **CONFIRMED, LOW/cosmetic.** `%lld` with a `strtoull()` result. Values above LLONG_MAX would print negative, and it only affects the progress display. Fix: `%llu` plus a cast.
2. tar2qfile.c:727 `memleakOnRealloc`: **CONFIRMED.** See F3.
3. tar2qfile.c:764 `memleakOnRealloc`: **CONFIRMED.** See F4.
4. tar2qfile.c:918 `invalidPrintfArgType_sint`: **CONFIRMED, LOW, debug-only.** `%ld` for `size_t` inside `#ifdef DEBUG`. The neighbouring `%lld` uses for the 64-bit `filelen` (828, 916, 918) have the same class of issue. Fix: `%zu` and `PRIu64`.

**bandit.txt**
1. B306 qubesagent/test_tools.py:23 `tempfile.mktemp()` then `os.mkfifo`: **CONFIRMED, LOW (test-only).** There is a name race, but `mkfifo` fails with EEXIST rather than reusing a planted path. Fix: `d = tempfile.mkdtemp(); fifo = os.path.join(d, 'fifo')`.
2. B103 setup.py:35 `os.chmod(path, 0o755)`: **DISMISSED.** It intentionally marks installed scripts executable, and 0755 is the correct mode.
3. The run metrics count 37 Low-severity issues, but neither bandit.txt nor bandit.json itemizes them (bandit.json "results" contains only the 2 above). **They cannot be triaged from the provided artifacts.** Re-run with `bandit -r -l -f json` to list them.

## Recommended order
F1, then F3+F4 (one cleanup label), F2+F6 (temp file in the resolved directory, preserving mode), F5, F7/F8, F10. Add a `qubes-rpc/tests/` C harness (link seams for `write_headers`/`copy_file_with_crc`, a malloc fault shim, ASan) wired into `run-tests`.
