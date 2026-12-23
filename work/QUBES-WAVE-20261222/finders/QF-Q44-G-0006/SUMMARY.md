# Audit Summary: Q44-G-0006

- **Chunk**: `Q44-G-0006` (`r44`, class `G`, 449 lines, 4 files: `qubes-gui-daemon/gui-daemon/png.c`, `png.h`, `trayicon.c`, `trayicon.h`; identical to `r43`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)
- **Ledger check**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0006 LEDGER.tsv` -> `OK Q44-G-0006 rows=13` (exit 0)

## Function Counts
- **Total functions**: 13
- **clean**: 10
- **lead**: 2
- **unreachable**: 0
- **not-built**: 1 (`png.c:main`, guarded by `#ifdef MAIN`)

## Leads Grouped by Confidence

### High confidence (2)
- **`LEAD Q44-G-0006-01`** (`qubes-gui-daemon/gui-daemon/trayicon.c:247`, `tint_tray_and_update`): In default `trayicon_mode = tint`, an untrusted guest (`guest -> dom0/GuiVM`) can trigger up to `384 MiB` Xorg `Pixmap` allocation and full-image `put_shm_image()` blits per 28-byte `MSG_SHMIMAGE` (plus up to `384 MiB` `XGetImage`/`XPutImage` and 100.6M HLS ops while unembedded `is_docked == 1`), stalling/OOM-ing shared dom0/GuiVM Xorg, and `XGetImage()` is dereferenced at `trayicon.c:262` without a `NULL` check. Unfixed in `r44` and `r43`; previously recorded in internal tracker (`EXP-U10` finding-02 / held proof, and `ADV:43-LOW` for `XGetImage` NULL check), no upstream PR opened.
- **`LEAD Q44-G-0006-02`** (`qubes-gui-daemon/gui-daemon/trayicon.c:78`, `fill_tray_bg_and_update`): Same unbounded full-image Xorg `Pixmap` allocation, full-image SHM blit, up to `12.6 MiB` `calloc` mask allocation, and unchecked `XGetImage()` NULL dereference (`trayicon.c:91`) in optional `trayicon_mode = bg`. Unfixed in `r44` and `r43`; same tracker status as `Q44-G-0006-01`.

### Medium confidence (0)
- None.

### Low confidence (0)
- None.

## Non-Cross-Boundary Observations (Clean under Cross-Boundary Threat Model)
- `png.c:load_png` (`png.c:11-129`): Called once at startup from `xside.c:743` on trusted dom0/GuiVM `-i` path (no guest input). Latent `static uint32_t *data` double-free hazard if ever called twice and pre-decode `png_read_png()` before `128x128` check; also executes before `setuid()` drop in setuid-root `qubes-guid` (intra-dom0 local `qubes` group only, already recorded in `ADV:27-LOW-LOCAL` and `ADV:43-LOW`).
