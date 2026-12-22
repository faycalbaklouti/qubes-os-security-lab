# XL-033B Summary and Model Disclosure

## Results

- `X44-0247-01`: **reproduced** (`xen44` release, 3x `spin2` runs at `100.0%` dom0 vCPU inside `discard_buffers()` + `xl destroy` recovery + 1-vCPU unpinned observation + `0.0%` CPU normal disconnect/reconnect control).
- `X44-0248-01`: **blocked (`safety-policy-no-crash-poc`)** (non-crashing build/config/normal-use checks recorded in `logs/x44-0248-01-check.log` confirming assertions compiled in, default `memory=2621440` quota, and no `Restart=` in `xenstored.service`; live crash PoC not generated or executed under safety constraints).
- `X44-0249-02`: **reproduced** (`xen44` release, 3x `twonode` runs + 3x `transnodes` runs each triggering repeated `corrupt()` / `check_store()`, plus clean `normal` baseline).
- `X44-0253-04`: **reproduced** (`xen44` release, 3x two-domain runs each triggering double `Missing domain` + `error when deleting sub-nodes` `corrupt()` / `check_store()` per `XS_RM` call, plus clean two-domain `normal` baseline; also observed `clean_store: '<gen>' is orphaned!` on subsequent scans).

## Artifacts in `R/XL-033B/` on `aws`

- `LAB.md`: per-lead verdicts, environment, versions, KSM state, commands, verbatim decisive lines, normal-use checks, and evidence tiers.
- `logs/env-xl033b-1.log`: `aws` and `xen44` boot IDs, KSM states, `xenlab` info, `xl info`, and `xenstore-control quota`.
- `logs/x44-0247-01-xen44.log`: `X44-0247-01` control, 1-vCPU unpinned, 3x 2-vCPU spin + `gdb` backtraces, and `xl destroy` recovery output.
- `logs/x44-0248-01-check.log`: `X44-0248-01` `/usr/sbin/xenstored` symbol/SHA-256 check, `xenstored.service`, and live default quotas.
- `logs/x44-0249-02-xen44.log`: `X44-0249-02` `normal`, 3x `twonode`, and 3x `transnodes` console and `journalctl` logs.
- `logs/x44-0253-04-xen44.log`: `X44-0253-04` `normal` and 3x `missing` two-domain console and isolated `journalctl` logs.
- `logs/normal-baseline-xen44.log`: upstream `test-pv64-example` and `test-hvm64-selftest` baseline passes.
- `logs/xenlab-dmesg-xl033b-1.log`: `xenlab dmesg XL-033B-1` snapshot prior to teardown.
- `scripts/xl033b-vchan/` and `scripts/run_0247_01.py`: `X44-0247-01` XTF test and dom0 runner.
- `scripts/xl033b-xs-rm/` and `scripts/run_0249_02.sh`: `X44-0249-02` XTF test and dom0 runner.
- `scripts/xl033b-xs-dom/` and `scripts/run_0253_04.py`: `X44-0253-04` XTF test and dom0 runner.
- `STATUS`: `done: 3 reproduced, 0 not reproduced, 1 blocked`.

## Models Used (from lane transcripts)

No fix code and no public submission prose were written in this lane (internal test harnesses and lab notes only).

1. **Attempt 1 (`/srv/lanes/XL-033B/attempt-1/out.jsonl`, stopped after 20 provider error turns)**:
   - Models with completed assistant turns: `ai-gateway/gemini/gemini-4-neon` (58 turns) and `ai-gateway/gemini/gemini-4-carbon` (58 turns). (`ai-gateway-anthropic/claude-opus-5-5` and `anthropic/claude-opus-5-5` produced only error turns.)
   - Work completed: started `XL-033B-1` (`xen44` release), wrote and built `scripts/xl033b-xs-rm/` and `scripts/run_0249_02.sh`, and executed `X44-0249-02` (`logs/x44-0249-02-xen44.log`).
2. **Attempt 2 / resumed session (`01a29c61-48ac-73ae-ab91-74ccee11a222`, `/srv/lanes/XL-033B/out.jsonl`)**:
   - Primary model: `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`) — inspected prior state and inputs (`VERIFY.md`, `FINDINGS.md`, r44 sources), recorded `logs/env-xl033b-1.log`, wrote/built/ran `X44-0247-01` (`scripts/xl033b-vchan/`, `scripts/run_0247_01.py`, `logs/x44-0247-01-xen44.log`) and `X44-0253-04` (`scripts/xl033b-xs-dom/`, `scripts/run_0253_04.py`, `logs/x44-0253-04-xen44.log`), recorded `logs/x44-0248-01-check.log`, `logs/normal-baseline-xen44.log`, and `logs/xenlab-dmesg-xl033b-1.log`, stopped `XL-033B-1`, and wrote `LAB.md`, `SUMMARY.md`, and `STATUS`.
   - Fallback model during transient Neon errors: `ai-gateway/gemini/gemini-4-carbon` — checked `xenstored` file descriptors, `xenstored.service`, `core_pattern`, upstream XTF selftest baseline, and `tools/xenstored/{core.c,domain.c}` accounting/WRL paths before returning to `ai-gateway/gemini/gemini-4-neon`. (Refusal-fallback attempts on `ai-gateway-anthropic/claude-opus-5-5` declined/errored in session transcript, with 1 intermediate event logged in `out.jsonl`.)
