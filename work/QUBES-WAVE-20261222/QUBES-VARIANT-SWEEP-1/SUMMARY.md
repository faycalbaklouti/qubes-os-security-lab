# QUBES-VARIANT-SWEEP-1 Summary

Completed the Phase 4 semantic (`qubesidx.py`) and syntactic (`rg`) variant sweep across all **29 net-new reproduced findings** from `QUBES-HARNESS-BATCH1` (10), `QUBES-HARNESS-BATCH2` (11), and `QUBES-HARNESS-BATCH3` (8), covering all **14 Qubes TCB repositories** in `<lanes>/qubeswave/trees/r44/` and **11 mirrored repositories** in `<lanes>/qubeswave/trees/r43/`.

## Top-Line Accounting
- **Parent findings swept:** `29/29`
- **Confirmed `NEW-VARIANT`s (absent from both `ALL-LEADS.tsv` [572 leads] and `history.tsv` [635 entries]):** **`8`** (`VAR-01` through `VAR-08`)
- **Parents yielding `NEW-VARIANT`s:** `7/29` (`Q44-G-0097-01`, `Q44-G-0010-05`, `Q44-G-0131-04`, `Q44-G-0129-02` [2 variants], `Q44-G-0020-04`, `Q44-G-0164-01+02`, `Q44-G-0009-01`)
- **Parents with sibling hits already covered in `ALL-LEADS.tsv`:** `16/29` (notably `admin.pool.volume.List` leaking hidden VMs matched `Q43-D-0053-07`; all risky `run_service_for_stdio` callers matched `Q44-G-0137-01`, `Q44-G-0105-02`, `Q44-G-0111-01`, `Q44-G-0141-01`, `Q44-G-0132-07`, `Q44-G-0020-02`, `Q44-G-0076-04`, `Q44-G-0163-02`; `qubesimgconverter` `gm` calls matched `Q44-G-0064-01..03`)
- **Parents with no unspotted sibling variants:** `6/29`

## Ranked New Variants Discovered

| `variant_id` | Parent Lead | Repo & Location | `r44` / `r43` | Summary |
|---|---|---|---|---|
| `VAR-02` | `Q44-G-0009-01` | `qubes-gui-daemon/gui-daemon/xside.c:2966` (`process_xevent_xembed`) | `yes` / `yes` (`r43:2712`) | Third `XQueryKeymap()` -> `MSG_KEYMAP_NOTIFY` call site missed by `Q44-G-0009-01/02`: leaks full live 256-bit X server keymap on `XEMBED_FOCUS_IN`. |
| `VAR-04` | `Q44-G-0131-04` | `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:122` (`DVMTemplateMixin.on_domain_loaded`) | `yes` / `yes` (`r43:122`) | Calls `self.app.save()` mid-`Qubes.load()`, wiping `<volume-config>` to `<volume-config/>` for alphabetically-later VMs (strips `ephemeral=True` & custom pool/size settings on **both R4.3 and R4.4**, unlike `r44`-only parent). |
| `VAR-03` | `Q44-G-0164-01+02` | `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:615,953` (`request_timer`, `command_PKDECRYPT`) | `yes` / `yes` | `command_PKDECRYPT` authorizes before `INQUIRE CIPHERTEXT` (allowing parked connections to decrypt arbitrarily past the 300s timer with zero prompt/alert), and `request_timer` compares non-monotonic `time.time()` against `st_mtime` (bypassable on backward clock step even at `delay=0`). |
| `VAR-01` | `Q44-G-0010-05` | `qubes-app-linux-split-gpg/src/gpg-common.c:145,209,230` (`validate_utf8_char`) | `yes` / `yes` | Verbatim copy of `xside.c:3365`: accepts C1 controls (`U+0080..009F`) and Unicode Bidi overrides (`RLO`/`RLI`) in VaultVM `gpg` CLI arguments and omits `total_size = 4` in `case 0xF4:`. |
| `VAR-05` | `Q44-G-0020-04` | `qubes-core-admin/qubes/ext/relay.py:50` (`Relay.on_property_set`) | `yes` / `yes` (`r43:50`) | Never deletes `/remote/<vm>` from `oldvalue.untrusted_qdb` when `relayvm` is reassigned/reset or on `domain-delete`. |
| `VAR-06` | `Q44-G-0129-02` | `qubes-core-admin/qubes/ext/relay.py:26,60` (`Relay.on_property_set`, `on_domain_init_load`) | `yes` / `yes` (`r43:26,60`) | Dotted `relayvm` name crashes `Tags.add("relayvm-...")` mid-update (poisoning `relayvm` for next `save()`/`Qubes.load()`); `on_domain_init_load` fails to prune stale/extra `relayvm-*` tags when `relayvm=None` or coexisting tags exist. |
| `VAR-07` | `Q44-G-0129-02` | `qubes-core-admin/qubes/api/admin.py:1734,1782` (`vm_create`, `create_disposable`) | `yes` / `yes` (`r43:1312,1351`) | Dotted caller VM name crashes `Tags.add("created-by-...")` outside `vm_create` rollback (leaking ghost VM without volumes) and after `DispVM.from_appvm` (leaking untagged orphaned DispVM). |
| `VAR-08` | `Q44-G-0097-01` | `qubes-core-admin/qubes/api/__init__.py:263` (`QubesAPI.list_methods`) | `yes` / `no` | `r44`-only unbounded `@functools.cache` (`maxsize=None`) permanently caches `[]` for arbitrary unknown method strings sent to `qubesd` sockets (`qubes`-group / socket-level DoS). |

## Verification & Hygiene
- Source-bound defensive verification checks were executed against real `r44` code for `VAR-01`, `VAR-03`, `VAR-04`, `VAR-05`, `VAR-06`, `VAR-07`, and `VAR-08` (and direct `r44`/`r43` line-level verification for `VAR-02`); verbatim outputs are recorded in `VARIANTS.md`.
- `<lanes>/qubeswave/trees/` remained strictly read-only throughout the sweep.
- Deliverables written to `<lanes>/QUBES-VARIANT-SWEEP-1/`: `VARIANTS.md`, `NEW-VARIANTS.tsv`, `SUMMARY.md`, and `STATUS`.
