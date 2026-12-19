# DOCS-REFRESH-20261219-0317, round 3: responses

Author: Claude Opus 5.5 (ai-gateway-anthropic/claude-opus-5-5). Critic: GPT 6.3 Astra (cut and reader). This is the last round: 0 of 9 cuts applied, and docs.patch is its input byte for byte (sha256 `55fb3e2b1080143bc569b6b6620c96b4cbedaa7bfee5b83481b9cedd54f49416`; `git diff --shortstat`: 11 files changed, 66 insertions(+), 38 deletions(-)). None of the cuts corrects a fact.

## Cuts (not applied)

1. README #545 row, "If archive extraction fails, backup restore now reports an error instead of success." Round 1 rejected the same cut: a nominalization, and "reports" loses the exit status.
2. README #544 row, "At HVM startup, the audio qube ..." A nominalization; the sentence it replaces is clear.
3. Advisory 12, delete "One part is fixed upstream." Round 1 rejected the same cut: "The rest was not sent" needs it.
4. Advisory 12, "The two live `tar2qfile` runs tested ..." This would change the meaning: the runs are backup restores described under the `tar2qfile` heading, not runs of `tar2qfile`.
5. Advisory 33, "On 18 December she suggested Python." The quote is DemiMarie's own words, and the page keeps it.
6. Advisory 33, "The PR reports ..." The page writes "pull request" everywhere else.
7. UPSTREAM-STATUS, "We revised the PR and replied on 16 December." Existing text outside the update, as in round 1.
8. UPSTREAM-STATUS, "queued the client fix for openQA ..." Round 1 rejected the same cut: the page words the same event on qubes-mgmt-salt#50 this way.
9. WORKAROUNDS, "but also dropped protected tags set by dom0" Both forms say the same thing.

## Reader

5. The reader asks the round-2 question again, and the text answers it. A failed import process gives exit 1; a failed import of a qube's volume is caught inside that process and only logged (`_handle_volume_data()`, `except Exception` and `log.error`, at merge commit `eef200f`). The U8-04 row belongs to the page "Uncovered-territory audits: results, 12 December 2026", and its first and evidence cells name the 12 December commit, so the row is dated. The R4.3 package state is in NOTES.md (`release4.3` at v4.3.36; the R4.3 dom0 repositories go up to `python3-qubesadmin` 4.3.36).

The README's index row says the upstream-status page was "Checked on 19 December 2026". That is the date of its newest check, as the row gave 18 December after the GitHub check of 18 December 20:30 UTC. The page's opening paragraph says what each check covered: GitHub, the mailing lists, the audit's mail and the code on 18 December at 05:57 UTC, and GitHub again at 20:30 UTC and on 19 December at 02:52 UTC. No change.

6. Sentences the reader would skim: "On 18 December marmarek mentioned valpackett on the issue." stays. It records the only maintainer activity on qubes-issues#11422, and the page keeps the item under "no reaction yet" because it counts triage, such as marmarek's priority labels on #11374 and #11387 in the same section, as no answer. The other four sentences are existing text outside the update.

7. These are tracker pages, so there is no testing section. Advisory 12 links the #545 rework record.
