VERDICT: accept

Independent cross-family code review by `ai-gateway/gemini/gemini-4-neon` (`xhigh`) of `R/OPS-SYNC-XENWAVE-20261222/` (`openai/gpt-6.3-astra`), which stages 13 Xen per-file wave and model-routing file mappings in `ops_sync.py`.

## 1. Diff Against Live `ops_sync.py` — PASS

- **Live base match:** `/srv/qubes-lab/tracker/ops/tools/ops_sync.py` (commit `8e05332a133375fc750b30d441e815880ae90b85`, 1,127 lines, SHA-256 `f7f245585251ffdf94aed4d4311f7a9bb00749cab96526497a04529d05d053a2`) is byte-identical to `R/OPS-SYNC-XENWAVE-20261222/base/ops_sync.py`.
- **Staged diff:** `diff -u` against `R/OPS-SYNC-XENWAVE-20261222/staged/ops_sync.py` (1,140 lines, SHA-256 `99681b5e25191c61ab40997a41438938b3173c0b343fababa648eeae04462a65`) shows **exactly +13 added lines, 0 deleted lines, and 0 modified lines** across two hunks in `FILES` (lines 124 and 168):
  - `ops/tools/`: `test_model_routing.py`, `xenwave_coverage.py`, `xenwave_prompts.py`, `xen-AGENTS.md`
  - `ops/state/`: `xenlab.queue`, `xenqi.queue`, `xenwave.queue`, `xenwave-chunks.tsv`, `xenwave-onego.tsv`, `xenwave-secondpass.json`, `xenwave-variant-gaps.json`, `xenwave.main.held`, `xenwave.pilot.held`
- **Structural checks:**
  - AST inspection (`ast.parse`) confirms 0 duplicate dictionary keys in `base/ops_sync.py` and `staged/ops_sync.py`.
  - All 13 destination paths are unique in `FILES.values()`, absent from `ops_sync.REMOVE`, not matched by `/srv/qubes-lab/tracker/.gitignore` (`git check-ignore -v` produced 0 matches), and not yet present in `/srv/qubes-lab/tracker`.
  - `diffs/ops_sync.diff` (SHA-256 `346a8acbf5f42da0d150caa6010e45cbdc4d5bb272671d07a8597d4ed239d344`) passes `git apply --check --whitespace=error` against live `/srv/qubes-lab/tracker/ops/tools/ops_sync.py`, produces a byte-identical copy of `staged/ops_sync.py`, and passes `git apply --check --reverse`.
  - `py_compile.compile(..., doraise=True)` passes cleanly on both `staged/ops_sync.py` and `staged/test_ops_sync_xenwave.py` (Python 3.12.3).

## 2. Leak, Scrubbing, and `public_scan.py` Audit — PASS (with workstation pre-push check for 4 unavailable files)

### Verified snapshots (9 of 13 files)

Snapshots for 9 mapped files were located and independently audited on `aws2` and `aws`:

| Mapped file | Export path | Audited snapshot | Bytes | `scrub()` delta | `public_scan.py` |
|---|---|---|---:|---|---|
| `test_model_routing.py` | `ops/tools/test_model_routing.py` | `/srv/lanes/MODEL-ROUTING-BEDROCK-20261222/staged/test_model_routing.py` (`b671a35f183a`) | 11,621 | 0 | 0 hits |
| `xenwave_coverage.py` | `ops/tools/xenwave_coverage.py` | `/srv/lanes/xenwave/orchestrator/coverage-fix3/xenwave_coverage.py` (`f68a3ddba8bd`) | 34,362 | 0 | 0 hits |
| `xenwave_prompts.py` | `ops/tools/xenwave_prompts.py` | `/srv/lanes/XEN-FOLLOWUPS-FIX3-20261221/scratch/patchcheck/xenwave_prompts.py` (`bfd1c4a9c5b3`) | 23,485 | 0 | 0 hits |
| `xen-AGENTS.md` | `ops/tools/xen-AGENTS.md` | `/srv/lanes/EXP-U56/notes/xen-AGENTS.md` (`902881ff5b89`) | 25,101 | 0 | 0 hits |
| `xenlab.queue` | `ops/state/xenlab.queue` | `/srv/lanes/XEN-FOLLOWUPS-FIX3-20261221/scratch/patchcheck/xenlab.queue` (`4c505330812c`) | 4,751 | 0 | 0 hits |
| `xenwave.queue` | `ops/state/xenwave.queue` | `/srv/lanes/XEN-FOLLOWUPS-FIX3-20261221/scratch/patchcheck/xenwave.queue` (`adaed60cadb9`) | 62,141 | 0 | 0 hits |
| `xenwave-chunks.tsv` | `ops/state/xenwave-chunks.tsv` | `/srv/lanes/XEN-FOLLOWUPS-FIX3-20261221/scratch/patchcheck/xenwave-chunks.tsv` (`5ce1e776d7ac`) | 52,298 | 0 | 0 hits |
| `xenwave-onego.tsv` | `ops/state/xenwave-onego.tsv` | `/srv/lanes/XEN-FOLLOWUPS-FIX3-20261221/scratch/patchcheck/xenwave-onego.tsv` (`4e16b7bfd247`) | 1,581 | 0 | 0 hits |
| `xenwave-secondpass.json` | `ops/state/xenwave-secondpass.json` | `/srv/lanes/XEN-FOLLOWUPS-FIX3-20261221/scratch/patchcheck/xenwave-secondpass.json` (`61207dd52ee3`) | 2,801 | 0 | 0 hits |

- Direct regex and content inspection across all 9 files found 0 secrets/tokens/keys, 0 private or public IPv4/IPv6 addresses, 0 AWS/OVH/Hetzner hostnames or resource IDs, 0 DispVM names, 0 cost/invoice strings, 0 non-public emails (only `security@xenproject.org` and `xen-devel@lists.xenproject.org` in `xen-AGENTS.md`, both allow-listed in `public_scan.py`), 0 personal identifiers, and 0 binary/NUL bytes; all sizes are well below `public_scan.MAX_BLOB` (4,000,000 bytes).
- `ops_sync.scrub()` leaves all 9 files byte-identical, confirming no unintended mangling of shell positional parameters (`$1`-`$5`), JSON keys, or TSV fields.
- `public_scan.py` on the git tree of the 9 scrubbed files returned exit `0`: `scanned 9 text files under ops/ at a0e776f4f66a7b50bda71edd27f6593ee8fa2e12: 0 hits`.
- `staged/ops_sync.py` and `staged/test_ops_sync_xenwave.py` also passed `scrub()` unchanged and `public_scan.py` with `0 hits` (`scanned 2 text files under ops/ at 5fea595640aaf3a4d0ef55ea6080fa954802b4a5: 0 hits`).
- Paths in these files (`/home/user/sec/ledger/...`, `/srv/lanes/...`, `/srv/qubes-lab/...`) and public SSH aliases (`aws`, `aws2`, `lanes4`) match existing published tools and queues under `ops/tools/` and `ops/state/`.

### Workstation-only files unavailable on `aws`/`aws2` (4 of 13 files)

Deep searches across `/srv/qubes-lab` on `aws` and `/srv/lanes` on `aws2` confirmed no snapshots exist for:

- `xenqi.queue`
- `xenwave-variant-gaps.json`
- `xenwave.main.held`
- `xenwave.pilot.held`

Per tracker references (`ops/omo/omo-always-on.json`, `ops/memory/reference/omo-orchestration-facts.md`, `ops/memory/notes/facts/2026-12.md`), `xenqi.queue`, `xenwave.main.held`, and `xenwave.pilot.held` are `lane_queue.py` queue files (same line format as `xenwave.queue` and `xenlab.queue`). No schema or copy of `xenwave-variant-gaps.json` is mirrored on `aws` or `aws2`.

Because all 13 destinations are under `ops/tools/` or `ops/state/` (never `skills/`), live `ops_sync.py` runs full scrubbing (`own_pattern()` + `SCRUB_IDS` + `SCRUB_ADDR` + `_global_ip`), fail-closed `public_scan.py --path ops/`, and `gate_push.py` exact-secret scanning before any push. However, `ops_sync.scrub()` and `public_scan.py` do not strip arbitrary RFC 1918 addresses outside `172.31.*` and `own_pattern()`, nor do these files pass through `PRIVATE_FILTERED` (`drop_private()`). Before the first live push after installing the patch on the workstation, inspect these 4 live files (especially `xenwave-variant-gaps.json`) and run both `test_ops_sync_xenwave.py --scan-copy <ledger-copy>` and `python3 ops_sync.py --check`.

## 3. Test Execution, `py_compile`, and Provenance — PASS

- **Path note:** The test script is staged at `R/OPS-SYNC-XENWAVE-20261222/staged/test_ops_sync_xenwave.py` (inside `staged/`, not at the lane root) so `import ops_sync` resolves to `staged/ops_sync.py` ahead of `PYTHONPATH=../base`.
- **Import resolution verified:** Confirmed both `ops_sync.__file__` and `test_ops_sync.ops_sync.__file__` resolve to `R/OPS-SYNC-XENWAVE-20261222/staged/ops_sync.py`.
- **Green test run on `aws` (`xenlab`, boot ID `843bd23c-1911-4b25-977e-80b053fa9928`):**
  `cd R/OPS-SYNC-XENWAVE-20261222/staged && GIT_MASTER=1 PYTHONPATH=../base python3 -B test_ops_sync_xenwave.py -v` -> **Ran 42 tests in 1.575s, OK** (2 `XenWaveExportTest` + 32 `test_ops_sync` + 8 `test_public_scan`, exit 0).
- **Red check against unpatched `base/ops_sync.py`:** Ran in a temporary directory on `aws` -> **Ran 42 tests in 1.572s, FAILED (failures=13)**, failing cleanly on all 13 new mapping subtests with 0 errors.
- **`--scan-copy` control checks on `aws2` (`qubes-lab-aws2`, boot ID `e8ad5338-df7d-4ce8-b79d-67546ebeb636`):**
  - Incomplete directory (9/13 files): exited `1` (`Missing snapshot files: xenqi.queue, xenwave-variant-gaps.json, xenwave.main.held, xenwave.pilot.held`).
  - Complete 13/13 clean directory (9 snapshots + 4 clean placeholders): exited `0` (`scanned 13 text files under ops/ at 2ad8526f5128f1d959e26efa48a12812f8239a69: 0 hits`).
  - Complete 13/13 directory with synthetic `ghp_...` token in `xenwave-variant-gaps.json`: exited `1` (`github-token\tops/state/xenwave-variant-gaps.json:1`).
- **GPT 6.3 Astra provenance verified:**
  - `/srv/lanes/OPS-SYNC-XENWAVE-20261222/lane.conf`: `openai/gpt-6.3-astra high`
  - `/srv/lanes/OPS-SYNC-XENWAVE-20261222/exit.code`: `0` (`2026-12-22T19:03:46Z` to `2026-12-22T19:13:48Z`)
  - `/srv/lanes/OPS-SYNC-XENWAVE-20261222/out.jsonl` (19,456 lines): **55/55 assistant turns strictly on `openai/gpt-6.3-astra`** (54 `toolUse`, 1 `stop`, 0 `error`, 0 `model_change`, 0 fallbacks).
- **Reviewer provenance (cross-family):** `/srv/lanes/OPS-SYNC-XENWAVE-REV-20261222` (`lane.conf`: `ai-gateway/gemini/gemini-4-neon xhigh`, `PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`) ran 100% of assistant turns on Gemini 4 Neon with 0 `model_change` events and 0 fallbacks.

## Non-Blocking Apply Notes

1. **Apply the diff rather than copying `staged/ops_sync.py` directly:** `/srv/qubes-lab/tracker/ops/tools/ops_sync.py` is a scrubbed export (mode `0755`), while `staged/ops_sync.py` has mode `0644`. Apply `diffs/ops_sync.diff` against the live workstation `ops_sync.py` so file permissions and any unscrubbed workstation-only differences are preserved or surfaced immediately.
2. **Run workstation pre-push checks:** Before pushing, inspect the 4 workstation-only files (`xenqi.queue`, `xenwave-variant-gaps.json`, `xenwave.main.held`, `xenwave.pilot.held`), run `test_ops_sync_xenwave.py --scan-copy <ledger-copy>`, and run `python3 ops_sync.py --check` (which additionally loads `own_pattern()` with `.extra-scrub-ips` and `aws`'s `hostname -I`).
3. **Documentation follow-up:** When installing on the workstation, check whether `ops/RESUME.md` should note the newly backed-up Xen wave scripts and state files per workspace rule Section 5 (out of scope for this `ops_sync.py`-only staging lane).

Models used: independent cross-family code review, diff/AST verification, scrubbing and `public_scan.py` audit, test/red-check/`py_compile` execution, transcript provenance check, and review notes by `ai-gateway/gemini/gemini-4-neon` (`xhigh`; 100% of assistant turns in this lane, 0 fallbacks). Reviewed lane provenance: `OPS-SYNC-XENWAVE-20261222` by `openai/gpt-6.3-astra` (`high`; 55/55 assistant turns, 0 fallbacks).
Written with AI assistance: Gemini 4 Neon performed the independent cross-family review without manual human review.
