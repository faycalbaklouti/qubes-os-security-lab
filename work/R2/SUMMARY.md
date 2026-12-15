# Lane R2 summary: review-response sweep, other QubesOS repos

Status: done. All 50 of our open PRs in the R2 repo set were checked, and none needs a revision. The one unanswered question (qubes-anaconda-addon#30) now has a reply, which a judge posted at 2026-12-12 23:55Z. There are no open issues in this set. `sweep.md` has one row per PR, with the evidence link and the action.

## Counts

| Class | Count | PRs |
|---|---|---|
| (a) maintainer asked for a change | 0 | Earlier requests on gui-agent-windows#15 and #16, core-agent-windows#20 and #21, qubes-manager#484 and desktop-linux-manager#366 were answered before this sweep (`raw/threads.txt`) |
| (b) question not answered yet | 1 | qubes-anaconda-addon#30 |
| (c) CI failure caused by our change | 1 | qubes-core-agent-windows#19 |
| (d) merge conflict | 0 | No PR is in conflict (`raw/final-check.json`: 39 unstable, 10 clean, 1 blocked) |
| (e) rejected, closed or redirected | 1 | qubes-desktop-linux-manager#363 (marmarek: low-priority review order) |
| (f) nothing pending | 47 | See `sweep.md` |

## Queued for the judges

- `JUDGE-QUEUE/items/R2-anaconda-addon-30-reply.json` (kind `reply`) answers ryrona2's "Unnecessary extra level of parentheses. Remove?". The answer: keep them, because black puts them back on the 90-character line (`anaconda-addon-30/black-check.out`, black 26.12.0). Judge JQ-W1A edited it lightly and posted it in the review thread: https://github.com/QubesOS/qubes-anaconda-addon/pull/30#discussion_r4901337759 (`JUDGE-QUEUE/done/R2-anaconda-addon-30-reply.md`, ACTIONS.md line 422).
- No `pr-revision` manifests. No PR has a pending maintainer change request or a conflict. The one CI failure caused by our change can't be fixed inside its own PR (next section).

## What matters for the orchestrator

1. qubes-core-agent-windows#19 fails the Windows build with `'QpsGetClientToken' undefined` (`ci/qubes-core-agent-windows-19-job18841314363.log`), while main passes that job. The function comes from our QubesOS/qubes-windows-utils#11, whose CI is green. The #19 body already says it requires that PR, so it builds once #11 is merged. Nothing was queued. Making #19 build on its own would be a design change for omeg or marmarek to ask for.
2. The other 7 red CI pipelines are infrastructure problems or also red on main (`sweep.md` rows, `ci/` logs, `ci/ci-summary.json`):

   | Cause | PRs |
   |---|---|
   | The legacy builder's `prep:sources` fails the template-whonix signed-tag check | app-yubikey#25, builder-gentoo#15 |
   | Arch mirrors return 403/404 or fail DNS | video-companion#48, #49 |
   | systemd-nspawn error while installing Arch build dependencies | vmm-xen#226 |
   | vchan timeout while copying into the Windows build qube | gui-agent-windows#16 |
   | Install jobs fail on main too | core-admin-addon-whonix#32 |

3. These are waiting on maintainers:
   - core-agent-windows#21: our QubesDB question to omeg, asked 12-10 18:35Z.
   - gui-agent-windows#15 and #16, core-agent-windows#20: approved, waiting for merge.
   - qubes-manager#484 and desktop-linux-manager#366: marmarta hasn't replied since we answered her.
4. For the priority judge: qubes-anaconda#43 has `[sec:mid]` in its title, but marmarek calls disabling OEMDRV "an extra hardening" (https://github.com/QubesOS/qubes-issues/issues/11406#issuecomment-7657964567).
5. For R3: ryrona2 has open follow-up questions on our qubes-issues#11391 and #11406 (`raw/linked-issues.json`).
6. Proof gaps under rule 6a (marmarta warned that untested PRs get closed unread): qubes-core-admin-addon-whonix#32 describes a live dom0 test but links no tracker proof. qubes-gui-agent-windows#16 says it wasn't tested in a live Windows qube, though omeg approved it.
7. gitlab.com answers anonymous requests from aws and from this workstation with HTTP 429, with Retry-After up to about 58 minutes (`gitlab-429-probe.out`, `ci-workstation-429.out`). aws4 wasn't limited, so the CI fetch ran there at one request every 8 s (`ci/ci-check.out`). Other lanes reading GitLab CI should do the same.

## Open items, lab, models

- Nothing here needs the user.
- No revision needed a live re-test, so no `r2` lab was booted. aws4 has no `/srv/e2e/r2` and no `r2` QEMU process. The throwaway `/tmp/r2-ci` on aws4 was removed.
- Every step of this resume ran on claude-opus-5-5. There were no refusals and no model switches. The reply on #30 was edited and posted by judge worker JQ-W1A, not by this lane.

## Files

`sweep.md`, `raw/` (GitHub data), `ci/` (GitLab job lists, logs, comparison), `anaconda-addon-30/` (reply text, black check), `R2-anaconda-addon-30-reply.json` (copy of the manifest), `gitlab-429-probe.out`, `ci-workstation-429.out`, and the scripts `ci_fetch2.py`, `black_check.py`, `probe2.py`.
