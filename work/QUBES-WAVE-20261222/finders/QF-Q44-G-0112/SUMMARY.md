# Audit Summary — Chunk Q44-G-0112

- **Chunk:** `Q44-G-0112` (tree `r44`, class `G`, 446 lines)
- **Files reviewed:**
  - `qubes-core-admin/qubes/ext/relay.py:1-65` (4 functions)
  - `qubes-core-admin/qubes/ext/services.py:1-275` (9 functions)
  - `qubes-core-admin/qubes/ext/supported_features.py:1-106` (2 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 15 |
| `clean` | 12 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 0 |

Lead-flagged functions in `LEDGER.tsv` (3):
- `ServicesExtension.supported_services` (`qubes/ext/services.py:224-275`)
- `SupportedFeaturesExtension.supported_features` (`qubes/ext/supported_features.py:34-74`)
- `SupportedFeaturesExtension.supported_rpc` (`qubes/ext/supported_features.py:76-106`)

## Leads Grouped by Confidence (2 total)

### High confidence (2)
- **LEAD Q44-G-0112-01** (`qubes-core-admin/qubes/ext/supported_features.py:81`, plus sibling handlers `supported_features.py:45` and `services.py:235`): Any untrusted AppVM/DispVM (via `supported-rpc.*`) or StandaloneVM/TemplateVM (via `supported-service.*` / `supported-feature.*`) can inject feature names containing `/`, `:`, or `@` via `qubes.FeaturesRequest`. On `r44`, `AbstractQubesAPI.__init__` and `_validate_feature_name` reject those characters, breaking `qvm-features <vm>`, `qvm-clone <vm>`, and preventing dom0 administrators from removing the poisoned feature via `qvm-features -D` / Admin API. **New** (not in `history.tsv` or open PRs).
- **LEAD Q44-G-0112-02** (`qubes-core-admin/qubes/ext/supported_features.py:102`, plus sibling handlers `supported_features.py:66` and `services.py:256`): Any untrusted AppVM/DispVM (via `supported-rpc.*`) or StandaloneVM/TemplateVM (via `supported-service.*` / `supported-feature.*`) can rotate fresh feature names across repeated `qubes.FeaturesRequest` calls to insert unbounded permanent entries into `r44`'s `Emitter._match_event_handlers` (`@functools.cache`, `maxsize=None`, `qubes/events.py:178-188`), exhausting dom0 `qubesd` memory until OOM even when staying strictly below the 1,024-key cap of open PR `QubesOS/qubes-core-admin#1023` (which covers only the single-request stall / `qubes.xml` bloat path). **New** `r44` cache-exhaustion path (single-call `qubes.xml` bloat overlaps open PR #1023).

### Medium confidence (0)
- None.

### Low confidence (0)
- None.
