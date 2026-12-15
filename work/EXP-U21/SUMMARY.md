# EXP-U21: robustness fuzzing of the qrexec, qubesdb and libvchan parsers

Lane EXP-U21 (uncovered territory 21), 13 Dec 2026. Six libFuzzer harnesses fed the C code that parses data
from other qubes: qrexec (daemon, agent, data stream, config parser), the dom0 qubesdb daemon, and the
libxenvchan ring under a hostile peer. Campaigns ran on `aws2` cores 8-15 from 00:24 to 01:25 UTC: 824.5 million executions in 459
core-minutes, with no crash, timeout or out-of-memory report in any campaign. No memory-safety bug and no
security issue turned up. Two low-priority bugs were found, fixed and proven:

| # | Severity | Component | What breaks | Boundary | Default? | Evidence tier | Result |
|---|---|---|---|---|---|---|---|
| 01 | low (reliability) | `qubes-core-qrexec` `libqrexec/process_io.c` | a qrexec client (dom0 `qrexec-client`, so `qvm-run --pass-io`) never exits after the remote qube dies, if its local reader went away while output was buffered | none (the caller's own process hangs) | yes | live, nested Qubes OS 4.3.2 lab (KSM on at L0), stock vs patched RPMs for dom0 and a fedora-44 template; harness | dom0 `qrexec-client`: stock still running 60 s after `qvm-kill`, fixed exits after 9 s (status 255); `qrexec-client-vm` in a qube: stock still running after 3 min, fixed exits after 10 s; regression checks and qvm-copy pass on both; upstream socket test suite 125/125 on stock and fixed `main` |
| 02 | low (test infrastructure) | `qubes-core-qubesdb` `fuzz/db-daemon_fuzzer.c` | the upstream OSS-Fuzz harness never reaches the parser (11 edges for any input) | none | n/a | harness | 60 s each: 11 edges and a 1-input corpus before, 151 edges and 243 inputs after |

Both are tracker-only under the qubes-devel steer (not security, no user report). Reports, proofs and patches
are in `finding-01/` and `finding-02/`, machine-readable data in `findings.json`. Unsubmitted PR drafts are in
`finding-0N/planned-pr.md`; no judge-queue manifest was written because neither item should be posted
without an orchestrator decision.

Other observations, not findings: `qubes-db` v4.3.3 (the dom0 version in `current`) calls
`memcpy(&hdr, NULL, 0)` on the local client path (UBSan nonnull; zero bytes; already fixed on `main`), and
Xen's `libxenvchan_write()` would mis-step after a failed `xenevtchn_notify()`, which a peer cannot cause.
Both are described in `covered-clean.md`.

## Harnesses

| Harness | Target (fuzzed versions) | Input source modelled | New vs upstream OSS-Fuzz |
|---|---|---|---|
| H1 `h1_daemon_agentmsg` | `qrexec-daemon.c` message handling + policy child (`main` af105736, `v4.3.15` 205db68a) | a qube's agent | protocol V4 (`MSG_TRIGGER_SERVICE4`), sequences, policy child, oracles O1 (policy-request field injection) and O2 (target command line round trip) |
| H2 `h2_process_io` | `qrexec_process_io()`, `handle_remote_data_v2()`, `handle_input_v2()`, buffering, both handshakes (`main`, `v4.3.15`) | the peer on a data vchan + adversarial local scheduler | whole loop instead of one call; fd-lifetime and livelock oracles |
| H3 `h3_agent_ctrl` | `qrexec-agent.c` control messages (`main`) | dom0 (trusted; robustness only) | not fuzzed upstream |
| H4 `h4_toml` | `qubes_toml_config_parse()` (`main`; unchanged in `v4.3.15`) | rpc-config file contents | not fuzzed upstream |
| H5 `h5_qdb_seq` | dom0 `qubesdb-daemon` `db-cmds.c`, `db-core.c` (`main` ec6e8299 = v4.3.4, `v4.3.3` aeb3c8d8) | a qube's qubesdb daemon, interleaved with dom0 clients | upstream harness never reaches this code (finding-02); adds state, watches, partial messages, invariants |
| H6 `h6_vchan_ring` | Xen 4.19.6 `tools/libs/vchan` `io.c` (+ Qubes patch 0602) and `init.c` client path, `qubes-core-vchan-xen` 4.2.8 `io.c` | a peer that owns the shared page and rewrites indices on every read | not fuzzed upstream |

Sources, mocks and build files: `harnesses/`. Shared mock layer: `harnesses/qrexec/u21fuzz.c` and
`mock-fuzz.h`. Seeds: `harnesses/gen_seeds.py`. Launcher: `harnesses/run_campaign.sh`.

## Campaigns

| Campaign | Core | Start (UTC) | Time | Executions | Edges | Features | Corpus | OOM/timeout/crash | Artifacts |
|---|---|---|---|---|---|---|---|---|---|
| h1-main | 8 | 00:23:58 | 61 min | 144,137,531 | 768 | 2052 | 899 | 0/0/0 | 0 |
| h1-v4.3.15 | 10 | 00:23:58 | 61 min | 141,377,438 | 765 | 2064 | 948 | 0/0/0 | 0 |
| h2-main | 9 | 00:23:58 | 61 min | 197,495,966 | 1071 | 2311 | 550 | 0/0/0 | 0 |
| h2-v4.3.15 | 11 | 00:23:58 | 61 min | 205,676,590 | 1073 | 2330 | 530 | 0/0/0 | 0 |
| h3-agent-main | 12 | 00:56:10 | 28 min | 8,017,824 | 721 | 726 | 128 | 0/0/0 | 0 |
| h4-main | 12 | 00:23:58 | 30 min | 66,428,051 | 322 | 1346 | 1004 | 0/0/0 | 0 |
| h5-qdb-main | 14 | 00:34:40 | 50 min | 27,955,809 | 2121 | 2176 | 741 | 0/0/0 | 0 |
| h5-qdb-v4.3.3 | 15 | 00:35:35 | 49 min | 27,687,869 | 2155 | 2170 | 724 | 0/0/0 | 0 |
| h6-vchan | 13 | 00:29:43 | 55 min | 5,724,491 | 1160 | 1462 | 509 | 0/0/0 | 0 |

Edge counts include libFuzzer's own instrumented code and stopped growing after roughly 15 minutes in every
campaign. H2 counts finding-01 inputs (K1) without stopping; the stock-vs-fixed corpus replay is in
`finding-01/poc/harness-k1-corpus-replay.log`. libFuzzer ran in fork mode with `-ignore_crashes`, so a crash
would have been saved without ending the campaign; `campaigns/crash-artifacts.txt` is empty.

Logs (with host, boot_id and binary sha256 in each header) and final corpora: `campaigns/`.
Coverage reports: `coverage/`, summarized in `covered-clean.md`.

## Clean surfaces

Summary only; guards, line citations and coverage are in `covered-clean.md`. The qrexec-daemon agent
parser (including V4), the policy request it sends (O1 held: a qube cannot inject policy-request fields), the
target command line (O2 held: a qube's service name cannot change the source or user the target sees), the
qrexec data stream and handshakes on both sides, the agent's dom0-message parser, the rpc-config parser, the
dom0 qubesdb parser in both shipped versions, and libxenvchan's index clamping, masking and ring-order
validation all held.

## Method notes and deviations

- Upstream warnings relaxed only for upstream files, listed in `covered-clean.md`; harness code always
  built with `-Wall -Wextra -Werror`.
- Harness-side fixes made during smoke tests, before any campaign: re-registering qrexec's exec
  function (libFuzzer re-runs inputs), leaked buffers on `exit()` paths, a wrong watch-length invariant in H5,
  and dom0's `SOCKET%d` refusal closing the mocked control vchan in H3. None was a target bug.
- `harnesses/` holds the final sources. Edits made after the first campaigns started (the `pipe()` mock and
  H3's close flag, both added for H3; a larger allocation-tracking table; H1's LSan-call guard for the coverage
  build) don't change what H1, H2 and H4-H6 do. Each campaign log header records the sha256 of the binary it ran.
- One 20-second H3 smoke run used core 7 instead of 8-15. The F2 before/after measurements (60 s each)
  ran on core 12.
- The lab was a private nested Qubes OS 4.3.2 install on `aws3` (`u21`, KSM on at L0), booted twice from the
  shared base image (dom0 checks, then qube-side checks) and destroyed after each run. The dom0 package swap
  used `/root/e2e/LOCK`, logged in `/root/e2e/SWAP.log`, and was restored to the signed stock RPMs with
  `rpm -V` clean. The qube-side logs are transcriptions of the printed run output, because their file copy
  failed silently before the second lab was destroyed (`finding-01/poc/lab-qube-side/README.md`).

## Model note

All work in this lane, including the analysis and the written reports, was done by Claude Opus 5.5 in one
session. No step was declined or rerun on another model.
