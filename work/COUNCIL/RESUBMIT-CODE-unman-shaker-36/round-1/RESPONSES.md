# Round 1 (plan): answers, RESUBMIT-CODE-unman-shaker-36

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra, Gemini 4 Neon, and the slot configured for Claude Fable 5.2, which
ran on Claude Opus 5.5 (`actual: claude-opus-5-5` in SUMMARY.md), the author's own model. That critique doesn't count
as another family; its points are answered all the same. All three chose option A: keep commit 45a0870 and tree
bf2de57, no push. No point asked for a code change. The six blocking points are about the proof's scope and the
review and disclosure steps; every point gets one outcome below.

Shortstat against `main` before and after this round: `1 file changed, 3 insertions(+)` both times (no code change).

## GPT 6.3 Astra

B1. F dismisses a gap in the installation and regression tests. Accepted in part; proof work, no code change.
- Done: a live run on the formula's own template, on a standing Qubes OS 4.3.2 lab with stock packages
  (qubes-core-qrexec 4.3.15-1, qubes-core-dom0 4.3.53-1). The sys-git role has `git/create.sls`'s prefs on
  debian-13-xfce (`/bin/sh` is dash), and so does the client. `git.install` and `git.install_client` were applied with
  `qubesctl` from `main`, from the PR head and from the PR reverted (commit f98ec80, whose `git/` equals `main`'s). Each
  arm repeats the six checks of the published table and adds the README's any-repository rule (`qubes.Git *`, the
  README's QUBE2) with a plain `qubes.Git` call that carries no argument.
- Queued: an `ask` arm on bare metal with the formula's default rule (`qubes.Git * ... ask default_target=...`, as
  `git/create.sls` writes it), the real dom0 dialog allowed by pressing Enter as the user, and a whole-screen
  screenshot of the dialog. It waits for the host's package and display locks.
- Not done: installing the `3isec-qubes-git` RPM. Its `%post` runs `qubesctl state.apply git.create` and `git.install`
  on the same `git/` files (git.spec lines 99-102), which the run applies directly. On a shared host `git.create` would
  create a qube named `sys-git` and prepend a rule to `30-user.policy`, which every lane's qubes use. The run gives a
  uniquely named qube the prefs that `git.create` sets instead.

N1. A over C: agreed; the comparison stays where it is.
N2. A over B: agreed; the signed commit stays, and the unknown original writer is recorded apart from this lane's
review (FACTS.md, model record).
N3. D and E: agreed; no force-push for the comment or the subject.
N4. Say visibly that existing installations need `git.install` again: accepted; FACTS fact 16 becomes a visible
clause.
N5. "can read and push every repository there" overstates the shown scope: accepted. FACTS fact 1 now says what was
shown (a client limited to `public` read `secret` and replaced its history); "any repository" stays only as the
mechanism (the service serves whatever name passes its format check).
N6. "the README's policy" conflates the tested `allow` rule with the documented `ask` rule; "nothing new to prove":
accepted. FACTS names the rule each run used; the PLAN wording is corrected (see the decision at the end of PLAN.md).
N7. Placement of evidence: accepted; FACTS already asks for one verification sentence and one proof link visible, one
fold per run, and the model line before `Written with AI assistance.`

## Gemini 4 Neon

B1. Option F misstates the published run; dash execution and the missing-argument case are untested. Accepted. In
the published run only the client's `/bin/sh` was dash; the server ran `qubes.Git` under Fedora's bash. PLAN.md is
corrected. The new live run executes `qubes.Git` under dash on debian-13-xfce with a matching and a mismatched
argument, and with no argument under the any-repository rule. The empty-argument case (`qubes.Git+`, where qrexec sets
`QREXEC_SERVICE_ARGUMENT` to an empty string, qubes-core-qrexec `libqrexec/exec.c` lines 154-155) is covered by a
script-level run under dash (`e2e/dash-unit.txt`): with `main` all four cases serve the stdin name; with the PR only
the matching one does, and the other three exit 1 with nothing served. The untested scope goes to the prose step in
FACTS.md.
B2. The planned model line narrates our review loop: accepted. FACTS.md proposes a plain step-by-model line; the
re-derivation stays in NOTES.md and DECISION.md.
B3. Gate the body edit on a cross-family shape review of bf2de57, and say why keeping is consistent with the 14 Dec
rule on Gemini-written code: accepted. Round 2 is `--kind shape` on tree bf2de5749eca4d585f9f6fac39f383ead6e1a239;
`council.py` runs GPT 6.3 Astra and Gemini 4 Neon first, and the item is queued only when both answer validly, so
at least one reviewer is from a family other than any possible writer. DECISION.md records the reasons: no record
names Gemini as the writer (the attribution entry says unrecorded), the commit was posted on 12 Dec, its code line is
the one this lane wrote independently from `main`, and keeping it avoids a force-push and keeps the proof's file
hash match.

N1. Put the default `ask` rule in the Problem: accepted. If the `ask` arm runs, FACTS states it as shown; otherwise as
following from the code (an approved `ask` becomes the same `AllowResolution` as an `allow` rule,
`qrexec/policy/parser.py` lines 950-985, and the dialog shows service and argument, `qrexec_policy_agent.py` lines
491-493).
N2. Option E's count: corrected. Two of the 11 commits touching `git/` use `Sys-git - ...` (18145a9, f67aea1); one
more is the bare subject `Sys-git` (9217adf). The main evidence stays unman's merge 49ae740, which kept tlaurion's own
subject.
N3. `therefore` in the commit message (W6), and handoff notes on the tag, sentence 1 and qube names: the commit stays
as it is, as the critic says; the handoff notes are in FACTS.md.
N4. The `%post` trade-off: accepted into FACTS fact 16 (running `git.install` on every update would start sys-git
during dom0 updates and overwrite local edits to the regexes that the file's comment invites).

## Slot configured for Claude Fable 5.2 (ran on Claude Opus 5.5)

B1. Install debian-13-xfce on bare metal, run `git.create` and `git.install`, repeat the table with a Debian client,
and click a real `ask` dialog. Accepted except `git.create`: the Debian run is on a standing lab that already has
the template (as above), and the `ask` arm with a real click is queued on a bare-metal host that has it.
`git.create` stays out on shared hosts, as answered to GPT B1.
B2. Shape review by another family before the body edit; look up the writer in L3b's transcripts first. Accepted as
Gemini B3. The lookup was done by the attribution lane: `RESUBMIT-ATTRIB/attribution.json`, entry unman/shaker#36,
says the original commit "was written by an unrecorded session" and none of its added lines appear in the searched
session stores. L3b's session isn't in any store on this host. So the line says the writer isn't recorded.
N1. "unknown" in the disclosure: as B2; "not recorded" is what the records support.
N2. The model line: accepted (Gemini B2).
N3. Security grounds first, title tag, the default `ask` rule: accepted. The live title ends with `[sec:mid]` (API,
10:46 UTC). The judge is told in the queue item that the default rule is affected too.
N4. Upgrade-path sentence: accepted, with the critic's wording as the suggestion; `git.spec` is not touched.
N5. Calls without an argument are now refused: accepted; FACTS gets the line, and the live run tests it.
