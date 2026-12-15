# EXP-U7-ver-core-admin-features-request-limit (judge JQ18-U7)

Posted: https://github.com/QubesOS/qubes-core-admin/pull/1023 ("api: limit the number of entries in qubes.FeaturesRequest [bug:low]")
Branch faycalbaklouti:fix/features-request-limit, signed commit 84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd (C639016166787AC6, good signature, GitHub verified, policy/qubesos/code-signing success). Commit unchanged from the lane's tested/built commit (tree 5dfb965d; the manifest's "tree a366001f" note was wrong, the commit SHA is what was built).

Freshness/duplicates: main still d6f47cb4. No open/closed core-admin PR or qubes-issues ticket on a FeaturesRequest entry limit (#933/#996 by another author were non-ASCII checks, closed). #1022 (admin.Events filter) touches qubes/api/admin.py only; no overlap.

Maintainer view: enforce() after untrusted_qdb.list() matches the existing safe_set enforce() in the same handler; ProtocolError with reason, constant at module level, boundary tests at 1024/1025. Smallest general fix (caps both the per-key QubesDB reads and supported_rpc() storage). supported_rpc() replaces old supported-rpc.* entries, so no accumulation across calls.

release4.3: does NOT cherry-pick cleanly (handler differs; enforce() takes no reason, raises PermissionDenied). The lane's PR text claimed nothing wrong but was vague; body now says so and gives the 4.3 form. Verified the bare-metal "after" run used exactly that form: applying EXP-U7/work/mkpatch.py release4.3 to the shipped 4.3.53 misc.py gives sha256 3de1dbb1..., matching the hash in bm-swap-run.log.

Priority: [bug:low] confirmed. Default @anyvm caller can stall qubesd ~24 s per call and bloat qubes.xml (recoverable); availability only, no isolation break. Pacing: 15 open faycalbaklouti PRs on core-admin (4 opened 12 Dec). Opened anyway: 4-line change + 2 tests, built-RPM + bare-metal proof, no maintainer pacing request on core-admin threads.

Changes vs the lane's plan:
- Body rewritten: plain lead, decisive 8 verbatim lines visible instead of a dense 5-column table; 2 folds instead of 4 (dropped the 100-line pylint report and the unrelated finding-02 preload trace from the bare-metal fold).
- Honest notes added: stock 4.3.53 nested round showed no stall in its probes (13.42 s request, max admin.vm.List 400 ms); sys-net qvm-run probe wedged after the main-round 120 s timeout and was killed, so only the dom0 probe covers the fixed round. Dropped README's "20,000 entries: 7.36 s" bare-metal figure (not in any published log).
- Lab names scrubbed (perf3bm -> bare-metal, e2e-u7-* -> test-vm*).
- One line pointing to #1022 as separate, non-overlapping.
