# PLAN: QubesOS/qubes-core-admin#1011 under the 15 Dec standards

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-5), 16 Dec 2026.

## Problem

When a qube starts with the same IP address as a running qube on the same net qube, the net qube's firewall
rules for that address (kept in QubesDB per IP) become the new qube's, so the running qube loses the rules the
user set. Typical case: a clone keeps the original's manually set IP (QubesOS/qubes-issues#11365; marmarek
there: the same IP on several qubes "should be okay, as long as they are not running at the same time").

The PR head (`a64b06fa`, 1 commit, +1093 -31; patch by Gemini 4 Carbon per RESUBMIT-ATTRIB) adds new state
(`_active_net`), setters for `ip`, `ip6`, `netvm` and `default_netvm`, changes clone and qid allocation, and has
a tool `Co-authored-by` trailer.

## Code: reuse the w2a rewrite

Lane RESUBMIT-CODE-core-admin-w2a rewrote it as one `domain-pre-start` handler in `NetVMMixin` (+22 in
`qubes/vm/mix/net.py`) and one unit test in `TC_00_NetVMMixin` (+23), commit `1f6843f5`, tree `1639582a`, base
`a9419362`. Writers: design and first code Claude Fable 5.2, later changes Claude Opus 5.5, both in w2a
(transcripts on aws2, `/srv/lanes/RESUBMIT-CODE-core-admin-w2a/attempt-*/out.jsonl`; the one Gemini span of
14 Dec 16:09-16:19 UTC wrote no code). Its council ended with a clean shape round 7 on tree `1639582a`; it was
run live on bare metal, stock / patched / stock (proof page `1011-revision`). No line of the PR head's Gemini
code survives. Only the commit layout misses the 15 Dec rule.

## Options for the commit layout

A. Two commits: 1 "Refuse to start a qube with an IP in use on its netvm" (`qubes/vm/mix/net.py` +22, the
   current message), 2 "tests: start a qube with an IP address in use" (`qubes/tests/vm/mix/net.py` +23, short
   body, bare `QubesOS/qubes-issues#11365` line). The test needs the fix, so it goes second. Commit 1 passes the
   existing tests (no existing test changes).
B. Keep one commit. Rejected: the 15 Dec rule.

Preferred: A (user rule; the guide counts 80 `tests:` commits in 500). Final tree unchanged (`1639582a`), so no
new live run; each commit gets CI's lint and `qubes/tests/vm/mix/net.py` plus `qubes/tests/vm/qubesvm.py` on its
own; shape round in this lane on the final tree.

## Options for the text

T1. Visible: what breaks (the running qube's firewall rules are replaced when a second qube with the same IP
    starts on the same net qube, e.g. a clone with a manually set IP); the change: refuse such a start with
    "IP address already in use on <netvm>"; halted qubes may still share an address. Limits that change the
    merge decision, one clause each: a second disposable of a disposable template with a manually set IP is
    refused while one runs; two starts at the same moment can both pass; a `netvm` or `ip` change on a running
    qube isn't checked. Testing fold (bare-metal 4.3.2, stock / patched / stock, R1-R3 normal-use checks,
    proof link), one decisive-lines fold, `Fixes QubesOS/qubes-issues#11365`, disclosure sentence.
T2. Only the main case, limits left to the proof page. Rejected: a maintainer merging this needs to know about
    the disposable refusal, a visible behaviour change.

Title: the fix commit's subject plus the tag: "Refuse to start a qube with an IP in use on its netvm [bug:low]".

Our comment of 11 Dec on QubesOS/qubes-issues#11365 described the old head; w2a's FACTS.md noted a correcting
comment owed after the push. That is a separate text; this lane records it for the judge and does not queue it
(non-security comments are stopped unless owed to a maintainer; it corrects our own statement, so the
orchestrator decides).

## Decision after round 1

Layout A (fix, then tests), final tree `1639582a` unchanged. T1 with the preload refill named, the start-only
limit visible, spoiler and per-run folds, the live package distinguished from main. The #11365 correction is
owed after the push, recorded in SUMMARY.md. Next round: shape on tree
`1639582a813d90a49a97c4634d232844aa784698`.
