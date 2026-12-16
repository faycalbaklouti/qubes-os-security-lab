#!/usr/bin/env python3
"""Build the five verdict files from the checks recorded in this session.

Usage: make_verdicts.py live.json outdir
live.json maps item id -> {"pr_head_seen": sha, "last_other_activity_seen": iso or null, "live_title": str}
"""
import hashlib, json, os, sys, datetime

T = "/srv/lanes/PREJUDGE-20261216-0932-2/w/texts"
JUDGE = "claude-opus-5-5 (anthropic/claude-opus-5-5, direct Anthropic, every assistant message of this session; no fallback)"


def sha(p):
    return hashlib.sha256(open(p, "rb").read()).hexdigest()


def title(n):
    return open(f"{T}/PR-{n}/title.txt").read().strip()


def c(result, note):
    return {"result": result, "note": note}


ITEMS = {
    "RESUBMIT-V3-linux-utils-2-PR-157": dict(
        n="157", decision="post", tree="cd1730110f24dfa5f99a86127268b8d899b9b833", title_from="live",
        reason="pr-keep: the signed head 3f04e1ca (tree cd173011) stays and only the body is replaced. The body is the "
               "prose round's cut text with one recorded restoration, and every check passed.",
        checks={
            "1_maintainers_latest_word": c("pass", "No comment, review or label by anyone else (snapshot 09:29Z, PR page and API read at final check)."),
            "2_timing": c("pass", "not_before empty; nothing to answer."),
            "3_council": c("pass", "Plan r1 (1 blocking, answered), shape r2 clean/ship on cd173011 by Gemini 4 Neon (GPT failed, not counted); body r1 cut-only clean; body = cut-body.md + PROOF_URL permalink + restored fold summary 'with this commit reverted' (a required fact, recorded in RESPONSES.md)."),
            "4_authorship": c("pass", "Code by Claude Opus 5.5 (IF2, re-derived to the identical tree in this lane); text by Claude Opus 5.5 (prose_writer WRITER-OUT model=claude-opus-5-5) with GPT cuts; lane transcripts on aws2 are 100% claude-opus-5-5; no Gemini span on a submitted file. lanes4 unreachable (DNS), nothing needed from it."),
            "5_code": c("pass", "pr-keep: bundle head 3f04e1ca = live PR head, tree cd173011 = tree_hash; +1/-1 in unpack.c; author/committer noreply identity, no trailers. Commit is already signed and posted and isn't changed. Its 2 commit-msg WARNs (prefix qrexec-lib:, W12 possessive) are answered in shape r2 RESPONSES (repository history uses qrexec-lib/pack: and similar). shape: 0 FAIL, 0 WARN."),
            "6_text": c("pass", "style-check pr-body: 0 failures, 0 warnings. [bug:low] kept, no security paragraph; Testing fold bold and first, decisive lines only; numbers on the proof page; disclosure sentence last; proof page lists models per step, matching the item and transcripts. 'ran the tests on bare-metal Qubes OS' holds for the end-to-end runs (README: host bare-metal); the fold says the CI commands ran locally."),
            "7_duplicates": c("pass", "Only PR for qubes-issues#10936 in our snapshot and submissions; no other open PR found on the repository."),
            "8_reply": c("pass", "No reply_file; nobody asked for a change."),
        }),
    "RESUBMIT-V3-linux-utils-PR-156": dict(
        n="156", decision="hold", tree="04cb1399946d716dd23bf2ffc74f741b4bc987a7", title_from="file",
        reason="The disclosure sentence says AI agents 'ran every test on bare-metal Qubes OS', but the body's own Testing fold "
               "says the Arch check ran in a container, and the CI commands ran on the lane host, so that sentence isn't true. "
               "Lane RESUBMIT-V3-linux-utils: cut 'on bare-metal Qubes OS' from it (or name both places) in one cut-only prose round; code, tree and the rest are fine.",
        checks={
            "1_maintainers_latest_word": c("pass", "Only the Codecov bot commented; marmarek added 'Low priority' on 9 Dec (label event, no comment); [perf:low] follows it."),
            "2_timing": c("pass", "not_before empty; nothing to answer."),
            "3_council": c("pass", "Code r1 plan (5 blocking, answered), r2 patch clean, r3 shape clean/ship on 04cb1399 (GPT 6.3 Astra; code by Opus). Prose r2 clean; body.md = r2 cut-body.md apart from the proof permalink commit; title = r2 cut-title.txt."),
            "4_authorship": c("pass", "All three commits by Claude Opus 5.5 (aws2 transcripts 100% claude-opus-5-5); body drafted by Claude Fable 5.1 (WRITER-OUT model=claude-fable-5-1), cut by GPT, edits by Opus; no Gemini span."),
            "5_code": c("pass", "Bundle sha matches; head 442aee14, tree 04cb1399 = tree_hash; test commit first, then zlib commit, then 64 KiB commit; per-commit CI log ran on 1929acc/c1707af/7bf1855, whose trees fd5644b2/d4f0e722/04cb1399 equal the final commits' trees (checked in the lane repo); author noreply, no trailers; commit-msg 0 FAIL 0 WARN x3; shape 0 FAIL, 1 WARN size 134 (105 of them the deleted hand-written CRC table, net -64)."),
            "6_text": c("fail", "style-check pr-body: 0 failures, 1 WARN T1 'During file copies,' (accepted in prose r2 RESPONSES). Disclosure sentence 'ran every test on bare-metal Qubes OS' contradicts the fold's container test and the locally run CI commands; the rest (tag, folds, numbers on the proof page, models table) passes."),
            "7_duplicates": c("pass", "Only our PR for this change; no other open PR found."),
            "8_reply": c("pass", "No reply_file; no maintainer asked for the change."),
        }),
    "RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101": dict(
        n="101", decision="hold", tree="56868d63bfa399f3ec548cd4703a78cbbd638eb1", title_from="file",
        reason="The item's own order condition still isn't met: qubes-issues#11389 says #101 'also gives `!` instead of the hash "
               "of `123456` for an empty field', which this revision drops, and no new issue-edit is queued. Lane RESUBMIT-V3-ISSUES-qi-11 "
               "should queue that edit first. Before re-queueing, lane RESUBMIT-V3-mgmt-salt-dom0-virtual-machines should also cut 'built and' "
               "from the disclosure sentence, because the RPMs were built in a fedora:41 container, not in dom0.",
        checks={
            "1_maintainers_latest_word": c("pass", "No comment or review by anyone else."),
            "2_timing": c("fail", "depends_on: a new issue-edit of qubes-issues#11389 is neither queued nor applied; the posted issue body (07:21Z) still describes the dropped fallback change."),
            "3_council": c("pass", "r1 plan (4 blocking, accepted), r2 shape clean/ship on 56868d63, r3 prose cut-only clean; body = cut-body-r1.md with the proof permalink and one recorded whitespace fix (double space collapsed, same rendering); title = cut-title.txt."),
            "4_authorship": c("pass", "Commit and text by Claude Opus 5.5 (aws2 transcripts 100% claude-opus-5-5); the earlier Gemini 4 Neon body is replaced, not reused."),
            "5_code": c("pass", "Head f5009650, tree 56868d63 = tree_hash; +2/-2; author noreply, no trailers; commit-msg 0 FAIL 0 WARN; shape 0 FAIL 0 WARN."),
            "6_text": c("fail", "style-check pr-body: 0 failures, 1 WARN S6 (disclosure sentence long; it has to be one sentence). The disclosure says the AI 'built and tested the packages in dom0', but the proof README says the RPMs were built in a fedora:41 container."),
            "7_duplicates": c("pass", "Only our PR for qubes-issues#11389."),
            "8_reply": c("pass", "No reply_file; nobody asked for the change."),
        }),
    "RESUBMIT-V3-unman-shaker-2-PR-38": dict(
        n="38", decision="post", tree="3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7", title_from="file",
        reason="The revision removes only the dead `exec cat` the shape round found. The tree, body and title are byte for byte what "
               "the last shape and prose rounds approved, and every check passed.",
        checks={
            "1_maintainers_latest_word": c("pass", "No comment or review by unman or anyone else; last update 12 Dec was ours."),
            "2_timing": c("pass", "not_before empty; nothing to answer."),
            "3_council": c("pass", "r1 plan (3 blocking, answered), r2 shape shrink by Gemini 4 Neon (applied: removal only), r3 shape clean/ship on 3ba53389 (GPT 6.3 Astra); body r1 cut-only clean; body = cut-body-r1.md apart from the proof permalink; title = cut-title.txt."),
            "4_authorship": c("pass", "Commit and text by Claude Opus 5.5 (aws2 transcript 100% claude-opus-5-5, WRITER-OUT model=claude-opus-5-5)."),
            "5_code": c("pass", "Head 3f3ae124, tree 3ba53389 = tree_hash; +1/-1 in git/git-qrexec; author noreply, no trailers; commit-msg 0 FAIL 0 WARN; shape 0 FAIL 0 WARN. Subject follows unman's '<Component> - <summary>' form (git log)."),
            "6_text": c("pass", "style-check pr-body: 0 failures, 1 WARN lead (first sentence names /bin/sh): kept, since /bin/sh decides which clients break (body RESPONSES). [bug:mid], no security claim; folds decisive lines only; numbers (4 of 30, 30 of 30, 16 operations, rerun 0 of 30) on the bare-metal proof page; disclosure last; models table matches."),
            "7_duplicates": c("pass", "Lane's anonymous search (round 1): only #36 and ours touch git-qrexec; no issue or other PR reports this bug."),
            "8_reply": c("pass", "No reply_file; nobody asked for a change."),
        }),
    "RESUBMIT-V3-vmm-xen-2-PR-226": dict(
        n="226", decision="post", tree="4e0ce03140b6cd7158336905a6c688f6b7093753", title_from="file",
        reason="The revision keeps only ret plus break on patch 1011's three error exits (+7 -4), on the tree that was built and booted. "
               "The body and title are the last prose round's, and [bug:low] follows PRIORITY-qubes-issues-11354 and the issue.",
        checks={
            "1_maintainers_latest_word": c("pass", "No comment, review or label by anyone else."),
            "2_timing": c("pass", "not_before empty; nothing to answer."),
            "3_council": c("pass", "r1 plan (5 blocking, answered), r2 patch clean by Gemini 4 Neon (GPT empty, not counted), r3 shape clean/ship on 4e0ce031 (GPT 6.3 Astra; code by Opus); body r1 cut-only clean; body = cut-body.md with the proof permalink and one recorded whitespace fix (double space collapsed); title = cut-title.txt."),
            "4_authorship": c("pass", "Commit and text by Claude Opus 5.5 (aws2 transcripts 100% claude-opus-5-5); no w2-lane code taken over; boot traces from RESUBMIT-CODE-vmm-xen-w2 are evidence only, stated as such on the proof page."),
            "5_code": c("pass", "Bundle sha matches; head 61a1cd4a, tree 4e0ce031 = tree_hash on release4.3 b65c59e; release4.3 is now 60777e8 (XSA-552 only, not domctl.c), merge not built and stated in the body and on the proof page; author noreply, no trailers; commit-msg 0 FAIL 0 WARN; shape 0 FAIL 0 WARN; no tests exist in this repository."),
            "6_text": c("pass", "style-check pr-body: 0 failures, 0 warnings. Title [bug:low] = PRIORITY-qubes-issues-11354 ('tag: [bug:low]', covers #11354 and #226) and the issue title; no security paragraph (verdict: dom0 root probe, no attacker). The proof page shows the -22/-12 traces and qvm-start exit 124, and says every later domctl needing the lock waits. The untested 4.19.6-9 merge, bare metal and -EEXIST are named. Disclosure last; models table matches."),
            "7_duplicates": c("pass", "Only PR for qubes-issues#11354 in the snapshot (issue labelled 'pr submitted')."),
            "8_reply": c("pass", "No reply_file; no comment or review."),
        }),
}


def main():
    live = json.load(open(sys.argv[1]))
    out = sys.argv[2]
    os.makedirs(out, exist_ok=True)
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    for iid, it in ITEMS.items():
        lv = live[iid]
        n = it["n"]
        t = lv["live_title"] if it["title_from"] == "live" else title(n)
        v = {
            "decision": it["decision"],
            "reason": it["reason"],
            "tree_hash": it["tree"],
            "body_sha256": sha(f"{T}/PR-{n}/body.md"),
            "title": t,
            "pr_head_seen": lv["pr_head_seen"],
            "last_other_activity_seen": lv["last_other_activity_seen"],
            "checked_at": now,
            "judge_model": JUDGE,
            "checks": it["checks"],
        }
        with open(os.path.join(out, iid + ".json"), "w") as f:
            json.dump(v, f, indent=1)
            f.write("\n")
        print(iid, v["decision"], v["body_sha256"][:12], v["title"], v["pr_head_seen"][:12], v["last_other_activity_seen"])


main()
