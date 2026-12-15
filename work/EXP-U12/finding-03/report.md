# Finding 03: `qopen-in-vm` Truncates Full Paths at 248 Bytes (`"%.248s.XXXXXX"`), Losing Edits and Leaking Temp Files

`qopen-in-vm` (`qubes-rpc/qopen-in-vm.c:209`, commit `08d3efbe385b`) formats `"%.248s.XXXXXX"` across the entire path `fname` rather than its basename. When `fname` exceeds 248 bytes (for example full paths passed by GUI file managers), `mkstemp()` creates the temporary file in an ancestor directory instead of `dirname(fname)`, leaking hidden/truncated temporary files and aborting on `rename()` instead of falling back to `/tmp/file_edited_in_dvm.XXXXXX` when the target directory is read-only or on another mount. `recv_file_nowrite()` also leaks the heap string allocated by `asprintf()`.

## Metadata

| Field | Value |
|---|---|
| **ID** | `EXP-U12-03` |
| **Severity** | `LOW` (functional / data-loss bug on edited files at paths > 248 bytes; no security impact demonstrated) |
| **Component** | `QubesOS/qubes-core-agent-linux` (`qubes-rpc/qopen-in-vm.c`) |
| **Shipped Version / Upstream Commits** | `qubes-core-agent-4.3.48-1.fc44.x86_64`; introduced in `08d3efbe385b424fb30ce2f16292bff8f446e872`; present on `main` `573c5c057134` and `release4.3` `e1cf5585c031` |
| **Affected Configuration** | **Default** Qubes OS 4.3.2 (`qvm-open-in-dvm` / `qvm-open-in-vm` without `--view-only`). |
| **Trust Boundary** | Intra-qube reliability / return-path file handling (`[bug:low]`). |
| **Evidence Tier** | **Live bare-metal Qubes OS 4.3.2** + `-Wall -Wextra -Werror -fsanitize=address,undefined` (ASan + UBSan + LeakSanitizer clean). |
| **Duplicate Check** | New (checked Advisories 01–65, all tracker patches, and `QubesOS/qubes-issues`). |

## Root Cause

Commit `08d3efbe385b` intended to keep the temporary filename within `NAME_MAX` (`255 - strlen(".XXXXXX") = 248`), but applied `%.248s` to the full path `fname`:

```c
if (asprintf(&tempfile, "%.248s.XXXXXX", fname) != -1) {
    tmpfd = mkstemp(tempfile);
}
```

Whenever `strlen(fname) > 248` and a `/` appears at or after index 248:
1. `mkstemp(tempfile)` creates the temporary file in an ancestor directory (such as a hidden `.XXXXXX` dotfile when index 247 is `/`) or splits a multi-byte UTF-8 sequence.
2. If the leaf directory is read-only (`0555`) or on another mountpoint while the ancestor directory is writable, `mkstemp()` succeeds in the ancestor directory, `copy_and_return_nonemptiness()` writes the edited file there, and `rename(tempfile, fname)` fails with `EACCES` or `EXDEV` — calling `gui_fatal("rename")` without unlinking `tempfile` and bypassing `recv_file_nowrite()`.

## Live Bare-Metal & ASan/UBSan Verification

Live bare-metal Qubes OS 4.3.2 (`qubes-core-agent-4.3.48-1.fc44.x86_64`):

```text
[pre-f03] rc=1 saved_to_tmp=False leaked=['.hjDbRJ']
[post-f03] rc=0 saved_to_tmp=True leaked=[]
```

ASan/UBSan/LeakSanitizer build on `aws2`:

```text
[pre] rc=1 saved_to_tmp_fallback=False leaked_base=[] leaked_long=['.s5J4K3']
[post] rc=0 saved_to_tmp_fallback=True leaked_base=[] leaked_long=[]
[post] deep_utf8_in_place_edit=PASS
```

## Minimal Maintainer-View Fix

Split `fname` at `strrchr(fname, '/')`, preserve the full directory prefix, truncate only the basename to `<= 248` bytes on a UTF-8 character boundary, unlink `tempfile` if `rename()` fails, and `free(tempfile)` in both `recv_file()` and `recv_file_nowrite()`.
