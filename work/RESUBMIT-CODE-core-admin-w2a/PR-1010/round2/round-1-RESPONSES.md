# Responses, round 1 (plan), QubesOS/qubes-core-admin#1010

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon,
anthropic/claude-opus-5-5. All three chose option C (withdraw). The revised plan is PR-1010/PLAN.md in the lane
dir.

Scope note: this lane writes no public text. The closing note is written by the prose step from FACTS.md and
gets its own council round.

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| B1: "no boundary is crossed" and "does not take a capability away" exceed the evidence | Accepted. Both sentences are gone. The plan now says: the tests showed that tags are copied and no change in access; the `set-created-guivm` remark is limited to `guivm-*`. "Nothing a user or an attacker can do changes" is replaced by a statement relative to main. |
| B2: "would silently lose it" misstates the behaviour | Accepted. Now: qubesd dropped the four protected tags dom0 had configured and logged a warning for each (our own end-to-end run). The invented second-management-qube example is removed. |
| NB1: "copies the feature" confuses the feature with its contents | Accepted, problem section reworded. |
| NB2: A against B | Accepted; neither is chosen. |
| NB3: test detail if development resumes | Noted for the tracker note; no test is written now. |
| NB4: "a problem statement a maintainer would accept" attributes a decision to maintainers | Accepted. Now: we closed the issue ourselves and no user reported it. Ben's unlinked chat quote is dropped. |
| NB5: keep the artifacts in the tracker, short closing reply | Accepted, section "What C needs". |

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| B1: false capability claim about `set-created-guivm` | Accepted, same change as GPT B1. |
| B2: unverified security premise; maintainer's `security` label on #11317 | Accepted and checked. Shipped policies: `qubes-rpc-policy/85-admin-backup-restore.policy` (feature.Set only from `@tag:backup-restore-mgmt` to `@tag:backup-restore-in-progress`) and the GUI domain formula in `qubes-mgmt-salt-dom0-virtual-machines/qvm/template-gui.jinja` (a GUI qube may set `keyboard-layout` on itself, and all features on `@tag:guivm-<name>` qubes through `admin-local-rwx`). Neither lets a qube that can create qubes have its `tag-created-vm-with` set by a qube other than dom0 in a default setup. The plan states the label, who set it and why `bug` stands. |
| B3: missing owning-layer option; A and B check the wrong layer; A's compliance defects | Accepted. Option D added (check in `on_feature_set_or_remove()`), "Owner of the state" rewritten, A's costs listed. D is recorded as the code to write if someone asks. |
| B4: unplanned closing comment; leaked lab names in the live body | Passed on. The plan fixes the two facts of the closing note; its wording is the prose step's. Scrubbing lab qube names from the body of a PR that is being closed is recorded in FACTS.md as an optional edit for the judge; nobody quoted the body. |
| NB1-NB4 | Accepted: wording fixed, links added, base SHA is only relevant if code is written. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| NB1: the plan left out andrewdavidwong's `security` label | Accepted, now in C0 with the reason `bug` stands. msg06016 is quoted with both sentences. |
| NB2: the capability sentence is only true for `guivm-*` | Accepted, narrowed. The critic's further point (the filter leaves every other tag open, including `backup-restore-mgmt`) is recorded in the tracker note, not in the plan, because it is an argument about a patch that is not being written. |
| NB3: invented setup; "silently" | Accepted, replaced by the result of our own run and the in-tree user of the feature. |
| NB4: the options skip where the input enters | Accepted, option D. |
| NB5: option A is not "as it is" | Accepted, listed under A. |
| NB6: weak evidence; missing history | Accepted: exact quote and URL for msg06016, the #230 statement as a paraphrase with its link, the chat quote dropped, commits 2942f8bc and 6f87f310 added. |
| NB7: fix the content of the closing note in the plan | Accepted as facts for the prose step (section "What C needs"); the example sentence of the critic is not copied into this lane's files. |
| NB8: fresh read of #1010 and #11317 by the judge | Accepted, in "What C needs". |
| NB9: sentences failing D0 | Accepted for the plan. |
