# Audit Summary: Q44-G-0106

- Chunk: `Q44-G-0106` (`r44`, class `G`, `qubes-core-admin/qubes/api/admin.py:2658-2774`, 117 lines)
- Model: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts
- Total functions: 4
- clean: 4
- lead: 0
- unreachable: 0
- not-built: 0

## Leads by Confidence
- high: 0
- medium: 0
- low: 0

## Outcome
All four `QubesAdminAPI` endpoints (`vm_stats`, `vm_current_state`, `vm_notes_get`, `vm_notes_set`) are denied to untrusted qubes under Qubes OS default policies, validate arguments/destinations/payloads before side effects, enforce per-VM stats filtering in `r44` (`qubes/ext/admin.py:177-190`, fixing `r43` `ADV:89`), and sanitize notes with `libqubes-pure`. No cross-boundary security leads were found.
