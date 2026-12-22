# Council DOCS-PROOF-XEN-N8-N9-SOL, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 240 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 231 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-XEN-N8-N9-SOL/round-2/cut-docs.patch` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This patch splits out standalone proof pages for two Xen functional bugs—a concurrent HypFS path-buffer race (`proofs/xenproject__xen__hypfs-shared-path-buffer/`) and an `EAGAIN` buffer-size bug in `vchan-socket-proxy` (`proofs/xenproject__xen__vchan-socket-proxy-read-size/`)—from the earlier combined nine-patch record in `proofs/xen__staging-rfc-e2e-2026-12-12/`. Each new directory adds a concise `README.md` summarizing the bug, nested-Xen test results, scope, and model attribution alongside copies of the existing dom0 end-to-end test logs. Both issues are documented as non-security functional bugs local to Xen's control domain.

2. For this repository itself: not stated—the patch does not say what is wrong with keeping these two proofs in `proofs/xen__staging-rfc-e2e-2026-12-12/` or who is affected today. For the two upstream Xen bugs documented by the pages:
   - Control-domain tools making concurrent HypFS reads (`do_hypfs_op()` in `xen/common/hypfs.c`, since `5b5ccafb0c42` / Xen 4.14.0) can get another path's value or a read error because one static path buffer is shared under a read lock.
   - Xen's control-domain `vchan-socket-proxy` (`tools/vchan/vchan-socket-proxy.c`, since `14fe3ace50c3` / Xen 4.14.0) can stop forwarding and abort with `SIGABRT` when a local socket `read()` returns `-1` (`EAGAIN`) and that value is added to the unsigned buffered-byte count.

3. The patch adds two new directories under `proofs/`:
   - `proofs/xenproject__xen__hypfs-shared-path-buffer/` containing a new `README.md` and three `.log` files (`stock-debugn-e2e.log`, `patched-debugn-e2e.log`, `patched-debugy-e2e.log`), which are byte-for-byte copies of the files already in `proofs/xen__staging-rfc-e2e-2026-12-12/xen-hypfs-path-buffer-1/`, encoded in the patch as `GIT binary patch` blobs.
   - `proofs/xenproject__xen__vchan-socket-proxy-read-size/` containing a new `README.md` and `e2e-vchan.log`, a byte-for-byte copy of `proofs/xen__staging-rfc-e2e-2026-12-12/xen-vchan-socket-proxy-eagain-1/e2e-vchan.log`, also encoded as a `GIT binary patch` blob.
   It does not modify `proofs/README.md` or `proofs/xen__staging-rfc-e2e-2026-12-12/README.md`, and it does not add the tested Xen patches, test harnesses, or serial logs. Inside the READMEs, the described Xen fixes give each `do_hypfs_op()` call its own path buffer (allocation method not stated) and skip both the buffer-count update and verbose print on `EAGAIN` in `vchan-socket-proxy.c`.

4. Not stated. The patch does not explain why these two entries are split out into standalone proof directories while duplicating four logs that already exist in `proofs/xen__staging-rfc-e2e-2026-12-12/`, why the serial logs and test code stay only in the combined directory, why the logs are shipped as binary patches, or why the upstream fixes chose their specific mechanisms (for example, why HypFS uses a per-call buffer rather than a write lock).

5. Before merging, I would check or ask:
   - Why the four plain-text `.log` files are emitted as opaque `GIT binary patch` blobs (making them unreviewable in the diff without decoding) and why they are duplicated verbatim from `proofs/xen__staging-rfc-e2e-2026-12-12/` instead of referencing or moving them cleanly alongside their serial logs.
   - Where the exact tested Xen staging patches and reproducer commands/sources are. Every other standalone `proofs/xenproject__xen__*` folder in this repo includes the tested patch and test harness; here neither directory includes or links them, and the older 4.19 patches under `patches/` do not cleanly match (for instance, `m2-04-xen-419-vchan-socket-proxy.patch` bundles two unrelated fixes alongside the `EAGAIN` change).
   - Whether the `[original]` link commit `7aa9765817721365bdbc62be77855b9d8e049244` exists on the default branch (it is absent from my local history), why one hyphen in `proofs/xen__staging-rfc-e2e%2D2026-12-12/README.md` is percent-encoded as `%2D` instead of using a normal hyphen or a repo-relative path, and whether the pinned `xen-project/xen` `AGENTS.md` §5.1 commit and anchor resolve and represent Xen's actual security-scope policy.
   - Why `proofs/README.md` is not updated to index the two new standalone proof folders.
   - On the HypFS page: how the per-call path buffer is allocated (stack vs heap matters in Xen hypervisor code), why there is no stock `debug=y` baseline row in the results table, why the 12,215 stock errors are not broken down into wrong values versus failed reads when the text highlights both, and why the text says both patched builds passed the `xenhypfs` write check when `patched-debugy-e2e.log` starts and ends on `all/all` (so only the release build shows a state change, and neither log records the commands run).
   - On the vchan proxy page: what actually causes `SIGABRT` after adding `-1` to the unsigned count (the visible prose skips the link between the unsigned wrap and the fortify/buffer-overflow abort), how the test produced `EAGAIN` on the local socket (the log shows `stolen_bytes=3999` and `domU_rx_bytes=18` from the racing reader thread in `vchan_eagain_driver.c`, which the page omits), and why the `-v` verbose print path was left source-only instead of being exercised in the same test run.
   - On model attribution: why both `Models used` tables mark `Original finding and fix` as `Not recorded` when earlier patch and review records exist in the repository, and whether Gemini 4 Carbon (listed under `Patch kit preparation` and `Patch kit review` in the collapsed table, omitted from the bottom `Written with AI assistance:` sentence) wrote any part of the patch itself.

6. Sentences I skimmed or would have skipped:
   - In `proofs/xenproject__xen__hypfs-shared-path-buffer/README.md`:
     - "KSM was on in the outer host and off in Xen dom0."
     - "These runs checked correctness, not timing or memory use."
     - "The test used that privilege in the control domain and did not cross a privilege boundary."
     - "Two early runs used a harness that deliberately supplied a bad path length in half its calls."
     - "Those runs are not part of these results."
     - "Written with AI assistance: Claude Opus 5.5 ran the tests, GPT 6.2 Sol checked the logs and wrote this page, and Gemini 4 Neon reviewed it."
   - In `proofs/xenproject__xen__vchan-socket-proxy-read-size/README.md`:
     - "When the socket would block, `read()` returns `-1`."
     - "The [full run log](e2e-vchan.log) records both builds and the separate normal-use transfer."
     - "The tests booted Xen `4.23-unstable` from staging at `fd1959f8f6f5`, built with GCC 13.3.0."
     - "Xen ran inside KVM with an Ubuntu 24.04 control domain."
     - "KSM was on in the outer host and off in Xen dom0."
     - "These runs checked correctness, not timing or memory use."
     - "The tests did not cover bare metal or Qubes OS packages."
     - "Written with AI assistance: Claude Opus 5.5 ran the tests, GPT 6.2 Sol checked the logs and wrote this page, and Gemini 4 Neon reviewed it."

7. Neither README has a `"Testing and verification"` collapsed section, because the test summaries are already visible on both standalone proof pages. For the collapsed sections that are present: I would not open `"Error totals from the three builds"` on the HypFS page because the visible table immediately above it already reports the exact same three counts (`12,215`, `0`, `0`), and opening it adds no breakdown or context. I would open `"Stock proxy abort output"` on the vchan page because the visible table only says `"Aborted with SIGABRT"` without naming the buffer-overflow failure. I would also open `"Models used"` on at least one page to check provenance before merging, since that is where the `"Not recorded"` entry and Gemini 4 Carbon patch-kit attribution appear.
