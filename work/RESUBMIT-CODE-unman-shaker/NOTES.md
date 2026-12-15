# RESUBMIT-CODE-unman-shaker: lane notes

Lane run by Claude Opus 5.5 (`anthropic/claude-opus-5-5`, `PI_MODEL=claude-opus-5-5`). The lane was configured for
Claude Fable 5.2; the writer gate switched it to Opus 5.5 at 2026-12-15T10:34:40Z (lane `writer` file), as AGENTS.md
allows while Fable 5.2 access is constrained. Every file in this lane dir is written by Claude Opus 5.5.

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T10:35Z

guide read: none exists for unman/shaker 2026-12-15T10:45Z. There is no `references/repos/shaker.md` under the code
skill and no `STYLE-*/repos/shaker.md` on the lab host (the style study covered QubesOS repositories). Conventions are
taken from the repository itself: 318 commits, 312 by unman; subjects `<Component> - <lowercase phrase>` (for this
formula `Sys-git - ...`, 3 of the 11 commits touching `git/`); contributor PRs merged with a merge commit that keeps the
contributor's subject (49ae740 merges tlaurion's f7d15a3 "Update git.spec"); no CI, no tests, no CONTRIBUTING, no AI
policy. The checker has shaker figures (`repo_style.json`: subject median 38, p90 58).

## PR 36 (unman/shaker#36)

Freshness: upstream `main` is 963a992539822518245dfb40533f909e33cac51e (2026-11-01), unchanged since the PR was
opened. PR head 45a08709459b30a9d7b90869b3eef21c7cba59ee: one commit on 963a992, signed, author and committer
faycalbaklouti noreply, no trailer. Anonymous API read at 10:46Z: open, 0 comments, 0 review comments,
`mergeable_state` clean, last update 2026-12-12T13:43:07Z. The hourly snapshot (taken 09:56Z) is the same.

Owner note (C1.2):
1. Owner: `git/qubes.Git`, the qrexec service in sys-git. It turns the request into a repository path, in the qube
   that holds the repositories. The client's stdin is the untrusted input; `QREXEC_SERVICE_ARGUMENT` carries the
   name that dom0 policy checked.
2. Existing helpers: the two format checks (`grep -q` on `$repo` and `$rel`, each `|| exit 1`). The check reuses that
   idiom and runs after them.
3. Siblings: no other service serves repositories. The client `git/git-qrexec` sends `$3` on stdin and as the
   argument (`qubes.Git+$3`); `add-remote` writes that remote. Both unchanged.
4. Places this patch will change: one line in `git/qubes.Git`, after the format checks and before `path=`.

Must keep working (C1.5): clone, commit, push and pull of a granted repository with the shipped `git-qrexec` and an
`add-remote` style remote; a direct call for a denied repository is still refused by dom0; the default `ask` rule
(`qubes.Git * @anyvm @anyvm ask`) for repositories the user approves; Debian (dash) and Fedora clients (Fedora
clients hang for an unrelated reason, our #38); calls without an argument, where `QREXEC_SERVICE_ARGUMENT` is unset
(qubes-core-qrexec `libqrexec/exec.c:155`): refused, and the shipped client never makes them.

One place per idea (C3.7): `QREXEC_SERVICE_ARGUMENT`: 0 places on base, 1 on head (a new check that duplicates
nothing). `|| exit 1` lines in `qubes.Git`: 2 on base, 3 on head; the third tests equality with the argument, not the
format, so it is a different check.

Size (C3.1): 3 changed non-test lines (1 code, 2 comment). The repository has no test framework.

Own version (C1.2, written from the owner note in a detached worktree at 963a992 before comparing, 10:47Z): the same
check line in the same place. The only difference is the comment: one line (`# dom0 policy allowed only the
repository named in the qrexec call`) instead of the posted two. `sh -n` and `dash -n` pass on both. `shellcheck -s sh`
reports the same two infos on `main` and on the posted head (SC2162 at `read`, SC2086 at `exec $service $path`) and
nothing for the new line.

Comment accuracy: "(and the confirmation prompt)" is right. qrexec's `ask` dialog shows the service with its argument
(qubes-core-qrexec `qrexec/tools/qrexec_policy_agent.py:492`, `escape_and_format_rpc_text(service, argument)`, lab
clone at 71d1121).

Checker (`style-check`, 10:44Z): `--kind commit-msg --repo unman/shaker` on the posted message: 0 failures,
0 warnings (subject 55 characters). `--kind shape --git <checkout at 45a0870> --base main`: 0 failures, 0 warnings,
tree bf2de5749eca4d585f9f6fac39f383ead6e1a239.

The published proof is for this tree: its installed `qubes.Git` hashes are c00fa0b9... for stock (= `main`'s
`git/qubes.Git`) and b9dc3002... for patched (= the PR head's `git/qubes.Git`).

Duplicate check: our records (tracker `docs/submissions.md` line 250, ACTIONS 2026-12-12 12:14 UTC) show #36 as the only
submission for this fix. Nothing for shaker in JUDGE-QUEUE items, claimed, done or held. The 15 newest unman/shaker
issues and PRs (API, 10:46Z) have nothing else about `qubes.Git` or the argument. Our #38 changes only `git/git-qrexec`;
our #37 is unrelated (GitHub CLI key).

Model record of the posted commit (`RESUBMIT-ATTRIB/attribution.json`, entry unman/shaker#36): patch and original
text by sessions the record does not name (the patch first appears at 07:37 UTC on 12 Dec in lane L3b-community-misc,
`work/qubes.Git.fix`); verification by Claude Opus 5.5 (lane SG), Claude Fable 5.2 and Gemini 4 Carbon (advisory 56
reviews); finding and review unknown. Its proposed line: "Models used: finding by unknown, verification by Claude
Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, patch by unknown, review by unknown, text by unknown."

Upgrade path (a fact for the text, not a change here): `git.spec` `%post` applies `git.install` only on first
install (`$1 -eq 1`), and `install.sls` keeps `qubes.Git` under `/rw/bind-dirs` in sys-git. An existing sys-git
therefore keeps the old service after a package update until `qubesctl --skip-dom0 --targets=sys-git state.apply
git.install` runs again. Packaging and versions are the maintainer's (C2.8, C3.3).

## 15 Dec, after the context reset (from about 11:30 UTC)

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea,
qubes-submission-council c4bf7894 2026-12-15T11:38Z (again, after the reset). Two harness edits came before this
reload, at about 11:35Z: `e2e/close_dialogs.py` (new) and the helper path in `e2e/ask.sh`. Both are test scripts.
Every file meant for the judge or the public (FACTS.md, DECISION.md, push.md, round-2 RESPONSES.md, the proof
README) was written after the reload.

guide read: still none for unman/shaker (no `references/repos/shaker.md`), 2026-12-15T12:20Z.

Model: Claude Opus 5.5 throughout; for part of the afternoon the retry engine sent it through the
`ai-gateway-anthropic` route of the same model.

### Debian run (proof tables A and C)

Standing nested lab `aws3-lab-dom0` (boot_id ad2c0b25-3d68-41b2-aed9-295fd7370e9e), throwaway qubes `e2e-rcus-git`
and `e2e-rcus-gitc` on debian-13-xfce. `all.sh` ran 11:06-11:18Z, `all2.sh` 11:21-11:29Z. The second pass exists
because the first any-repository check ran right after the force-push check had replaced `secret`, so `key.txt` was
missing on `main`. All 44 values the proof README cites were checked against their logs. Cleanup: `run.sh cleanup`
(both qubes, `/srv/salt/git`, `29-e2e-rcus-git.policy`; SWAP.log NOTE END 11:38:42Z); `/root/e2e/RCUS` removed 12:10Z.

### Default `ask` rule on bare metal (proof table B)

perf2bm (boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da, KSM off, stock qubes-core-dom0 4.3.53-1), under `LOCK` and
`LOCK.display`, throwaway qubes `test-sys-git` and `test-client`. Five runs (11:31, 11:36, 11:41, 11:48, 12:05Z); only
the fifth answered the prompt. In runs 1-4 every unanswered prompt was closed, which qrexec treats as a denial, so
nothing was served. Run 1: the helper ran as `user` from `/root`, which `user` can't read. Runs 2-4: keys and clicks
had no effect, and run 4's OK test also passed before GTK had drawn the prompt (fixed: it now needs the prompt's light
background too). Logs of runs 1-4: `PR-36/context/ask-run/earlier-attempts/`.

The cause of runs 2-4: xfce4-screensaver on perf2bm was active and held the keyboard and pointer grabs
(`grab_probe.py`: `AlreadyGrabbed` for both; active for 71473 s at 12:05Z, so since about 2026-12-14T16:14Z, which
matches the EXP-U50-ver redraw QA lines in SWAP.log). Its lock window wasn't drawn, so the screen showed the desktop
and the prompt while input went to the screensaver. Run 5 followed the host notes (INFRA2/SUMMARY.md: record,
deactivate, poke, restore): `--deactivate`, `--poke`, `grab_probe.py` then `GrabSuccess` for both, a `--poke` per arm,
and `--activate` at the end (SWAP.log display notes 12:05:20Z, 12:06:16Z). For the orchestrator: while it is active,
that screensaver blocks GUI input for every lane on perf2bm. perf3bm showed the same after its normal idle activation
and has no debian-13-xfce, so it wasn't used; only `/tmp/rcus-grab_probe.py` was put there, and it is removed.

Run 5 (`PR-36/context/ask-run/ask-run.log`): the prompt read Source test-client, Operation `qubes.Git+public`, Target
test-sys-git, OK enabled in all three screenshots. `main` and revert: `allowed to test-sys-git`, the client received
`010594713d5d... HEAD` (`secret` at `94713d5`), the service started `git-upload-pack /home/user/repos/secret`. PR: the
same policy line, nothing received, the service log has only `Params: git-upload-pack 3 secret`. The PR screenshot
differs from the `main` one only inside the OK button (hover shade), so it is its own capture. The "[dom0] Qubes OS
Update" title bar at the top of all screenshots is stale paint: the window list had only the desktop, the panel and
the prompt. Cleanup after each run: both qubes and `29-e2e-rcus-ask.policy` removed (SWAP.log NOTE END 12:06:17Z for
run 5); `/root/e2e/RCUS` and `/tmp/rcus-*` removed at 12:10Z; no package change; `rpm -V` shows the same two
pre-existing lines before and after (`/var/run/qubes`, `/etc/qubes-rpc/policy.RegisterArgument`).

### Script-level check

`e2e/dash-unit.sh` re-run at 12:07Z with the current script under dash 0.5.12 (on the lane host, private `/tmp`): with
`main` and the revert, the stdin name is served whether the argument matches, differs, is unset or is empty; with the
PR only the matching call is served and the other three exit 1.

### Proof page, council, queue

Proof folder `proof-for-publish/unman__shaker__git-repo-argument-debian/`: README by Claude Opus 5.5,
`style-check --kind issue --sec` 0 failures 0 warnings, `render_md.py --check` 0 errors 0 warnings, rendered and
checked at desktop (light) and phone (dark) widths. Council round 2 (`--kind shape`, tree bf2de57): clean, answered in
round-2/RESPONSES.md, TREE.txt recorded; round-1 RESPONSES.md synced to the lab host. Before queueing (12:19Z):
`refs/pull/36/head` and the fork branch are `45a0870`, `main` is `963a992`, the snapshot of 12:04Z has 0 comments and
0 reviews. Queue item: `JUDGE-QUEUE/items/RESUBMIT-CODE-unman-shaker-36.json` (pr-keep).
