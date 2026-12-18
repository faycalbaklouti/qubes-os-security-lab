# Round 3 responses (author: Claude Opus 5.5, lane DOCS-PROOFS-08-A2)

Critic: GPT 6.3 Astra (cut and reader), as council.py recorded. Result: clean, 0 open reader points. This is the last
round (at most three). The final text is the text this round reviewed, with four exceptions, each a one-line correction that brings a sentence back
to its evidence: the phrase narrowed in answer to reader question 5b, the KSM state of the dvm-appmenus page, the tree
named on the linux-utils 156 page, and the paraphrase of the maintainer on the strict-reset 5554 page, all described
below. The exact interdiff is `notes/interdiff-r3-final.diff` in the lane folder. `git diff --shortstat` before and after
the four edits: 26 files changed, 1027 insertions(+), 393 deletions(-) (each replaced words within one line).

No fourth round ran: council.py stops after round 3 unless the orchestrator writes GRANT-ROUND-4. A judge can check the four
lines against their sources, or grant a fourth round to have them reviewed.

## Cuts

None of the 34 cuts was applied. They are style trims with no reader point behind them, and applying them would change the
text after the last round without another review. Several of them would also have dropped facts or made sentences wrong
in the same ways that round 2's RESPONSES.md rejected (for example "The lab name was shortened ... after the run,
including in the script that ran", "Both fail", "These tests cover two earlier fixes", "The stock package prints that error"
without the error text, and the deletion of "Code inspection found it.", the reason the finding stays in the tracker).

## Reader

5. Links into `../../work/`: `render_md.py --check` resolves every relative link, including
   `../../work/QI-fix/proof/QubesOS__qubes-issues__11387/build/` and its `template-ebuild-vs-pr.diff`, and
   `../../work/RESUBMIT-V3-manager/PR-487/FACTS.md`; 0 errors on all 26 pages. Quoted results: `guard.py` found every added
   fenced block verbatim in a log of its folder.
5a. sys-gui-gpu, "two ask lines" against four changed lines: the patch changes two lines of the Salt state, the mouse and
    the keyboard action (`fix.patch`), and each renders to two policy lines, one per target. The page is right as written;
    no change, to keep the reviewed text.
5b. Search page, "a bracket or a parenthesis": the tests typed `[` and `82801I (ICH9`, and the base page said "`[` or `(`".
    A lone `]` is a literal in a Python regular expression and would not raise the dialog, so the rewrite overstated the
    case. Fixed after this round: "an opening bracket or parenthesis". The change narrows the sentence back to the base's
    statement and adds nothing.
5c. 11379, two failures: `f1-tests.txt` has two FAILED lines, one for each test named on the page. They are not quoted
    because they contain a lab directory name. No change.

6. Skimmed sentences: the provenance, scrub and KSM sentences stay for the reasons of round 1. The Gentoo question and the
   "So the stock template ... fails closed" sentence stay: the first is the question of the base page, the second its
   answer. The role-name sentence stays, because it is how a reader maps the roles to the names in the logs. The
   fw-apply-ok display notes stay: they record what was done to the machine around the run.

## After the round: the KSM state of the dvm-appmenus page

A keyword comparison of each base page with its rewrite (`checks/keywords.py`) found one fact that the rewrite had dropped
and the preservation guard could not see, because it was plain prose: the base page of dvm-appmenus-group-info said that
the live `group.info` check ran in a nested lab with "KSM on at L0". Restored as "with KSM on in the host. Nothing here
depends on timing or memory.", the wording the other pages of this patch use and this council reviewed.

## After the round: two claims of mine that read stronger than their evidence

A last check of every new status sentence against the record it cites found two:

- linux-utils 156 said that the head's tree `04cb1399` is "the tree tested here". The page itself says that the live tests
  used packages built from an earlier tree, `11e4dbf9`, which builds the same file copy library byte for byte. It now says
  "the branch described below". The reason given in round 2 for rejecting cut 19 ("drops that this is the tested tree") was
  wrong for the same reason.
- strict-reset 5554 said that the maintainer "asked for a rewrite before a reopen". Her comment asks to "reopen once you
  rewrite this with an actual person". It now says "asked that a person rewrite them before a reopen".
