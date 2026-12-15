# CI-TRIAGE-20261214: summary

All 36 red PRs from the 14 Dec 04:15Z snapshot are classified in `TRIAGE.md`, each with its decisive log line and a link. Only one failure comes from our own change, and nothing can fix it on its branch: QubesOS/qubes-core-agent-windows#19 calls `QpsGetClientToken()`, which our QubesOS/qubes-windows-utils#11 adds. CI builds against the released windows-utils, so #19 stays red (`C4013 'QpsGetClientToken' undefined`) until #11 is merged; the PR body already says it requires #11.

| Class | Count |
|---|---|
| a, our change broke it | 1 |
| b, upstream breakage | 11 |
| b, runner or network flake | 9 |
| c, codecov/project only (codecov/patch passing) | 14 |
| merge conflict | 1 |

## Queue items

None. No PR needs a CI fix on its own branch, and the one upstream fix that turns several of our PRs green already exists: our QubesOS/qubes-core-admin-client#542 (open since 10 Dec, CI green, no review yet). The container runs show it turns all 8 of our client PRs green on `checks:pylint` with pylint 4.2.0, and that none of them has a pylint message of its own.

## Upstream breakages found

1. pylint 4.2.0 (2026-12-09) breaks `checks:pylint` on unchanged qubes-core-admin-client main: five `os.environ.get(..., False)` calls in `qubesadmin/tests/backup/backupcompatibility.py` (W1508). 8 of our PRs; fixed by our #542.
2. The legacy R4.1 CI (`/r4.1/` templates, old qubes-builder) can't verify the Whonix template tag: the builder's `keys/916B8D99C38EAF5E8ADC7A2A8D66066A2EEACCDA.asc` expired on 2026-01-23, and the tag is from 2026-05-28 (GitHub says `valid`). `prep:sources` fails in every repo that still includes `/r4.1/` templates (our app-yubikey#25 and builder-gentoo#15). Maintainer-side fix: refresh that key file or drop the `/r4.1/` includes.
3. qubes-core-admin-addon-whonix main requires `qubes-core-dom0 >= 4.4.1`, but its CI installs on R4.2 and R4.3, so both install jobs have been red on main since 16 Oct (our #32).
4. qubes-core-admin `release4.3` docs fail under `-W`: the index lists `qubes-api` (cherry-pick 684a72c4), but the page (deeff5d9) was never cherry-picked. Verified: `release4.3` + our #1018 + cherry-pick of deeff5d9 gives `build succeeded.` (our #1018 already fixes the other 4 docs problems on that branch).
5. codecov/project fails on PRs that don't lower coverage: in qubes-core-admin, qubes-core-agent-linux and qubes-manager, the base report merges 2 uploads and a PR head has 1, so the total drops by 2-8 hit lines in code the PR doesn't touch. codecov/patch passes on all 14; each of these PRs already adds tests where the change is testable.

Infrastructure flakes seen: DNS failures on runner `ramen-vm` (linux-utils#157, client#546), the Windows build qube on `qubes-ambrosia` running out of memory or timing out on vchan (qubesdb#88, #89, gui-agent-windows#16), Arch mirrors returning 403/404 or pacman failing to install build dependencies (video-companion#48, #49, vmm-xen#226), and an ocaml-ci worker disconnect (mirage-qubes#84).

## Follow-ups for the orchestrator

- core-vchan-xen#49 has a merge conflict. Upstream merged hippalectryon's `@releaseDomain` death watch (QubesOS/qubes-core-vchan-xen#48: 4a64dca, 866285a, 28 Nov), which reworks the same functions as our PR. The two changes are complementary (privileged domains vs VMs), but the rebase is a design merge that needs a new end-to-end proof, so it needs a revision lane with a lab. That lane revises #49 in place and must not open a new PR or resend the kernel patches (see the duplicate check below). Conflict hunks: `logs/vchan-xen-49-rebase-conflict.diff`.
- Nine PRs only need a pipeline retry, and only maintainers can trigger one (`PipelineRetryFailed`). Nothing to do on our side. client#546 will still fail pylint on a retry until #542 is merged.
- After #542 merges, the client PRs need new pipelines. PR pipelines run on a merge commit made when the pipeline was created (for example linux-utils#157 ran on 5186ed8b, not its head 3f04e1ca), so retrying the existing ones reuses their old merges.
- If a maintainer asks about #1018's red Read the Docs check, the answer is "cherry-pick deeff5d9 to `release4.3`", verified above. The PR body already calls it a separate problem, so no comment is planned.

## Duplicate check (standing rule, 14 Dec: no duplicate submissions)

This lane created no submission: no queue item, draft, post, push, comment or mail. For each follow-up above I searched GitHub issues and PRs (open, closed and merged), the linked issue's timeline, `ACTIONS.md`, the tracker and the judge queue (items, claimed, done, held) on 14 Dec.

| Follow-up | Existing items | What that means |
|---|---|---|
| pylint 4.2.0 fix for core-admin-client | Only our QubesOS/qubes-core-admin-client#542; no other PR or commit (searched `pylint` in the repo and `invalid-envvar-default` across QubesOS) | Work on #542, open nothing new. Its body already lists red PRs (ACTIONS.md, 12 Dec 08:06) |
| `release4.3` docs (`qubes-api`) | None besides our #1018, whose body already calls it a separate problem (searched `qubes-api`, "Document the API", `toctree`, `readthedocs release4.3`) | If a maintainer asks, answer in #1018; no new PR or issue |
| Expired Whonix key in the legacy builder | No open item. The same failure in 2021 is QubesOS/qubes-issues#6535 (closed), fixed when adrelanos refreshed the key file in QubesOS/qubes-builder#168 | Whonix or maintainer side; we open nothing |
| addon-whonix requires core-dom0 4.4.1 | None (searched `4.4.1` and `install` in the repo) | Nothing planned |
| core-vchan-xen#49 rebase | Our #49 and upstream's merged #48. QubesOS/qubes-issues#9717's timeline cross-references only #49, our gui-daemon#199 and HW42's broader core-agent-linux#613. No judge-queue item or other lane dir for it | Revise #49 in place. Its kernel half (`IOCTL_EVTCHN_STATUS`) was already mailed to xen-devel on 11 Dec and linked from our 12 Dec comment on #9717: https://lore.kernel.org/all/179702185684.2145175.6463388890604751600@proton.me/ Don't resend it. I couldn't read that thread's replies here (lore's bot check), so the lane should read them first |
| Codecov project status, flakes, new pipelines after #542 | Nothing to submit | No action |

## Evidence and environment

- Lane dir (aws, boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725): `logs/` holds every failed-job trace cited (GitLab raw job logs), the Read the Docs build output, the ocaml-ci variant log, the Codecov PR data, a GitHub status snapshot, the GitLab pipeline and job listings (`fetch-*.json`) and the vchan conflict diff. `repro/` holds the container scripts and their logs.
- Containers ran on aws2 (boot_id 03c1f25f-f96a-42fc-a8fb-568056a3ad7b) with podman 4.9.3 and CI's own image `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (digest sha256:01037ac482d8beda6caaf612a577c1fe36d2b3e4e9f95ea909ab89aa06ade476, Fedora 45, Python 3.15.2) as the CI user, plus `python:3.11-bookworm` for Read the Docs. No timing or memory claims are made, so KSM doesn't matter here.
- Not reproduced: Windows builds, Arch builds, the legacy builder and the addon-whonix install jobs; reasons are in `TRIAGE.md`, "Not reproduced, and why".
- Nothing was posted, pushed, commented or retriggered. The only writes outside this dir are throwaway clones and worktrees under `/srv/qubes-lab/runs/CI-TRIAGE-20261214/` on aws2 and aws3; the attempted vchan rebase was aborted and its local branch deleted.
