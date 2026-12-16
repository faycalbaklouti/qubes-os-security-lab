# RESUBMIT-V3-app-linux-split-ssh: summary

Lane run by Claude Opus 5.5 (Fable 5.2 access constrained), 16 Dec 2026. The prose drafts came from Claude Fable 5.1 via prose_writer.py. One PR: QubesOS/qubes-app-linux-split-ssh#3.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#3](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3) `[sec:mid]` | rewrite (all lines written in this lane) | `cc44824fef4d` fix (src/ only, tree `5ce03235f593`), then `541cc52ebb4a` tests; final tree `e519a7d4912ea96868ddf7c09f0b683fe887975f` | PR head: 1 file +3 -4. Revision: 3 files +82 -6 (src/: 2 files +2 -2; 57 test code lines) | `qubes.tests.run`, `TC_00_Direct`. Shipped 1.1.0 on Fedora 44: 11 run, 3 fail (the new tests). This branch: 11/11 OK on Fedora 44 and Debian 13 (1 skip each by setUp's install check). Fix commit alone: 8/8 OK on Debian 13 (bare metal) | `proof-for-publish/QubesOS__qubes-app-linux-split-ssh__3-r3/` | `JUDGE-QUEUE/items/RESUBMIT-V3-app-linux-split-ssh-PR-3.json` (pr-revision, with title, body and reply) |

## What happened since the hold

- The orchestrator granted the shape round as round 1 of `RESUBMIT-V3-app-linux-split-ssh-PR-3-shape` and asked for the body and the queue item (ORCHESTRATOR-DECISIONS.md, 13:06Z and 17:01Z). The shape round ran on tree `e519a7d4` with the finished live results as context. The verdict was ship, with 0 blocking points; RESPONSES.md is in the round folder. That answers round 3's only open point, the missing live run.
- The test dom0 VM on e2e1 was lost in the 15:00Z outage, in the middle of the fix commit's own Debian run. That run went again on the bare-metal Qubes OS 4.3.2 host perf2bm under `/root/e2e/LOCK`, with the same dom0 and Xen versions and KSM off. It used a throwaway clone of `debian-13-xfce`: `Ran 8 tests in 333.993s`, `OK`. The test base reads the host's default net qube in its cleanup, and the bare-metal hosts have none. A first try on perf3bm (Fedora clone) therefore errored in cleanup on its first test ("'NoneType' object has no attribute 'name'"). I stopped that runner and the host restored itself. The perf2bm run named a throwaway net qube with no uplink only in the test-only `qubes-class-test.xml`. The host's `qubes.xml` had the same hash before and after, and `default_netvm` stayed empty. Both hosts are back to stock: the test package is removed, no qube or test file is left, and SWAP.log has START and END lines.
- Body: prose_writer.py (Claude Fable 5.1) wrote the draft, and I added what it had left out: the four security grounds, the disclosure, and the title moved to title.txt. Then one cut-only prose round (`-PR-3-prose`, GPT 6.3 Astra) came back clean. Two facts were restored after the cut and one word changed, all recorded in that round's RESPONSES.md.
- Reply to DemiMarie: prose_writer.py (Claude Fable 5.1), then one cut-only reply round (`-PR-3-reply`) came back clean. I deleted the two sentences the reader marked, split two sentences for style-check, and added the comment-form disclosure. The reply asks her whether the start script should move to `/usr/libexec/split-ssh/` or the policy should get a file context.

## Checks and warnings

- `style-check --kind pr-body` (final body.md, title.txt): 0 FAIL, 1 WARN, S6 long sentence. That sentence is the disclosure, which must be one sentence.
- `style-check --kind reply` (reply.txt): 0 FAIL, 0 WARN.
- `style-check --kind commit-msg`: commit 1 is 0/0. Commit 2 has 0 FAIL and 1 WARN (prefix): the repository guide allows `tests:`, and council rounds 2 and 3 agreed.
- `style-check --kind shape --git tmp/repo --base main`: 0 FAIL, 1 WARN (old-tests). The 4 removed lines are the poll loop of `wait_for_socket()`, moved into `wait_for()`; no assertion was removed.
- `style-check --kind issue` on the proof README: 0 FAIL, 4 WARN. All four are W11 on sentences that must name a path, an option value, a package version or SELinux types (the policy-check and limits sections).
- black and shellcheck match `main`; the one SC2015 info note is pre-existing.
- Duplication: the poll loop is in 1 place on both base and head. The option-file test is in 2 places on both, one per existing loop, and the two scripts share no code.
- Bundle: verified in a fresh clone of upstream at `main` `b7082e9`, tree `e519a7d4`, `git merge-tree` clean. Upstream `main` and `refs/pull/3/head` (`b17a6d9`) were unchanged at 17:38Z.
- Proof folder: no file matches the tracker's ignore rules, and a scan found no lab host names or addresses. One `perf3bm:` runner prefix in the aborted bare-metal log was replaced with `bare-metal-host:`.

## Models used, per step

| Step | Model | Source |
|---|---|---|
| finding | unknown | RESUBMIT-ATTRIB/attribution-v1.json entry 171 (no record names the finder). The brief's attribution.json is not in RESUBMIT-ATTRIB; only attribution-v1.json, DEEP-ATTRIB's untouched input, is there. |
| verification (original PR) | unknown | attribution-v1.json entry 171 |
| verification (this revision) | Claude Opus 5.5 | this lane's transcript and session (the builds, the runs in the VM test dom0, the client scenarios, the bare-metal run) |
| code, both commits | Claude Opus 5.5 | this lane; no earlier code reused |
| tests | Claude Opus 5.5 | this lane |
| review | unknown for the original PR; GPT 6.3 Astra for plan round 1, patch rounds 2-3, the shape round, the prose round and the reply round | council records |
| text | Claude Fable 5.1 (drafts); GPT 6.3 Astra (cuts); Claude Opus 5.5 (grounds additions, restored facts, disclosures) | prose_writer and council records |
| kind judgement | Claude Opus 5.5, lane SEC-KIND-XFAM: confirmed `[sec:mid]` | JUDGE-QUEUE/items/SEC-KIND-XFAM-QubesOS-qubes-app-linux-split-ssh-3.json |

After a provider error at about 17:15Z, the rest of this session ran on the same model, Claude Opus 5.5, through the `ai-gateway-anthropic` route.

## Notes for the orchestrator

- The new item supersedes the pending retitle item `SEC-KIND-XFAM-QubesOS-qubes-app-linux-split-ssh-3` (and the SEC-KIND-SWEEP item it replaced). Its anchor sentence isn't in the new body, so it would stop on a mismatch. Please retire it when this item is applied.
- e2e1 is still unreachable after the outage (17:5x UTC). The overlay dir `/srv/e2e/lab-rv3ssh` of the lost lab may still be on that host. When e2e1 is back, run `kill $(cat /srv/e2e/lab-rv3ssh/vm/qemu.pid)` if it's running, then `rm -rf /srv/e2e/lab-rv3ssh`. Every other VM and qube this lane started is removed.
- Bare-metal hosts have no default net qube, so `qubes.tests` integration suites error in tearDown there (`qubes/tests/__init__.py` line 1177 reads `self.app.default_netvm.name`). Other lanes can use the same test-only `qubes-class-test.xml` approach, which `proof-for-publish/.../scripts/run-fix-arm-baremetal.sh` shows.
- The openQA test stub in the e2e1 base image forces `qrexec_timeout` 120 for test qubes. The proof page records this.
