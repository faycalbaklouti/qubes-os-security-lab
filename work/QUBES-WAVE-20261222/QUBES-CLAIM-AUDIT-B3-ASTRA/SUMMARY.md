# QUBES-CLAIM-AUDIT-B3-ASTRA Summary

## Model & Independence Disclosure

This audit lane was configured for `openai/gpt-6.3-astra`, which declined four consecutive attempts on this turn. The turn therefore executed on **`ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`)** via refusal fallback. Although every source file, harness script/log, `r43`/`r44` diff, and tracker record was verified fresh from disk, **this review does NOT provide cross-family independence** from Gemini 4 Neon's `<lanes>/QUBES-HARNESS-BATCH3/RESULTS.md`. A non-Gemini model family (Claude or GPT) is still required for cross-family sign-off.

## Verdict Totals (`8/8` Net-New Entries Audited)

- **`4` `confirmed-source`**: `Q44-G-0164-01` + `Q44-G-0164-02` (`[sec:low]`), `Q44-G-0167-01` (`[bug:low]`), `Q44-G-0162-01` (`[bug:mid]`), `Q44-G-0161-03` + `Q44-G-0161-04` (`[bug:low]`).
- **`2` `needs-live-verification`**: `Q44-G-0008-01` + `Q44-G-0008-03` (`[sec:low]`; `0008-03` alone `[bug:low]`), `Q44-G-0031-02` (`[bug:low]`).
- **`1` `code-note`**: `Q44-G-0083-02` (`[bug:low]`, partial duplicate + invalid mock harness).
- **`1` `duplicate`**: `Q44-G-0009-01` (`[sec:mid]`, missed duplicate of `GUID-01` / `XORG-X11-01`).
- **`0` `refuted`**.

## Key Audit Corrections & Downgrades

1. **Missed duplicate caught (`Q44-G-0009-01` -> `duplicate`, `[sec:mid]`):** Unfocused `EnterNotify` calling `XQueryKeymap()` (`xside.c:2489` / `r43:2235`) is already tracked and proven live on bare-metal Qubes OS 4.3.2 (`<lab-host>`, checks `G1A`–`G1F`) as `GUID-01` / `XORG-X11-01` in `<lanes>/EXP-INPUT-DIV-GUID-20261218/SUMMARY.md` and `docs/audits/input-diversion-2026-12-18.md`. Batch 3 missed it because the tracker doc withheld details pending non-Gemini verification and `history.tsv` lacked `XQueryKeymap`/`EnterNotify` terms. Its severity wording is also downgraded from "High-severity" to `[sec:mid]`.
2. **Invalid synthetic harness caught (`Q44-G-0083-02` -> `code-note`, `[bug:low]`):** Two of its three sub-defects (`surface->xen_refs` leak and Bochs VBE `16000x2097` `assert(data != NULL)`) are duplicates of `ADV:38` / `01b` and `ADV:30:32`. For the lone net-new `r44` item (missing `assert(surface->image != NULL)` before `pixman_image_set_destroy_function` in `0004:169-174`), `test_12_stubdom_display_surface.c` did not compile QEMU or `qubes-gui-agent-xen-hvm-stubdom` and fabricated an unreachable `linesize=1001` (real QEMU passes `linesize=0` on the `data == NULL` branch).
3. **Two harnesses skipped decisive runtime mechanics (`needs-live-verification`):**
   - `Q44-G-0008-01` (`[sec:low]`): `fetch_qubes_clipboard_using_qrexec()` genuinely omits the QSB-13/QSB-127 timestamp check, but acquires `inter_appviewer_lock(g, 1)` *before* `run_clipboard_rpc()` (`xside.c:1271`), so stalling the RPC does not trigger stale overwrite. Reachability depends on pre-stalling `qubes-guid` in `read_data()` before `KeyPress(T1)` dequeue, which `test_09` skipped by hardcoding `last_copy_xevent_time = 10000`. Also clarified that leftover `.image` bytes in `r44` are not pasted (`clipboard_holds_image()` checks `metadata.data_type`), and `0008-03` is a separate `r44`-only `[bug:low]` RAM pin.
   - `Q44-G-0031-02` (`[bug:low]`): `test_11` mocked `libvchan_t` with `read_ring_size = 65536` and skipped `qrexec-policy-daemon`. Live Xen verification is needed to confirm stock dom0 `libxenvchan_client_init()` accepts a guest-widened 64 KiB port-512 ring. Also corrected default policy scope: `90-default.policy` has no AppVM -> existing peer VM `allow` rule (only `TemplateVM` -> `sys-net`/`sys-whonix` via `UpdatesProxy`; AppVM -> peer requires opt-in/custom `allow` such as Split GPG or `sys-gui`). Should stay consolidated under open `#11377`.
4. **Honest triage & precondition corrections on `confirmed-source` items:**
   - `Q44-G-0162-01` (`[bug:mid]`, default `@anyvm dom0 allow` ReDoS + 3.9x UCS-4 RAM amplification) and `Q44-G-0167-01` (`[bug:low]`, opt-in Split GPG deadlock pinning `MAX_FDS=256` qrexec slots via `libqrexec/process_io.c:393` `waitpid`) are strictly availability/DoS (`bug`, never `sec`).
   - `Q44-G-0161-03` + `Q44-G-0161-04` (`[bug:low]`) do not affect standard AppVMs (filtered by dom0-owned `menu-items` at `__init__.py:359-365`), and `qvm-remove` still deletes the VM (`qubesappmenusext/__init__.py:101` catches `CalledProcessError`) while stranding `~/.local/share/qubes-appmenus/<vm>/`.
   - `Q44-G-0164-01` + `Q44-G-0164-02` (`[sec:low]`) hold up cleanly in source for opt-in classic Split GPG under documented `allow` policy, with live qrexec-RTT race verification still open for `0164-02`.
