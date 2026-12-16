# PREJUDGE-20261216-0606-3: judge verdicts for six rework items

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, direct, no fallback in this session), 16 Dec 2026, about 06:10 to 06:40 UTC.
skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (with clear-human-communication rules from AGENTS.md) 2026-12-16T06:10Z.
I wrote none of these patches or texts and changed none of them. Nothing was pushed, posted or mailed, and nothing was created under claimed/, held/ or done/.

| Item | Decision | Reason | style-check (pr-body / commit-msg / shape) |
|---|---|---|---|
| RESUBMIT-V3-core-admin-PR-1032 | post | Tree cae9b0d6 = clean shape round 3; fix and test commits split; body = clean cut text with the recorded deletion and the disclosure; only codecov commented | 0 FAIL 1 WARN / 0 WARN, 0 WARN / 0 FAIL 2 WARN |
| RESUBMIT-V3-core-admin-PR-1036 | post | Tree 4207ceb7 = clean shape round 3; fixture, fix, test commits; live three-arm suspend run of this tree published; body = cut text with one recorded fact fix and two recorded deletions | 0 FAIL 5 WARN / 0, 0, 0 WARN / 0 FAIL 0 WARN |
| RESUBMIT-V3-core-admin-linux-2-PR-251 | post | Same tree as the posted head (5ba87bf2, shape round 3 ship), new message without the tool trailer; prose round clean with one recorded scope restoration | 0 FAIL 2 WARN / 0 WARN / 0 FAIL 1 WARN |
| RESUBMIT-V3-core-agent-linux-3-PR-709 | post | Tree 2ef9fb6a = clean shape round 2; fix and test commits split; prose round clean with one recorded restoration. The plan critic's withdraw recommendation is the orchestrator's call | 0 FAIL 3 WARN / 1 WARN, 1 WARN / 0 FAIL 1 WARN |
| RESUBMIT-V3-core-agent-linux-3-PR-714 | post | Same tree as the posted head (ed6659f6, shape round 2 ship), new message, title to [sec:low] as SEC-KIND-XFAM confirmed, grounds first | 0 FAIL 3 WARN / 1 WARN / 0 FAIL 1 WARN |
| RESUBMIT-V3-core-vchan-xen-PR-49 | hold | Body round has no RESPONSES.md and two unrecorded changes after the cut; the title is not the commit subject and names the old design | 0 FAIL 0 WARN / 0 WARN / 0 FAIL 4 WARN |

Full outputs are in `style/<n>.txt` in this folder, with the tree hash each shape run printed. I ran `--kind shape` without `--last-review`, because no person other than us has reviewed or commented on any of the six PRs.

## What unblocks the held item

RESUBMIT-V3-core-vchan-xen-PR-49 goes back to lane RESUBMIT-V3-core-vchan-xen, with no code change (tree 4871cd11 stays as shape round 4 approved it):

1. Write `COUNCIL/RESUBMIT-V3-core-vchan-xen-PR-49-body/round-1/RESPONSES.md`. The body differs from `cut-body.md` in three places. It restores the sentence about how dom0 is detected (`control_d`), which the lane SUMMARY names. It reverts the cut "including #48's peer-death handling" to "including the peer-death handling from #48", which is not a fact restoration. It also keeps "I sent it to xen-devel as an RFC on 11 Dec and have had no reply.", which the reader quoted in answer 6. Keep or drop each change, with its reason.
2. Set the title. The PR title `vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs [bug:low]` names the earlier design, but the commit is `Defer opening libxenctrl outside dom0`, and builds with today's headers omit the ioctl. Add a `title_file` with `Defer opening libxenctrl outside dom0 [bug:low]`, or record why the old title stays.

## Answers to the WARNs

- 1032 `lead` (body and shape): the first sentence names `qvm-backup-restore --paranoid-mode` because that mode is the precondition of the security grounds, and users know it by that command.
- 1032 `old-tests`: the one removed line is the tag tuple of `test_001_derived_tags_permission`, which black splits once the new tag joins it. No assertion changed.
- 1036 W12 and S6 (semicolon) on the first paragraph: these are cut-round sentences. The S6 long sentence and W12 sit on the shown-result sentence of the security grounds, which is one fact.
- 1036 T6 "This change and QubesOS/qubes-core-admin#999 can merge in either order": the sentence exists to tell the maintainer the merge order with our other open PR on the same timer. `checks/merge-with-999.txt` on the proof page backs it.
- 251 `lead`: the option name is what users type on the kernel command line, so the problem can't be named without it.
- 251, 709 and 714 S6 on the disclosure sentence: it is the required one-sentence form and stays one sentence.
- 709 `lead` and T1 "On every boot under systemd, `mount-dirs.sh` ...": the script is what a maintainer of this package looks for, and the frame says when it runs. Both are acceptable for a [perf:low] item.
- 709 commit-msg `prefix` (`mount-dirs:`) and 714 commit-msg `prefix` (`firewall:`): both prefixes are in the touched files' own history (`mount-dirs: bail out custom-persist for TemplateVMs`, `firewall: avoid crash on qubesdb long path errors`).
- 714 S6 and W11 on "On Qubes OS 4.3.2 with the `ipv6` feature set, I showed ...": this is the shown-result part of the security grounds, which has to name the two rules that were bypassed.
- 714 `old-tests`: the four replaced lines are the expected nft output of `test_003_prepare_rules6`, which pins the old `ip6 nexthdr` string. The body says the updated test fails on the old code.
- 49 `size` and `same-stmt` (shape): the line count and its reason are in PR-49/DECISION.md (C3.1). The repeated `libvchan__check_domain_alive()` calls are the five existing call sites, 5 on base and 5 on head, as answered in round 4.

## Notes for the orchestrator

- 709: plan round 1 (GPT 6.3 Astra) recommended withdrawing the PR. No user reported the problem, the gain is one fewer systemd reload per boot, and boot time wasn't measured. The revision brings it to the current standard as the 16 Dec rework rule asks, and its body claims no speed-up. Whether to keep it open is still your call.
- 714: the fix and the expected-output update of the existing test stay in one commit, because either hunk alone fails `test_003_prepare_rules6`. I accepted this: the other half of the 15 Dec rule is that every commit passes on its own, and the body says the test changed.
- 1032: the proof page's model table says the shipped `admin.py` constant is the first head's line by Claude Opus 5.5. The transcript of RESUBMIT-CODE-core-admin attempt-3 shows that Claude Fable 5.2 typed those same bytes on 14 Dec. Both are Claude models, so this is not a blocker; the lane can correct the line when the proof is next refreshed.
- 1032: issue QubesOS/qubes-issues#11358 still has `[bug:mid]` on GitHub. Its retitle to `[sec:low]` (SEC-KIND-XFAM final, confirmed) waits for its own proof-page condition. The PR already carries `[sec:low]`, which is the tag the evidence supports.
- Older items for the same PRs (RESUBMIT-CODE-core-admin-1032 and -1036, RESUBMIT-CODE-core-admin-linux-w2-251, RESUBMIT-CODE-core-agent-linux-w2b-714, SEC-KIND-SWEEP and SEC-KIND-XFAM for #714, TIGHTEN-POSTS r07 and r24, VCHAN-49-revision) are all held, so none is applied twice. SEC-KIND-XFAM-QubesOS-qubes-core-agent-linux-714 also still has a `claimed/` dir from an earlier worker; I left it alone.

## How each check was done

- Maintainers' word and PR state: the GITHUB-SNAPSHOT (taken 05:11:57Z), then a final read at about 06:30Z. The anonymous API quota was used up (0 of 60 left), so I used `git ls-remote` on each fork branch for the head and the public PR page for comments, reviews and state. Every head equals the item's expected head, every PR is open, and the only other author is the codecov bot.
- Trees and messages: I fetched each bundle into a fresh upstream clone. Each head tree equals `tree_hash`. Applying the last shape round's input patch to the base with `git am` gives the same tree and byte-identical commit messages and authors.
- Authorship: I counted the model of every assistant message in the lane transcripts on aws2 (`/srv/lanes/<lane>/out.jsonl` and `attempt-*`) and in the prose-writer sessions, and listed every edit or write call on the shipped files. All are Claude (Opus 5.5, Fable 5.1; Fable 5.2 for the 1032 constant). lanes4 was unreachable but not needed, because every transcript was on aws2.
- Text: I diffed each body against its last cut text and read the round's RESPONSES.md for every difference. I checked each number in the body against the published proof README at tracker e6bda377 and its folder. Every proof permalink returns HTTP 200.

## Model record

| Step | Model |
|---|---|
| Every check, the six verdicts, this summary | Claude Opus 5.5 (this session; no refusal and no fallback) |
| council.py | not run (no round was missing) |
