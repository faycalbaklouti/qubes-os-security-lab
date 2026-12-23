# Audit Summary — Chunk `Q44-S-0010`

- **Chunk:** `Q44-S-0010` (tree `r44`, class `S`, 162 lines)
- **Files audited:**
  - `qubes-linux-utils/dracut/full-dmroot/module-setup.sh:1-26` (identical in `r43`)
  - `qubes-linux-utils/dracut/full-dmroot/qubes_cow_setup.sh:1-136` (identical in `r43`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0010 LEDGER.tsv` -> `OK Q44-S-0010 rows=5` (exit 0)

## Counts

| Metric | Count |
| --- | --- |
| Total functions | 5 |
| `clean` | 5 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Conclusion

All five functions across `module-setup.sh` (`check`, `depends`, `install`) and `qubes_cow_setup.sh` (`<script-main>`, `die`) are clean under the Qubes OS cross-boundary threat model. The dracut module is gated off on dom0 via `/usr/share/qubes/marker-vm`, and `qubes_cow_setup.sh` additionally checks `/proc/cmdline` for `root=[^ ]*dmroot`; it executes solely inside a booting guest VM's own initramfs against its dom0-provisioned `xvda` and `xvdc` block devices, with partition discovery scoped to `/sys/block/xvda/xvda*/uevent`.
