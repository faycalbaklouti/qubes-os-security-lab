# Summary: Q44-G-0062 (`qubes-linux-utils/gptfixer/gpt.c:1-867`)

- **Chunk:** `Q44-G-0062` (`r44`, class `G`, `qubes-linux-utils/gptfixer/gpt.c:1-867`)
- **Comparison tree (`r43`):** byte-for-byte identical to `r44`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0062 LEDGER.tsv` -> `OK Q44-G-0062 rows=19` (exit 0)

## Function Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 19 |
| `clean` | 19 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Key Audit Conclusion

No cross-boundary security defects were found in `qubes-linux-utils/gptfixer/gpt.c:1-867` under Qubes OS defaults:

- `gptfix` is packaged only in `qubes-kernel-vm-support` and runs exclusively inside a guest VM's own initramfs on `/dev/xvda` (`dracut/simple/init.sh:32`, `dracut/full-dmroot/qubes_cow_setup.sh:59`). It never runs in `dom0`, `GuiVM`, `VaultVM`, `NetVM`/`ProxyVM`, `stubdom`, or on peer/USB attached block devices under Qubes OS defaults.
- All 19 functions are free of memory corruption (buffer overflow/underflow, OOB read/write, UAF, double-free, format strings, and uninitialized pointer leaks to disk).
- Five non-security intra-VM functional/reliability parser defects (backup `MyLBA != sector_offset` missing `return 0` at `gpt.c:512-514`, `err(EXIT_SUCCESS)` on `pread64` error at `gpt.c:683`, missing `StartingLBA > EndingLBA` check at `gpt.c:705-714`, unchecked `sectors < 6` before `check_gpt_header:493`, and extended `HeaderSize > 92` CRC mismatch / 4096B->512B `assert` abort at `gpt.c:506,521,445,789`) were verified and documented in `CHECKLIST.md` and `FINDINGS.md`; all five are already recorded outside the Qubes security threat model in `/srv/lanes/qubeswave/ref/tracker/`.
