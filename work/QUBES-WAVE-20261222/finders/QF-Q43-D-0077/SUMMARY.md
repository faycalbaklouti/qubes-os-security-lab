# Audit Summary — Chunk Q43-D-0077

- **Chunk:** `Q43-D-0077` (`tree r43`, `class R43D`, `qubes-core-admin/qubes/vm/__init__.py:1-743`, 743 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0077 LEDGER.tsv` -> `OK Q43-D-0077 rows=40` (exit 0)

## Exact Function Counts

| Category | Count |
|---|---|
| Total functions | 40 |
| `clean` | 37 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High confidence (1)
- **LEAD Q43-D-0077-01** (`qubes-core-admin/qubes/vm/__init__.py:614`, `LocalVM._qdb_watch_reader`): Any running untrusted guest under default Qubes OS settings can trigger unthrottled synchronous QubesDB watch callbacks in dom0 `qubesd`'s single-threaded `asyncio` loop by writing `/qubes-block-devices` (or `/qubes-usb-devices`), amplifying each write into `O(M)` synchronous libvirt `XMLDesc()` RPCs, `O(N)` synchronous QubesDB `list()` round-trips (`O(N^2)` linked-list scan in `qubesdb-daemon`), and `admin.Events` fan-out while growing `qubesdb-daemon`'s unbounded `client->write_queue` (present in both `r43` and `r44`, new vs `history.tsv`). Also in `r43` only, the broad `except qubesdb.DisconnectedError:` around `self.fire_event(...)` erroneously tears down `_qdb_connection_watch` if a handler raises `DisconnectedError` (fixed in `r44`).

### Medium confidence (1)
- **LEAD Q43-D-0077-02** (`qubes-core-admin/qubes/vm/__init__.py:88`, `validate_name`): Permits creating a qube named `"Dom0"` in `r43` (fixed upstream in `r44` commit `f6db1ba8cf85cdb680ba7bcf43f92b56d5065ae4`; cross-repo variant in `qubes-linux-utils/qrexec-lib/qube-name.c` still permits `"Dom0"` in both `r43` and `r44`). Does not bypass case-sensitive qrexec policy, but enables UI/user-confusion spoofing via paranoid backup restore or delegated admin creation.

### Low confidence (1)
- **LEAD Q43-D-0077-03** (`qubes-core-admin/qubes/vm/__init__.py:197`, `Tags.validate_tag` / `Tags.add`): Accepts empty string `""` in `r43` (fixed in `r44` for `Tags.validate_tag` by commit `4eb433c1e908e4ba717351d078defdabf306aff8`, though `Tags.add` still lacks an empty-string check in `r44`) and raises raw `ValueError` instead of `QubesInvalidTagError`, allowing an authorized `admin.vm.tag.Set` caller (e.g., paranoid restore) to inject an empty tag that cannot be removed through standard `admin.vm.tag.Remove` until `qubesd` restarts.

## Non-Security / Already-Tracked Notes
- Dotted VM names in `validate_name` (`:79`) breaking `qubesd` restart when used as GuiVM/AudioVM: already tracked in `ADV:11-LOW`.
- Unhandled `ValueError`/`KeyError` on malformed `"label-..."` in `setter_label` (`:104`, cleaned up in `r44`) and closed handle left on `LocalVM.start_qdb_watch` (`:647`, fixed in `r44`): dom0-internal reliability edge cases without cross-boundary security impact.
- Protected tag enforcement gap for `backup-restore-mgmt`: lives in `qubes/ext/admin.py` and is already tracked in `ADV:02-MEDIUM` (`qubes-core-admin#1032`).
