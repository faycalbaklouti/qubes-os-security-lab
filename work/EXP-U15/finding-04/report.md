# EXP-U15-04: `fm_shim_frontend.py` checks for newlines before `Path.resolve()`, allowing symlinks to break the newline invariant

`get_path_list_from_uris()` rejects `file://` URIs containing decoded newlines so a single path cannot spoof multiple entries in the `org.freedesktop.FileManager1` confirmation dialog. Because it runs the newline check before calling `Path.resolve(strict=True)`, a symlink with an ordinary ASCII name pointing to a directory whose real path contains `\n` passes validation and splits across multiple lines in the dialog.

## Affected versions and configuration

- Upstream: `Kicksecure/security-misc` `main` at `3e4f1daed7ed948a8f8736bf43e70fae9c16368c` (`usr/lib/python3/dist-packages/fm_shim_frontend/fm_shim_frontend.py#security-misc-shared`, lines 574-646).
- Shipped Qubes OS 4.3.2 (`whonix-gateway-18`, verified read-only in `live-sys-whonix-readonly.txt`): `security-misc-shared 3:53.0-1` ships the same code in `/usr/lib/python3/dist-packages/fm_shim_frontend/fm_shim_frontend.py`.
- Configuration: default desktop sessions with `fm-shim.service` enabled.
- Scope note: intra-VM UI validation bypass (no Qubes VM boundary crossed). Impact is partially mitigated because `FmShimWindow` still displays the red unsafe-character warning banner whenever any character is outside `0x20..0x7E` (including `\n`). Marked `tracker-only (code analysis, no user report)` per the qubes-devel prioritization steer.

## Root cause

In `get_path_list_from_uris()`:
1. Line 574 checks `if "\n" in path_str:` on the URL-decoded URI string before symlink resolution.
2. Line 639 calls `path_item = path_item.resolve(strict=True)` without re-checking `str(path_item)` for newlines.
3. `FmShimWindow.display_sanitized_dir_paths()` joins `self.dir_list` with `"\n"` and passes that string to `stdisplay()`, which preserves `"\n"`, so one resolved path renders as two separate directory lines.

This directly violates upstream's own property invariant in `ci/tests/fm_shim_frontend/test_property.py::test_output_has_no_dangerous_chars` (`assert "\n" not in str(p)`), which did not create symlinks to newline-named directories.

## Defensive reproduction and fix verification

Evidence tier: direct Python import and execution of upstream `fm_shim_frontend.py::get_path_list_from_uris()` with minimal Qt/display stubs (`finding-04/poc/repro_fm_shim.py`).

| Input URI | Pre-fix (`3e4f1dae`) | Post-fix (`0001-...patch`) |
|---|---|---|
| Direct `%0A` URI (`--show-folders`) | `[]` (rejected) | `[]` (rejected) |
| Symlink to newline-named dir (`--show-folders`) | Returned `[PosixPath('.../innocent\n/home/user/Documents')]` (2 lines) | `[]` (rejected) |
| File inside symlinked newline dir (`--show-items`) | Returned `[PosixPath('.../innocent\n/home/user/Documents')]` | `[]` (rejected) |
| Normal directory and normal symlink | Returned resolved `[PosixPath('.../normal_dir')]` | Returned resolved `[PosixPath('.../normal_dir')]` |

The 10-line patch (`finding-04/patch/0001-fm_shim_frontend-reject-newlines-after-Path.resolve.patch`) re-checks `if "\n" in str(path_item):` immediately after `path_item.resolve(strict=True)`. `git apply --check` and `python3 -m py_compile` pass cleanly.

### Verbatim pre-fix output (`finding-04/poc/before.txt`)

```text
WARNING: Decoded path string contains newlines, skipping. Path: /tmp/fm-shim-test-1ko3o9cj/innocent
/home/user/Documents
=== [PRE-FIX] Module: /srv/qubes-lab/runs/completion-20261212/EXP-U15/src/security-misc/usr/lib/python3/dist-packages/fm_shim_frontend/fm_shim_frontend.py#security-misc-shared ===
  direct %0A URI (--show-folders) -> []
  symlink-to-newline URI (--show-folders) -> [PosixPath('/tmp/fm-shim-test-1ko3o9cj/innocent\n/home/user/Documents')]
  symlink-parent-to-newline URI (--show-items) -> [PosixPath('/tmp/fm-shim-test-1ko3o9cj/innocent\n/home/user/Documents')]
  normal dir URI -> [PosixPath('/tmp/fm-shim-test-1ko3o9cj/normal_dir')]
  normal symlink URI -> [PosixPath('/tmp/fm-shim-test-1ko3o9cj/normal_dir')]
  rendered dialog lines (2 lines for 1 path): ['/tmp/fm-shim-test-1ko3o9cj/innocent', '/home/user/Documents']
RESULT: FAIL - symlink bypassed newline invariant in get_path_list_from_uris()!
```

### Verbatim post-fix output (`finding-04/poc/after.txt`)

```text
=== [POST-FIX] Module: /srv/qubes-lab/runs/completion-20261212/EXP-U15/work/patched/sm-f04/usr/lib/python3/dist-packages/fm_shim_frontend/fm_shim_frontend.py#security-misc-shared ===
  direct %0A URI (--show-folders) -> []
  symlink-to-newline URI (--show-folders) -> []
  symlink-parent-to-newline URI (--show-items) -> []
  normal dir URI -> [PosixPath('/tmp/fm-shim-test-h7x0j7yz/normal_dir')]
  normal symlink URI -> [PosixPath('/tmp/fm-shim-test-h7x0j7yz/normal_dir')]
RESULT: PASS - direct and symlink newline paths rejected across modes; normal dirs and symlinks preserved.
```
