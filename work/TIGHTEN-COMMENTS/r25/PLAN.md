# PLAN r25: our review 6324499544 on crass's draft QubesOS/qubes-core-admin-linux#246

## Problem
Our review body of 14 Dec 03:57 UTC puts the setup, the result and the effect into one 40-word first sentence, says
"in a nested VM", joins two findings with a semicolon and ends with the bare disclosure line. Nobody has replied.
The PR is another contributor's draft that fixes a user-reported issue (QubesOS/qubes-issues#7000).

## Options
A. Change the closing line only.
B. Rewrite as one short factual note: the result first, how it ran, what happens without the commit and who can
   trigger it, the result of the #805 tests, the link.
C. Cut the body to one line and keep only the inline comment, because we now post few unsolicited reviews.

## Trade-offs
C would remove a test result crass can use from a review that is already posted, and would leave the inline comment
without its test basis. A keeps the long first sentence. B is the "one short factual note (what breaks, how to
reproduce, proof link)" our rule allows for a confirmed regression in someone else's code; the regression itself is
in the inline comment (r27).

## What the maintainers would prefer, with evidence
- marmarek on an earlier unsolicited review of ours: "it's really hard to read"
  (https://github.com/QubesOS/qubes-core-vchan-xen/pull/48).
- marmarta: "please test them on an actual Qubes OS machine"
  (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366): a test report on a draft is welcome.
- QSB style for limits (security-writing.md): the limit as precise as the effect, here "someone in dom0 has to attach
  the stale entry".

## Choice
B. One sentence is new in the visible text: "Nobody outside dom0 can trigger this: someone in dom0 has to attach the
stale entry." It is on the linked page in these words and limits the sentence before it; it adds no claim.

## Claims, each with the place a reader can check it (record.md is the linked page)
| # | Sentence (short) | Where |
|---|---|---|
| 1 | fixes #7000 in my test | Result table, row "draft #246, unchanged": 0 stale entries, attach refused |
| 2 | RPM, v4.3.26 plus this commit, fresh R4.3.2 Btrfs install in a KVM virtual machine | Setup; "Evidence tier: live runs in a nested Qubes lab (KVM ...)" |
| 3 | the next qube that starts takes the freed loop number; the stale entry stands for its private volume | Result, first paragraph; "The steps" 3 and 4 |
| 4 | another qube read the private volume | "the other qube read: xvdi 2G 1 VER-VICTIM-PRIVATE-MARKER" |
| 5 | nobody outside dom0 can trigger this | Result, first paragraph, last sentence |
| 6 | nine tests of #805 pass with one change to test_003 (udevadm settle after the detach); as written it failed with every build | Result table (9 of 9) and the paragraph under it |
| 7 | each test run alone in dom0, not under the project's test runner | "The tests of #805"; "Not covered" |

## Model record for the last line
The tests: lane EXP-U25-ver, whose own model note says the three-arm run was Gemini 4 Neon's (a refusal fallback,
reworked from Claude Fable 5.2's first script) and that finding and building #246, the #805 tests, the variants, the
verdict and the planned text were Claude Fable 5.2's (session mix: Fable 58.5%, Gemini 4 Neon 41.5%). The posted text
was edited by the judge JQ-EXP-U25-ver on Claude Opus 5.5. This text: Claude Fable 5.2.

## After round 1 (answers in RESPONSES-round-1.md)
The sentence "Nobody outside dom0 can trigger this ..." was removed: all three critics read it as a claim the
posted review doesn't make. Nothing in the text is new against the posted review now. Claim 3 reads: detached loop
devices stayed in `qvm-block`; the next qube reused their loop numbers for its volumes; one stale entry had the number
of its private volume ("The steps" 1 to 4 of the record). Claim 6 reads: one test of #805 changed (`udevadm settle`
after `losetup -d`), nine tests passed with this commit, the test as written failed with and without it.

Note after round 2: the marmarta quote (desktop-linux-manager#366) is about our own PRs; it is indirect evidence for a test report on someone else's draft.
