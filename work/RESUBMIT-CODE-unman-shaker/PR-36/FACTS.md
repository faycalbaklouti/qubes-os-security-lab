# Facts for the text of unman/shaker#36 (code kept, 15 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (commit `45a08709`, tree
`bf2de574`), the two proof pages and their logs, and the repository at `main` `963a9925`. The thread was read at
10:46 UTC (anonymous API: open, no comment, no review; the fork branch and `refs/pull/36/head` are still `45a0870`).

Each line is one fact with a suggested place: V visible, F fold, P proof page only, X drop. The letter in brackets is
the reason a visible fact has: S symptom, G security grounds, C cause, W why this fix, T verification, L limit,
R reference.

Proof pages, both made on this exact tree (installed `qubes.Git` SHA-256: `c00fa0b9...` for `main` and for the PR
reverted, `b9dc3002...` for the PR, equal to this PR's file):

- P2, new, 15 Dec: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c0f8d995d825c813c6a1a86c368a4f70b79b410d/proofs/unman__shaker__git-repo-argument-debian/README.md (the publisher puts the permalink of
  `proofs/unman__shaker__git-repo-argument-debian/README.md` here; README by Claude Opus 5.5, `style-check --kind
  issue --sec` 0 failures 0 warnings, `render_md.py --check` 0 errors 0 warnings). Three trees each: `main`, the PR
  head, the PR reverted (`f98ec80`). Its tables:
  - A1-A3: the per-repository rule from the README, on the template of the formula (debian-13-xfce, `/bin/sh` is
    dash), with the states `git.install` and `git.install_client` applied by `qubesctl`. A1 the one-line
    reproducer, A2 clone of `secret`, A3 force-push into `secret`, all through the `qubes.Git+public` grant.
  - B1-B3: the default rule of the formula, `qubes.Git * ... ask`, on bare-metal Qubes OS 4.3.2 with the real dom0
    prompt, allowed as a user would. B1 policy log, B2 what the client received, B3 the log of `qubes.Git`.
    Whole-screen captures in `shots/`.
  - C1-C5: must keep working. C1 clone, commit, push of `public`; C2 `git init`, remote and `git pull` as the README
    shows; C3 `qubes.Git+secret` refused by policy; C4 the README's any-repository rule clones `secret`; C5 the same
    rule with a call that has no argument.
  - `logs/dash-unit.txt`: `qubes.Git` of each tree under dash with an argument that matches, differs, is unset or
    is empty.
- P1, published 12 Dec, bare metal, Fedora 44 qubes:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/792630e9e6395b8177d225c928aeb55a3bad7ca4/proofs/unman__shaker__git-repo-argument/README.md

Use P2 as the one proof link in the visible text; P1 can be named in a fold or left out.

## The change as it is now

- Commit `45a08709459b30a9d7b90869b3eef21c7cba59ee` on `main` `963a992539822518245dfb40533f909e33cac51e`, tree
  `bf2de5749eca4d585f9f6fac39f383ead6e1a239`, signed. Nothing is pushed.
- Diff against `main`: 1 file, 3 insertions. One check in `git/qubes.Git` after the two format checks,
  `[ "$repo" = "$QREXEC_SERVICE_ARGUMENT" ] || exit 1`, and a two-line comment saying why.
- Commit subject, unchanged: "git: serve only the repository named in the qrexec call". The PR title is that subject
  plus `[sec:mid]` (the live title already ends with it; the 14 Dec kind sweep kept `sec:mid`). The new default-rule
  result widens who is affected but stays within an opt-in formula; re-judging the priority is the judge's call
  (D4.1a, D4.4).
- Commit message: `PR-36/commit-msg.txt`. Its first sentence names `git-qrexec` and `qubes.Git+REPO`, so the text's
  first sentence comes from fact 1, not from the commit message (D2.1).

## Security grounds (D4.1), for the first lines

| Slot | Fact | Source |
|---|---|---|
| Attacker | A compromised client qube that dom0 policy allows one repository in sys-git. It controls what it writes on the service's stdin. | README lines 65-78 at 963a992 |
| Boundary | dom0 policy's grant for one named repository: the other repositories in sys-git belong to other qubes and to sys-git. README line 76: "These rules will allow QUBE to access the REPO repository on sys-git, but no other." | README |
| Precondition | sys-git set up with this formula (opt-in: shaker's `git` states or the `3isec-qubes-git` package), under either rule it documents: a rule naming one repository, as the README shows, or the default rule `git.create` writes, `qubes.Git * @anyvm @anyvm ask`. Under the default rule the dom0 prompt names the repository the client put in the call, and the user decides on that name. | `git/create.sls` line 32; P2 B |
| Shown | On Qubes OS 4.3.2 with real qrexec: a client allowed only `qubes.Git+public` read `key.txt` from `secret` and replaced the history of `secret` with a force-push (formula states on debian-13-xfce). Under the default rule, the dom0 prompt read `qubes.Git+public`; allowing it served `secret` to the client (bare metal). With the change all three are refused, and `secret` keeps its first commit. | P2 A1-A3, B1-B3; P1 rows 5-6 |

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | A qube limited to one repository in sys-git can still read and overwrite another repository there: the service serves whatever repository name the client sends. | V [S] | P2 A1-A3 |
| 2 | Who: users of the sys-git formula, under both rules it documents: the per-repository rules in the README, and the default `ask` rule, where the prompt shows the repository the client named in the call. | V [S], a few words | README lines 70-78; `git/create.sls` line 32; P2 B |
| 3 | Grounds: the four slots above, in the first lines. | V [G] | above |
| 4 | Cause: `git-qrexec` names the repository in the qrexec call (`qubes.Git+REPO`), which dom0 policy checks and the prompt shows, and also writes it on stdin. `qubes.Git` serves the name from stdin and never reads `QREXEC_SERVICE_ARGUMENT`. | V [C], one sentence | `git/git-qrexec` line 6, `git/qubes.Git` line 5 at 963a992; qubes-core-qrexec `qrexec_policy_agent.py` lines 491-493 |
| 5 | The per-repository design is unman's: f67aea1 ("Sys-git - allow fine grained access controls in policy file", 2022) added `+$3` to the call and the README rules, and left `qubes.Git` as it was. | F, or X | `git show f67aea1` |
| 6 | The change: `qubes.Git` exits when the name on stdin differs from `QREXEC_SERVICE_ARGUMENT`, after the existing format checks and in their `|| exit 1` style. | V [W] | diff |
| 7 | Why this design: it refuses a mismatch instead of serving another repository, and the shipped `git-qrexec` sends the same name in both places, so clients need no update and normal use doesn't change. | V [W], one clause | `git/git-qrexec` line 6; P2 C1-C2 |
| 8 | One example, the reproducer (D1.3), from a qube allowed only `qubes.Git+public`: `printf 'git-upload-pack 3 secret\n0000' \| qrexec-client-vm sys-git qubes.Git+public \| head -c 200` prints the ref advertisement of `secret` on `main` and nothing with the change. | V [S][T] | P2 A1, `logs/test-main.log`, `logs/test-pr.log` |
| 9 | Verification: Qubes OS 4.3.2 (qubes-core-qrexec 4.3.15) with the template of the formula: a sys-git qube and a client on debian-13-xfce, set up with the `git.install` and `git.install_client` states from `main`, from this branch and from this branch reverted; the default `ask` rule ran on bare metal with the real dom0 prompt. | V [T], one or two sentences | P2 "Environment", "How it was run" |
| 10 | Result: on `main` and with the change reverted, the client read `key.txt` from `secret` and its force-push replaced the history of `secret`; with the change both were refused and `secret` kept its first commit. | V [T] | P2 A2-A3 |
| 11 | Result under the default rule: the dom0 prompt read `qubes.Git+public` (source the client, target the sys-git qube); allowing it served `secret` on `main` and with the revert, and nothing with the change. | V [S][T], one clause | P2 B1-B3, `logs/ask-run.log` |
| 12 | Normal use on all three: clone, commit and push of `public` with the shipped `git-qrexec`; `git init`, remote and `git pull` as the README shows; a direct `qubes.Git+secret` call refused by policy; under the README's any-repository rule, `git-qrexec` clones `secret`. | V [T], one clause | P2 C1-C4 |
| 13 | Calls without an argument are refused now; `git-qrexec` has sent one since f67aea1 (2022). Shown live under the any-repository rule; an empty argument was checked at script level under dash. | V, one clause | P2 C5; P2 `logs/dash-unit.txt` |
| 14 | The installed `/etc/qubes-rpc/qubes.Git` was the file of each tree: SHA-256 `c00fa0b9...` on `main` and reverted, `b9dc3002...` with the change. | F | P2 `logs/apply-*.log`, `logs/ask-run.log` |
| 15 | An existing sys-git keeps the old service after a package update until `qubesctl --skip-dom0 --targets=sys-git state.apply git.install` runs again, because `git.spec`'s `%post` applies it only on first install and `install.sls` keeps the file under `/rw/bind-dirs`. Not changed here: running it on every update would start sys-git during dom0 updates and overwrite local edits to the regexes, which the file's comment invites. | V, the first sentence as one line; the rest X | `git.spec` lines 99-102, `git/install.sls` lines 13-24 at 963a992 |
| 16 | Limit: `git.create` itself was not run (on a shared test system it would create a qube named sys-git and edit `30-user.policy`); its prefs were given to the test qubes. | V [L], the one limitation sentence, or F | P2 "What was not covered" |
| 17 | P1 ran on Fedora 44 qubes, where a separate bug in `git-qrexec` hangs clones under bash (our #38, https://github.com/unman/shaker/pull/38). Not needed in the text now that P2 ran on Debian. | X, or F | P1 "What was not covered" |
| 18 | The KVM host of the test system for A and C had KSM on; the bare-metal system for B had it off. Nothing measured depends on timing or memory. | X in the visible text (D2.5) | P2 "Environment" |
| 19 | No issue exists; the PR carries the explanation. | X | `docs/submissions.md` |
| 20 | Proof link: P2. | V [R] | above |

Visible limit: fact 16 is the one limitation sentence.

## Default rule, bare metal (P2 table B)

- Ran 15 Dec 12:05-12:06 UTC on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 kernel 6.18.64-1, qubes-core-qrexec-dom0
  4.3.15-1, KSM off), stock dom0 packages, throwaway qubes `test-sys-git` (the prefs `git/create.sls` sets) and
  `test-client` on debian-13-xfce. Policy for the test client only:
  `qubes.Git * test-client @anyvm ask default_target=test-sys-git`.
- Per tree, the client ran the reproducer of fact 8 against `qubes.Git+public`. The real dom0 prompt appeared
  ("Do you want to allow the following operation?", Source test-client, Operation `qubes.Git+public`, Target
  test-sys-git) and was allowed with Enter (main, revert) or a click on OK (PR).
- `main` and revert: policy log `allowed to test-sys-git`, the client received `010594713d5d... HEAD` (the commit of
  `secret`, `94713d5`), and the service log shows `starting git-upload-pack /home/user/repos/secret`. PR: the same
  policy line, the client received nothing, and the service log has only `Params: git-upload-pack 3 secret`.
- Screenshot for a fold or the visible text, if the prose step wants one (D1.3 counts it as the one example only if
  it replaces the reproducer): the raw permalink of `shots/ask-dialog-main.png` in the published folder (same
  commit as https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c0f8d995d825c813c6a1a86c368a4f70b79b410d/proofs/unman__shaker__git-repo-argument-debian/README.md). It is the whole dom0 screen. The "[dom0] Qubes OS Update" title bar at its top is stale paint
  on the desktop from an earlier session, not a window: the window list at that moment had only the desktop, the
  panel and the prompt. Say nothing about it unless a reviewer asks.
- Not for the text: the dom0 screensaver had been active since the previous day and held the keyboard and pointer, so
  the run deactivated it and activated it again afterwards (P2 "How it was run"; lane NOTES.md). Four earlier tries
  of the helper didn't answer the prompt and are kept in the lane record only.

## Folds (D2.6)

One fold per run, each with the exact commands and output: before (`main`: P2 `logs/test-main.log` and the
any-repository part of `logs/anyrepo2-main.log`), after (this PR: `logs/test-pr.log`, `logs/anyrepo2-pr.log`),
reverted (`logs/test-reverted.log`, `logs/anyrepo2-reverted.log`), and the default rule (`logs/ask-run.log`, the
three arms). Put the `sha256sum` line of the installed `qubes.Git` at the top of each fold.

- Qube names: in the logs of A and C, `e2e-rcus-git` is the sys-git qube and `e2e-rcus-gitc` the client. D6 row 8
  wants qubes named by role, folds included: replace them with `sys-git` and `client` and say once in the fold
  summary that the names were replaced. The proof page names them the same way and keeps the originals in its raw
  logs. The default-rule run already used `test-sys-git` and `test-client`.
- `evil-qrexec` in the traces is `git-qrexec` with `secret` on stdin and `qubes.Git+public` in the call; its
  three-line script is at the top of each test log. Say that once.
- `^@` in the reproducer output is a NUL byte shown by `cat -v`.

## What the body now on the PR lacks under the 14 Dec rules

- No `Models used:` line (D2.1 step 5).
- A five-row table and a second code block in the visible text; D1.3 allows one example.
- The lab qube names in the visible text and the folds (D6 row 8).
- The Fedora and dash paragraph, which P2 makes unnecessary.
- The default `ask` rule (fact 11): the body says nothing about it.

## Model record

| Step | Models | Source |
|---|---|---|
| finding | not recorded | `RESUBMIT-ATTRIB/attribution.json`, entry unman/shaker#36 |
| verification | Claude Opus 5.5 (lane SG on 12 Dec; this lane's Debian runs and the bare-metal default-rule run on 15 Dec), Claude Fable 5.2 and Gemini 4 Carbon (reviews of tracker advisory 56) | same entry; this lane's transcript |
| patch | not recorded (the 12 Dec session that wrote the commit isn't in the records); kept unchanged on 15 Dec by Claude Opus 5.5 | same entry; DECISION.md |
| review | council RESUBMIT-CODE-unman-shaker-36. Round 1 (plan): GPT 6.3 Astra, Gemini 4 Neon, and Claude Opus 5.5 in the slot configured for Claude Fable 5.2. Round 2 (shape, tree bf2de57): GPT 6.3 Astra, Gemini 4 Neon, and Claude Fable 5.1 with Claude Opus 5.5 in that slot | `COUNCIL/RESUBMIT-CODE-unman-shaker-36/round-1`, `round-2` |
| proof page P2 | Claude Opus 5.5 | this lane |
| text | the prose step's model; the body now on the PR is by a session the record doesn't name | same entry |

A line built from the record, without describing our process: `Models used: finding and patch by an unrecorded
model, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by GPT 6.3 Astra, Gemini 4 Neon,
Claude Fable 5.1 and Claude Opus 5.5, text by <prose model>.` Keep `Written with AI assistance.` as the last line.
