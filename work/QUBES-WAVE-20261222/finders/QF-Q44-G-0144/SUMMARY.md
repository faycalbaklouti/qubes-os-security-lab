# Audit Summary: Q44-G-0144

- **Chunk:** `Q44-G-0144` (`r44`, class `G`, `qubes-core-agent-linux/misc/qvm-features-request:1-117`)
- **Comparison tree (`r43`):** Identical (`+0/-0` lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 5 |
| `clean` | 5 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Summary

All 5 functions in `qubes-core-agent-linux/misc/qvm-features-request` (`is_active`, `is_chroot`, `FeatureRequestAction.__init__`, `FeatureRequestAction.__call__`, and `main`) are `clean` with respect to the Qubes OS cross-boundary threat model. The script is a non-setuid (`0755`) guest-side client running on the untrusted guest side of `guest -> dom0`; it writes `/features-request/<feature>` entries to the local guest QubesDB and invokes `qrexec-client-vm dom0 qubes.FeaturesRequest` with a static shell-free argv list. Under default Qubes policy, no peer qube, NetVM, USBVM, or stubdom can invoke `qvm-features-request` or `qubes.PostInstall`, and `dom0` independently validates all `/features-request/` entries in `qubes-core-admin/qubes/api/misc.py`. Minor intra-VM reliability quirks (`is_chroot` uncaught `FileNotFoundError` and full `stat_result` comparison, code-point vs UTF-8 length check at line 94, uncaught `qubesdb.Error` at line 98, unclosed `devnull` FD at line 101, mutable `default={}` at line 58) have no cross-boundary security impact.
