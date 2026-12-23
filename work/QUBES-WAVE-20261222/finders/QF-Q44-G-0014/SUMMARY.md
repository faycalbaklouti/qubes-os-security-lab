# Summary: Chunk Q44-G-0014

- **Chunk**: `Q44-G-0014` (`r44`, class `G`, `qubes-gui-daemon/gui-daemon/xside.h:1-373`)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`)
- **Ledger counts**:
  - Total functions: `1`
  - `clean`: `1` (`put_shm_image`, lines 317-347)
  - `lead`: `0`
  - `unreachable`: `0`
  - `not-built`: `0`
- **Leads by confidence**:
  - High: `0`
  - Medium: `0`
  - Low: `0`
- **Comparison (`r43` vs `r44`)**: Checked `diff -u` of `xside.h` between `r43` (360 lines) and `r44` (373 lines). The delta adds only clipboard-image definitions (`QUBES_CLIPBOARD_IMAGE_FILENAME`, `QREXEC_PRELUDE_CLIPBOARD_PASTE_{TEXT,IMAGE}`, `QREXEC_EVAL_GUI_CLIPBOARD_PASTE_{TEXT,IMAGE}`, `enum clipboard_data_type`, `clipboard_image_buffer_size`, and `struct clipboard_metadata` image fields), all verified against `xside.c`, `90-default-gui-daemon.policy`, and `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py`. `put_shm_image` and all `ASSERT_*` macros are unchanged apart from line-number shifts.
- **Verification**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0014 LEDGER.tsv` passed (`OK Q44-G-0014 rows=1`, exit `0`).
