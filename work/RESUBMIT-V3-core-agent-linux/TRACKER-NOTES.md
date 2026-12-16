# Tracker notes from RESUBMIT-V3-core-agent-linux (16 Dec 2026)

Points found on the way that are not part of the four PRs. None is queued; each is for the tracker.

1. **#703: the Python contract tests assume UDP socket diagnostics.** `qubesagent/test_connect_udp.py` expects lossless
   delivery to deliberately small receive buffers (tests 07, 10, 10a, 14), which holds only while the forwarder's pacing is
   on. The forwarder turns pacing off when the kernel has no `udp_diag`; the Rust tests skip their pacing checks then, the
   Python tests don't. Effect: false failures on a kernel without `udp_diag`; none seen in CI images. Raised by GPT 6.3 Astra
   in council RV3CAL-703 round 2.
2. **`run-tests` doesn't stop when `make -C qubes-rpc all` fails** (main as well). The retry group
   `"${make[@]}" || { sudo dnf ... && "${make[@]}"; }` ends without `|| exit`, so the Python tests run, and the result can be
   green, after a failed build of the C helpers. On main nothing else depends on those binaries; with #703 the contract tests
   skip when the binaries are missing. A fix is one `|| exit`, in its own PR if anyone wants it.
3. **#704 harness lesson (our tooling, not upstream):** `qvm-remove` refuses a net qube that another qube still names as its
   net qube, even when both are halted; a script that recreates a firewall qube must clear the client's `netvm` first. The
   first live run of this lane hit it; the script now checks the firewall.py hash of each arm.
4. **`prose_writer.py` loses finished texts (our tooling, affects every lane; seen 16 Dec 02:03-03:17 UTC).** Three runs
   for #704 each finished within about two minutes (the writer session's transcript under
   `/srv/lanes/writer-agent/sessions/` ends with `stopReason: stop` and the full text), but the `omo --mode json -p`
   process didn't exit afterwards. `run_writer()` waits in `subprocess.run(..., timeout=1800)`, so after 30 minutes it
   raises `TimeoutExpired`, which nothing catches, and the text is lost; the retry loop added at 02:39 never runs for this
   case. At 02:44 UTC about 17 other lanes' writer sessions had been running for 20 minutes or more, probably the same hang.
   Workaround used here: send TERM to the finished `omo` child; `prose_writer.py` then parsed the output it already had and
   wrote the draft and MODEL.txt normally. A fix in the tool would read the event stream and stop at `agent_end`, as
   `council.py`'s `critique()` does.
5. **perf2bm and perf3bm hold throwaway templates of another lane**: `e2e-w2acal-*` (RESUBMIT-CODE-core-agent-linux-w2a, 15
   Dec), last SWAP.log entry "START: throwaway templates e2e-w2acal-d703" without an END line. Not removed by this lane.
6. **#703 man page: the UDP_GRO sentence says more than the code does** (`doc/vm-tools/qvm-connect-udp.rst:48-51`). It
   says a run of one size goes as one segmentation message and a UDP_GRO reader gets "such a run in one read".
   `send_as()` in `batch.rs` caps a message at `SEGMENTS` datagrams (and at MAX_PAYLOAD bytes), and `send()` turns
   segmentation off after a failed send, so a long run arrives in several reads. Wording only, no behaviour. Raised by GPT 6.3
   Astra in council RV3CAL-703 round 4 (non-blocking); left for the next revision a maintainer's review prompts, since round 4
   was the last granted shape round on the shipped tree.


## pacman-key --verify ignores its own trust check (found 16 Dec 2026, side observation of #712 reply)

pacman-key 7.1.0 (and master) `verify_sig()` pipes `gpg --verify` into `grep -qE 'TRUST_(FULLY|ULTIMATE)'`, then tests
`PIPESTATUS[0]` in one `[[ ]]` and `PIPESTATUS[1]` in the next. The first `[[ ]]` resets PIPESTATUS, so the "not
trusted" branch never runs: `pacman-key --verify` exits 0 for a good signature by a key with unknown validity
(PR-712/revocation/reimport-run3.txt, steps 4-6). pacman/libalpm itself still refuses such packages, so Qubes
templates are not affected through pacman. Upstream pacman, not Qubes; not prepared for submission (no Qubes
impact shown). Source: pacman-key.sh.in v7.1.0 lines 591-603.
