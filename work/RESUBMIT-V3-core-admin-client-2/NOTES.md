# RESUBMIT-V3-core-admin-client-2: lane notes

Lane host: aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Model of this lane: anthropic/claude-opus-5-5 (lane.conf "anthropic/claude-opus-5-5 high"; the writer gate's choice while Fable 5.2 and 5.1 are constrained).

skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council clear-human-communication (description and header read; sentence rules applied through description-quality D0) 2026-12-16T04:41:06Z
guide read: qubes-core-admin-client (references/repos/qubes-core-admin-client.md) 2026-12-16T04:41:06Z
rules read: /srv/lanes/AGENTS.md, /root/.omo/agent/AGENTS.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md ("Adding an item") 2026-12-16T04:41:06Z

## Log
- upstream main e0746d6 (cloned from GitHub 2026-12-16T04:41:06Z). PR heads read from GITHUB-SNAPSHOT taken 2026-12-16T04:07:35Z: #543 8df821b6, #544 9b36a8a3, #545 553dbb36, #547 c12b4e7f, #548 55c13757, all on base 9bd168a0.
- Maintainer words: only marmarek's "PipelineRetry" on #544 (2026-12-15T03:05:04Z), which retriggers CI and asks nothing, so no reply is owed. No reviews or inline comments on any of the five.
- Earlier reworks: RESUBMIT-CODE-core-admin-client-w2a (543, 544) and -w2b (545, 547, 548). Neither queued an item. They ran on host <lab-host> (boot_id f5499e3c), not this aws2; /srv/lanes/RESUBMIT-CODE-core-admin-client-w2*/ does not exist here, so their transcripts can't be checked and their code counts as unverified. Their decisions and logs are read as input only; every changed line is written in this session.
- Base: all branches are rebuilt on e0746d6. Main's changes since 9bd168a (9 commits) touch none of the files these PRs change, and the old base fails CI's pylint job (fixed on main by 38dc70d). The patched code of a kept PR is byte-identical to the posted head.
- aws3 and aws4 did not answer ssh at 2026-12-16T04:41:06Z (connect timeout), so CI runs stay on aws2 (one full CI run takes about 2.5 minutes).
- CI image: localhost/rv3cac2-ci:f45, from registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest (d597468d) plus the jobs' before_script packages (work/ci/Containerfile).

- Model: every turn of this session ran on anthropic/claude-opus-5-5; no refusal fallback answered. prose_writer.py ran on claude-fable-5-1 for #544, #547, #548, on claude-fable-5-1 + claude-opus-5-5 for #545 and on claude-opus-5-5 for #543 (its WRITER-OUT lines in PR-<n>/prose.log).
- Duplication counts (C3.7): #543 removal of restore-only tags: 1 place on base (clear_old_tags, before the restore), 2 on head (plus finalize_tags after it; different moments, different qubes). #545 "archive failed" decision: 1 place on base (cleanup_tar2), 1 on head. #544, #547, #548: no new loop, filter or except block.
- Live runs: #545 on the shared nested lab dom0 (two arm sets, package swaps under /root/e2e/LOCK), #543 on perf2bm (the nested lab can't run paranoid restores: the restore disposable gets no GUI session).
- 2026-12-16T06:08:15Z lane finished; STATUS written.
