# PLAN: unman/shaker#38 rework (code and text)

Problem: `git/git-qrexec` starts a background logging pipeline whose `cat` shares git's stdin with the forwarding
pipeline. dash gives the background job `/dev/null`, bash doesn't, so on Fedora clients (bash) clone, pull and push
hang or fail. The posted PR (one commit, `</dev/null` on that line) must meet the 15 Dec standards: tests in their
own commits, a body written fresh from facts, a short testing fold, the disclosure sentence.

## Code: options

A. Keep commit abb38d4 as posted (tree 2e22e0cf). One redirection on the line that owns the stray stdin. Nothing to
   split: no test framework, no test in the commit. Cost: the subject keeps `git:` where unman writes `Sys-git - `.
B. Re-commit the same tree with a subject in unman's form (`Sys-git - keep logging pipeline off git's stdin`).
   Gains the log style; costs a force-push with nothing to review, and the proof page's patch file and commit
   name no longer match the PR head. Our #36 and #37 kept their `git:` subjects on 16 Dec for the same reason.
C. Change the design: drop the logging line, or redirect inside the subshell (`exec </dev/null`). The first removes
   the maintainer's log, a behaviour change nobody asked for (C3.3); the second is the same effect, longer.

I prefer A. Evidence: unman merged the one contributor PR he took (#21, tlaurion, merge 49ae740) with its own
subject "Update git.spec", so he accepts a contributor's subject form; the fix is the smallest correct one (C3.1),
and Debian clients using dash keep the existing behaviour (observed: 16 of 16 operations before and after).

## Text: what the reader needs

The maintainer, unman, writes short plain issue texts (examples ex2 and ex3, 54 and 66 words) and no PR bodies.
Visible: what breaks and for whom (Fedora clients, bash as `/bin/sh`; Debian works), the cause in one or two
sentences (dash vs bash stdin of a background job), the change and that the log still gets the request line.
Bold testing fold: three to five sentences (Qubes OS 4.3.2, formula states, Fedora 44 and Debian 13 clients,
before and after counts, Debian unchanged, what wasn't tested, proof link). Lower folds: before and after, the
decisive lines only (a few `clone` and `push` result lines and the 30-clone summary), with test qubes named by role
(`server`, `fedora-client`) instead of the lab names. Drop: the container matrix table (on the proof page), the
shell reproducer without Qubes, the versions table, the "separate problem in #36" note beyond one clause.

Options for the visible lead: (1) start from the symptom ("On Fedora client qubes, ... hang"); (2) start from the
cause. (1), because D2.1 asks sentence 1 to name the user-visible problem without code names.

Trailer: no issue to fix or relate to (none exists), then the disclosure sentence written by me, not the writer.

## Decision

After plan round 1 (GPT 6.3 Astra, `round-1/RESPONSES.md`): option A and lead (1), as the critic also chose. Keep
commit abb38d4 and the title; no split; queue as `pr-keep`. The text gains a Debian regression fold and the test
commands in the folds, the lead says "can hang or fail", the cause states only what was observed, #36 is left out.
No revert run: the tree is unchanged (the brief's rule), and the body claims none.

After shape round 2 (Gemini 4 Neon, `shrink`): option A no longer holds. Its `</dev/null` left `; exec cat` as dead
code, and deleting that reader is a removal from the base line. I applied only that removal (commit 3f3ae12, tree
3ba53389), gave the commit unman's subject form (option B's gain, now at no extra cost because a force-push is
needed anyway), and ran the live proof again with all three arms (main, patched, reverted). Shape round 3 (GPT 6.3
Astra) said `ship` on 3ba53389. Queue kind: `pr-revision`.
