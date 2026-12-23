# Audit Summary: Chunk `Q43-D-0098`

- **Chunk:** `Q43-D-0098` | tree `r43` | class `R43D` | `qubes-desktop-linux-common/qubesappmenus/__init__.py:1-870`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0098 LEDGER.tsv` -> `OK Q43-D-0098 rows=33` (exit `0`)

## Function Verdict Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 33 |
| `clean` | 28 |
| `lead` | 4 |
| `unreachable` | 1 |
| `not-built` | 0 |

Unreachable function: `Appmenus._old_directory_path` (`qubesappmenus/__init__.py:473-476`, zero callers in `r43` and `r44`).

Lead functions mapped to 3 consolidated findings in `FINDINGS.md`:
- `Appmenus.template_for_file` (`:105-111`) and `Appmenus.appicons_create` (`:509-558`) -> `LEAD Q43-D-0098-01`
- `Appmenus._appmenus_create_onedir` (`:327-459`) -> `LEAD Q43-D-0098-02`
- `main` (`:795-866`) -> `LEAD Q43-D-0098-03`

## Leads Grouped by Confidence

### High confidence
- **`LEAD Q43-D-0098-01`** (`qubesappmenus/__init__.py:538`, `:105-111`) — Path traversal in `appicons_create()` / `template_for_file()` via unvalidated `menu-items` entries containing `/` or `../` allows reading and re-tinting/overwriting PNGs outside the qube's `apps.icons` directory. **Duplicate status:** already reported (`QubesOS/qubes-issues#11324`, open PR `QubesOS/qubes-desktop-linux-common#84`, `ADV:21-LOW-dom0-appicons-path-traversal`), still unmerged in both `r43` and `r44`.

### Medium confidence (high code confidence, precondition-bounded default-config reachability)
- **`LEAD Q43-D-0098-02`** (`qubesappmenus/__init__.py:367`, `:428-454`) — Unchecked guest `.desktop` filename length after `desktop_name()` prefix expansion (`ENAMETOOLONG`) and unbatched `xdg-desktop-menu` argv (`E2BIG` / `O(N^2)` shell CPU stall) via `@anyvm`-allowed `qubes.SyncAppMenus`. Uncaught `OSError` aborts `appmenus_update` and `qvm-appmenus --all --update` for remaining qubes. **Duplicate status:** new (not in `history.tsv` or `ref/tracker/`). Affects both `r43` and `r44`. Default-config trigger requires a qube without `menu-items` set (e.g., StandaloneVM or unwhitelisted VM).
- **`LEAD Q43-D-0098-03`** (`qubesappmenus/__init__.py:825`) — `main()` in `--remove` mode skips VM name validation and passes raw `str(vm)` directly to `shutil.rmtree(os.path.join(basedir, str(vm)))` (and `appmenus_remove` / `appicons_remove`). Passing `..` deletes all of `$XDG_DATA_HOME` (`~/.local/share`), and `.` deletes all `qubes-appmenus`. Reachable across a trust boundary via `menu-remove-pending-for` (missing from `PROHIBITED_FEATURES`) + `AppmenusExtension.on_domain_start` (`qubesappmenusext/__init__.py:232-238`) when a delegated admin/GuiVM or paranoid backup-restore DispVM sets `menu-remove-pending-for` on a VM that starts with `qubes-desktop-linux-common` installed. **Duplicate status:** new (`shutil.rmtree` traversal in `main --remove` not previously reported). Affects both `r43` and `r44` (and `r44`'s new `_remove_menu_files` also embeds unescaped `vm_name` in its legacy filename branch).

### Low confidence
- None.

## Notable Non-Security / Out-of-Chunk Observations
- `DispvmNotSupportedError.__init__` (`__init__.py:54-58`): `super().__init__(msg)` is nested inside `if msg is None:` (minor bug, no security impact).
- `_appmenus_create_onedir` (`__init__.py:375-382`): entries raising `DispvmNotSupportedError` (such as `qubes-start.desktop`) are unlinked at `:378` but remain in `target_appmenus` at `:380-382`, causing `xdg-desktop-menu install` to fail when `force=True`.
- `qubesappmenusext/__init__.py:107` (outside this chunk): when a target VM lacks `supported-rpc.qubes.RemoveAppMenusFor`, `remove_appmenus()` passes unquoted `vm_name` (including attacker-controlled `menu-remove-pending-for` values) to `guivm.run_for_stdio("qvm-appmenus --remove --quiet -- " + vm_name)`.
