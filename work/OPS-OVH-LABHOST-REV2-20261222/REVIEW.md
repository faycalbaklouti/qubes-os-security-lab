VERDICT: accept

Independent second-family re-review of `R/OPS-OVH-LABHOST-FIX2-ASTRA/` (`ops_sync.py`, `egress_allow.py`, `test_ops_sync.py`, and `test_egress_allow.py`), conducted on `ai-gateway/gemini/gemini-4-neon` (xhigh).

All three required changes from `R/OPS-OVH-LABHOST-REV-20261222/REVIEW.md` are cleanly implemented, covered by targeted unit tests, and verified against the real workstation `egress_fakes.py`. `PATCH.diff` reproduces all four files in `out/` byte for byte from `R/OPS-OVH-LABHOST-FIX-20261221/src/`, all 157 tests across the seven test modules pass unprivileged as `nobody`, and both `public_scan.py` versions report 0 hits. No blocking issues remain; the four files are ready for workstation installation.

## 1. Model Provenance Check — PASS

Verified against `/srv/lanes/OPS-OVH-LABHOST-FIX2-ASTRA/out.jsonl`, `lane.conf`, and `exit.code` on `aws2` (`qubes-lab-aws2`, boot ID `e8ad5338-df7d-4ce8-b79d-67546ebeb636`):

- `OPS-OVH-LABHOST-FIX2-ASTRA` (`lane.conf`: `openai/gpt-6.3-astra high`, `exit.code`: `0`) ran 88/88 assistant turns strictly on `openai/gpt-6.3-astra` (`openai-responses`; 87 `toolUse`, 1 `stop`), with 0 `model_change` entries and 0 fallback turns.
- Prior lane `OPS-OVH-LABHOST-FIX-ASTRA` ran 52/52 assistant turns on `openai/gpt-6.3-astra` (0 `model_change` entries), packaging Claude Opus 5.5's original files from `OPS-OVH-LABHOST-FIX-20261221`.
- This re-review (`OPS-OVH-LABHOST-REV2-20261222`) ran 100% on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), providing true second-family verification of OpenAI GPT-6.3 Astra's edits to these internal workstation ops tools.

## 2. Verification of Required Changes from REV1 — PASS

1. **`test_ops_sync.py` dict-key collision fixed and negative subtests added — PASS.**
   - In `OwnAddressTest.test_our_address_list_is_read_whole_or_the_run_stops` (line 209), the `good` dict key now reads `f"EC2 {host} {'with' if assigned else 'without'} addresses"`, preventing key overwrites across `(b"", ())` and `(mine, (OWN_ASSIGNED, OWN_V6))`. Independent subtest enumeration via `unittest.TestResult.addSubTest` confirms all 8 `good` subtests run and pass (all 6 EC2 variants plus both non-EC2 hostnames `xenlab` and `xenlab.example.net`).
   - All three requested negative cases were added to `bad` (lines 225-228, 237): `"a host outside EC2 with loopback addresses only"` (`127.0.0.1 ::1`, constructed with `DOT.join` to stay scan-clean), `"a host outside EC2 with a scoped link-local address only"` (`fe80::1%eth0`), and `"oversized body"` (`size=len(body) - 1`). All 22 `bad` subtests (30 total subtests in that test method) execute and raise `SystemExit` without leaking any test address or hostname. Direct checks confirm loopback-only and scoped link-local-only hit the `outside EC2 and named no address of its own` guard, while oversized body hits the `len(body) != int(size)` guard.
   - `out/ops_sync.py` (`sha256: f7f245585251ffdf94aed4d4311f7a9bb00749cab96526497a04529d05d053a2`) is byte-for-byte identical to the REV1-approved `OPS-OVH-LABHOST-FIX-ASTRA/out/ops_sync.py`.

2. **Optional `boto3` when `aws_security_group` is unset and fail-closed when set — PASS.**
   - `out/egress_allow.py` (lines 18-21) wraps `import boto3` in `try ... except ImportError: boto3 = None`, keeping `boto3` bound as a module attribute (`None` when absent, the imported module/fake when present).
   - Line 32 enforces `if AWS_SG and not callable(getattr(boto3, 'Session', None)): raise SystemExit('aws_security_group requires boto3')`, failing closed at module load when `aws_security_group` is set and `boto3` is missing, blocked (`sys.modules['boto3'] = None`), or lacks a callable `Session`.
   - When `aws_security_group` is omitted, `None`, or `""`, the module loads cleanly without `boto3` (verified with both `sys.modules['boto3'] = None` and `boto3` deleted from `sys.modules` with `sys.path = []`), skips the AWS target, and rotates Hetzner and OVH firewalls cleanly.
   - `out/test_egress_allow.py` covers `lab_at_ovh` across all 6 combinations of `group in ('missing', None, '')` and `boto3 in (True, False)` (`sys.modules['boto3'] = None`), asserts `world.mod.boto3 is sys.modules['boto3']`, poisons `world.mod.aws_ec2` with `Unexpected` (catching any accidental AWS call even with module-level `targets`), and tests 4 broken/missing `boto3` cases in `test_a_security_group_requires_boto3_at_import`.

3. **Fail-closed startup validation on `AWS_REGION`, `HZ_FIREWALL`, `OVH_FIREWALLS`, and empty `targets` in `main()` — PASS.**
   - `out/egress_allow.py` (lines 28-39) uses `.get(...)` and validates all config fields at import time with static, non-leaking `SystemExit` messages:
     - `if AWS_SG and not AWS_REGION: raise SystemExit('aws_security_group requires aws_region')`
     - `if not HZ_FIREWALL: raise SystemExit('hetzner_firewall is required')`
     - `if not isinstance(OVH_FIREWALLS, dict): raise SystemExit('ovh_firewalls must be a JSON object')`
   - `targets` is assembled at module top level (lines 208-213) and `main()` starts with `if not targets: raise SystemExit('no firewall targets configured')` (lines 217-218) before reading `STATE`, querying `exit_address()`, or touching any firewall.
   - `out/test_egress_allow.py` covers all 19 invalid config cases in `test_invalid_firewall_config_stops_at_import` (`missing`, `None`, `''`, `0`, `False`, `[]` for `aws_region`, `hetzner_firewall`, `ovh_firewalls`, plus `['server']` for `ovh_firewalls`) and empty `targets` in `test_no_targets_stops_before_recording_a_new_address` (asserting `SystemExit`, empty log, and untouched `egress.state`).
   - Independent probes also confirm `{}` for `ovh_firewalls` is accepted as a valid JSON object (running only `aws2` and optional `lab host`), and all 16 tested good/bad startup combinations behave as expected.

## 3. Independent Patch, Test Suite, and Scanner Verification — PASS

1. **Exact `PATCH.diff` reproduction from `R/OPS-OVH-LABHOST-FIX-20261221/src/`:**
   - `PATCH.diff` (`sha256: b12feb8a8ab1b95d934054c557b74b823f2c916bf96102b83ff809253d9c5b0f`, identical on `aws` and `aws2`) applied cleanly with `patch -p1 --fuzz=0` onto a fresh copy of `R/OPS-OVH-LABHOST-FIX-20261221/src/` (`rc=0`).
   - All four patched files matched `R/OPS-OVH-LABHOST-FIX2-ASTRA/out/` byte for byte, and no other files were modified or created:
     - `ops_sync.py`: `f7f245585251ffdf94aed4d4311f7a9bb00749cab96526497a04529d05d053a2`
     - `egress_allow.py`: `c3be97693b43505a8de1fa71cf5fe8818bd3a440c6c68d4ee172516b9cf97e3f`
     - `test_ops_sync.py`: `a622c4c05d7fbfd32f093b473434ee8a8abadc9f849f81355ac1683dadecfe6f`
     - `test_egress_allow.py`: `ae8072fd1ced9d2b1c9fc0970b0131d1819dbfe3c73120162a0015a4bf983528`

2. **Independent unprivileged `pytest` across all 7 test modules against the real `egress_fakes.py`:**
   - Assembled in a clean temporary directory on `aws2` (`qubes-lab-aws2`, boot ID `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, Python 3.12.3, pytest 7.4.4, botocore 1.34.46) using `R/OPS-OVH-LABHOST-FIX2-ASTRA/out/`, the real workstation `R/OPS-OVH-LABHOST-FIX2-ASTRA/src/egress_fakes.py` (`7c7911e72854...`, verified with `botocore.validate.ParamValidator` and `EC2` service model) and `egress_world.py` (`580932d3e7e5...`), the unchanged files from `R/OPS-OVH-LABHOST-FIX-20261221/src/` (confirmed byte-identical to `FIX2-ASTRA/src/`), and `public_scan.py` (`5634d9637e7f...`), `gate_push.py` (`4b225def0bd6...`), and `work_mirror.py` (`4c9b5a9e4a76...`) fetched directly from `aws:/srv/qubes-lab/tracker/ops/tools/` (`xenlab`, boot ID `843bd23c-1911-4b25-977e-80b053fa9928`; required because staged `src/public_scan.py` `950530b6c35b...` predates the `aws-internal-hostname` key).
   - Ran as `uid=65534(nobody) gid=65534(nogroup)` with clean environment and `PYTEST_DISABLE_PLUGIN_AUTOLOAD=1`:
     - `test_ops_sync.py`: 32 passed
     - `test_work_sync.py`: 11 passed
     - `test_work_sync_frozen.py`: 13 passed
     - `test_work_sync_scan.py`: 20 passed
     - `test_public_scan.py`: 8 passed
     - `test_egress_allow.py`: 63 passed (up from 33 in REV1: +19 invalid config, +4 missing/broken `boto3`, +1 empty `targets`, +6 `boto3=False` `lab_at_ovh` cases)
     - `test_egress_allow_ovh.py`: 10 passed
     - Total: **157 passed in 13.45s** (0 failed, 0 errors, 0 skipped).

3. **Independent `public_scan.py` and `ops_sync.scrub()` checks:**
   - Committed the four `out/` files under `ops/tools/` in a fresh temporary git repository and ran both scanners against `HEAD`:
     - Staged `R/OPS-OVH-LABHOST-FIX-20261221/src/public_scan.py` (`950530b6c35b...`): `scanned 4 text files under ops/ at HEAD: 0 hits` (`rc=0`).
     - Tracker `ops/tools/public_scan.py` (`5634d9637e7f...`): `scanned 4 text files under ops/ at HEAD: 0 hits` (`rc=0`).
   - `ops_sync.scrub()` leaves `ops_sync.py`, `egress_allow.py`, and `test_ops_sync.py` completely unchanged; `test_egress_allow.py` hits only pre-existing line 100 (`'2001:db8::9'`), untouched by this patch.

4. **Remaining scope note (non-blocking):**
   - All tests run offline against the real workstation `egress_fakes.py` (with sockets blocked), not live Hetzner/OVH/AWS APIs. No live files were installed during this review.
