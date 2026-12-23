# Summary — Chunk Q44-G-0161

- **Chunk:** `Q44-G-0161` (`r44`, class `G`, 894 lines)
- **File:** `qubes-desktop-linux-common/qubesappmenus/__init__.py:1-894`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 34
- **clean:** 25
- **lead:** 8 (`template_for_file`, `desktop_name`, `_do_remove_appmenus`, `_appmenus_create_onedir`, `appmenus_remove`, `appicons_create`, `appicons_remove`, `main` — mapping to 4 consolidated leads in `FINDINGS.md`)
- **unreachable:** 1 (`Appmenus._old_directory_path`, zero callers anywhere in `r44`)
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (3)
- `LEAD Q44-G-0161-01` (`qubesappmenus/__init__.py:562`, `:105`): Path traversal via `vm.features['menu-items']` in `Appmenus.appicons_create()` / `template_for_file()` re-tints existing PNGs outside `icons_dir` — **known duplicate** (`ADV:21-LOW-dom0-appicons-path-traversal`, `#11324`, open PR `QubesOS/qubes-desktop-linux-common#84`), still unfixed in `r44` and `r43`.
- `LEAD Q44-G-0161-03` (`qubesappmenus/__init__.py:368`, `:229`, `:877`): Guest-controlled `.desktop` basename near `NAME_MAX` synced via default-allowed `qubes.SyncAppMenus` exceeds 255 bytes after `desktop_name()` adds `org.qubes-os.(vm|dispvm).<escaped_vm>.`, raising uncaught `OSError(ENAMETOOLONG)` and aborting `qvm-appmenus --update/--create --all` across all qubes (new; also in `r43`).
- `LEAD Q44-G-0161-04` (`qubesappmenus/__init__.py:428`, `:273`): Unbatched `xdg-desktop-menu` `install`/`uninstall` argv from guest-synced `qubes.SyncAppMenus` entries hits uncaught `OSError(E2BIG)` above `ARG_MAX` (breaking `appmenus_remove` before directory cleanup and aborting `--all`) or triggers `O(N^2)` shell CPU/menu exhaustion below `ARG_MAX` (new; also in `r43`).

### Medium Confidence (1)
- `LEAD Q44-G-0161-02` (`qubesappmenus/__init__.py:847`, `:485`, `:585`): Unvalidated `str(vm)` on `qvm-appmenus --remove` (`appmenus_remove`, `appicons_remove`, `shutil.rmtree(os.path.join(basedir, str(vm)))`) lets `..` recursively wipe `~/.local/share` while silently catching the final `FileNotFoundError` (exiting 0) and `.` wipe all qubes' appmenus; `.` and `..` are legal qrexec service arguments, though default policies do not expose `qubes.RemoveAppMenusFor` or `menu-remove-pending-for` directly to `@anyvm` (new; also in `r43`).

### Low Confidence (0)
- None.
