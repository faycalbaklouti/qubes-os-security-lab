#!/usr/bin/env python3
import json
import re
from pathlib import Path

RUNS = Path("/srv/qubes-lab/runs/completion-20261212")
LANE = RUNS / "EXP-U25-ver"
OUT, PLANNED, JUDGE, PROOF = LANE / "out", LANE / "planned", LANE / "judge", LANE / "proof"
QUEUE = RUNS / "JUDGE-QUEUE"
BASE = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob"
NAMES = {
    "P1": "QubesOS__qubes-dist-upgrade__r43-lvm-devices-file",
    "P2": "QubesOS__qubes-core-admin-linux__7000-stale-loop-export",
    "P3": "QubesOS__qubes-issues__btrfs-lvm-devices-file",
    "P4": "QubesOS__dom0__blkid-scans-and-upgrade-keyring-notes",
}
published = json.loads((OUT / "published.json").read_text())
for key, name in NAMES.items():
    assert re.fullmatch(r"[0-9a-f]{40}", published[name]), (key, published.get(name))
URL = {key: f"{BASE}/{published[name]}/proofs/{name}/README.md" for key, name in NAMES.items()}
AI = "Written with AI assistance.\n"
NOTE = OUT / "cleanup-note.txt"
cleanup_note = NOTE.read_text().strip()

INTERNAL = re.compile(r"EXP-U\d|completion-2026|/srv/qubes-lab|/tmp/opencode|JUDGE-QUEUE|claude|gemini|fable|anthropic|\baws\d?\b", re.I)


def assert_public(label, text):
    hits = sorted(set(m.group(0) for m in INTERNAL.finditer(text)))
    assert not hits, (label, hits)


for d in (PLANNED, JUDGE):
    d.mkdir(exist_ok=True)

head = (OUT / "planned-upgrade-lvm-pr.head.md").read_text()
assert head.count("<PROOF_URL>") == 1
traces = (PROOF / NAMES["P1"] / "traces.md").read_text()
pr = head.replace("<PROOF_URL>", URL["P1"]) + traces + "\n" + AI
body = pr.split("\n---\n", 1)[1]
(PLANNED / "upgrade-lvm-pr.md").write_text(pr)
pr_chars = len(body)
print("upgrade-lvm-pr.md: body %d characters (GitHub limit 65536), %d folded blocks" % (pr_chars, body.count("<details>")))
assert pr_chars < 65000
assert_public("upgrade-lvm-pr.md", body)

review = (OUT / "planned-pr246-review.md").read_text()
assert review.count("<PROOF_URL>") == 1
(PLANNED / "pr246-review.md").write_text(review.replace("<PROOF_URL>", URL["P2"]))
review_post = review.split("\n---\n", 1)[1].split("Facts behind each sentence", 1)[0]
assert review_post.rstrip().endswith("---") and "```suggestion" in review_post
assert_public("pr246-review.md", review_post)

head3 = (OUT / "planned-btrfs-devices-file-issue.head.md").read_text()
assert head3.count("<PROOF_URL>") == 1
t3 = (PROOF / NAMES["P3"] / "traces.md").read_text()
assert t3.count("EXP-U25-03 ") == 4, t3.count("EXP-U25-03 ")
t3 = t3.replace("EXP-U25-03 ", "")
issue = head3.replace("<PROOF_URL>", URL["P3"]) + t3 + "\n" + AI
(PLANNED / "btrfs-devices-file-issue.md").write_text(issue)
ibody = issue.split("\n---\n", 1)[1]
assert_public("btrfs-devices-file-issue.md", ibody)
heads = re.findall(r"^### .*$", ibody, re.M)
assert heads == ["### Qubes OS release", "### Brief summary", "### Steps to reproduce", "### Expected behavior",
                 "### Actual behavior", "### Additional information"], heads
print("btrfs-devices-file-issue.md: body %d characters, headings ok" % len(ibody))

L = str(LANE)
manifests = {
    "EXP-U25-upgrade-devices-file": {
        "id": "EXP-U25-upgrade-devices-file",
        "lane": "EXP-U25",
        "kind": "new-pr",
        "target": "QubesOS/qubes-dist-upgrade, new PR against main (2e5077735aab, release 4.2.5). Title: "
                  "r4.3: build the LVM devices file only from devices R4.2 used [sec:mid]",
        "planned": [
            f"{L}/planned/upgrade-lvm-pr.md",
            f"{L}/patches/qubes-dist-upgrade-0001-r4.3-lvm-devices-file.patch",
            f"{L}/proof/{NAMES['P1']}/README.md",
            f"{L}/proof/{NAMES['P1']}/tested-paragraph.md",
            f"{L}/SUMMARY.md",
        ],
        "proof": URL["P1"],
        "not_before": "",
        "notes": (
            "Verified by the separate verifier lane EXP-U25-ver on 13 Dec (SUMMARY.md, section 01): confirmed, kind sec, "
            "priority mid. Fresh labs, upgrades (stages 2 to 6) of one R4.2.4 image with the official 4.2.5 packages and "
            "with the patched package, then the official stage 5 again and the patched one again. New against EXP-U25: "
            "the effect on the default pool is now shown without help (after the official upgrade sys-net made "
            "qvm-create and qvm-start fail on the default pool, logs/u25vu-a1-vu08.txt and logs/u25vu-a1-vu09.txt), and "
            "the patch was revised. "
            "Why sec:mid: regression of the QSB-078 fix on the upgrade path, in the opt-in setups QSB-078 named; the "
            "attacker must already control a qube that runs during the upgrade; the shown effect is availability, no "
            "access to other qubes' data was shown. Only the ephemeral-volatile setup was upgraded for real; the "
            "file-pool setup is shown for the stage 5 code alone. "
            "Use the patch in EXP-U25-ver/patches, not the one in EXP-U25/finding-01/patch: it differs in three places "
            "(logs/13-patch-diff-vs-lane.txt). One commit on main 2e5077735aab, author faycalbaklouti "
            "<133955468+faycalbaklouti@users.noreply.github.com>, unsigned: sign with C639016166787AC6. It applies to "
            "main and the script in the tested package equals main plus the patch (logs/14-patch-checks.txt). The "
            "subject is 60 characters; this repository's own subjects carry no prefix, so the judge may drop 'r4.3:'. "
            "Before posting, check that main is still 2e5077735aab and that nobody opened a PR or issue for this (none "
            "on 13 Dec 20:21 UTC, logs/11-upstream-state.txt). "
            f"The planned body has the proof link and four folded traces filled in (about {round(pr_chars, -3):,} "
            "characters). It still needs the steps the rules ask for before any post: prose pass, clarity judge, "
            "maintainer-view review. "
            "No embargo applies and it does not go to the Qubes security team in parallel (standing rules: public, never "
            "both). It is a security fix, so the 'existing user reports first' steer and the hold on low-priority PRs do "
            "not apply; we have no open PR in this repository. "
            "Not tested, and said so in the body: stage 1, a user-set global_filter through a whole upgrade, an R4.2 "
            "install on Btrfs, UEFI, real hardware; both labs kept booting the R4.2 dom0 kernel because the kernel "
            "package was not installed (not investigated). Also not tested: whether sys-net can still be shut down "
            "while its colliding volume group is visible. "
            "Related but different: qubes-issues#11407 and qubes-core-admin-linux#255 (the initramfs ignores the devices "
            "file)."),
    },
    "EXP-U25-fix7000": {
        "id": "EXP-U25-fix7000",
        "lane": "EXP-U25",
        "kind": "comment",
        "target": "QubesOS/qubes-core-admin-linux#246 (open draft by crass, head 821b1e47): one pull request review, "
                  "event COMMENT, with one inline suggestion. No new PR.",
        "planned": [
            f"{L}/planned/pr246-review.md",
            f"{L}/patches/qubes-core-admin-linux-pr246-suggestion-on-top.diff",
            f"{L}/proof/{NAMES['P2']}/README.md",
            f"{L}/SUMMARY.md",
        ],
        "proof": URL["P2"],
        "not_before": "",
        "notes": (
            "Changed by the verifier lane EXP-U25-ver on 13 Dec (SUMMARY.md, section 02). The bug is confirmed, kind "
            "bug, priority mid: nobody outside dom0 can trigger it, but on a Btrfs install the stale entry ends up "
            "pointing at another qube's private volume. The PR planned by EXP-U25 (EXP-U25/planned/fix7000-pr.md and its "
            "patch) must NOT be sent: QubesOS/qubes-core-admin-linux#246, an open draft from 18 Nov 2026, already fixes "
            "#7000. EXP-U25's duplicate check missed it; #246 does not mention #7000, so the issue shows no link to it "
            "(logs/18-issue-7000-timeline.txt). A second PR for the same line would compete with it. "
            "What is worth posting instead is one review on #246: it fixes #7000 in a live test; with marmarek's draft "
            "tests (QubesOS/qubes-core-admin#805) all nine dom0 list tests pass once test_003 waits for udev; and #246 "
            "marks every loop partition for export, for which a tested two-token suggestion exists. The planned text "
            "names the log behind each sentence. Five builds were tested (official, EXP-U25's rule, #246, and two "
            "variants of #246). "
            "Form, per section 2 of the qubes-maintainer-review skill: one review bound to the PR head, a body of three "
            "sentences plus the proof link and the disclosure line, and one inline comment with a suggestion block on "
            "system-config/00-qubes-ignore-devices.rules, right side, lines 21 to 29. Validate the lines against the "
            "live diff first (the hunk is @@ -20,6 +20,14 @@). "
            "Rule check: #246 is another contributor's draft. The skill covers this post: 0.1 (a PR directly tied to our "
            "finding), 0.2 (the one finding is a bug that PR's own rule introduces), 0b.3 ('offer a suggestion there "
            "instead of competing'). ~/AGENTS.md section 6 says 'keep defects found in someone else's PR out of that "
            "thread (separate issue or PR, or the tracker)'; the user's words behind it (4 Dec) were about unrelated "
            "defects. If the judge reads it more strictly: post the body without the inline finding, or one diagnosis "
            "comment on qubes-issues#7000 instead (it is labelled needs diagnosis, skill 0b.4), and leave the partition "
            "point in the tracker. "
            "Before posting: re-read #246, #805 and #7000 (state of 13 Dec 20:21 UTC in logs/11-upstream-state.txt: no "
            "review, only a codecov comment); if the head moved or a maintainer reviewed it, adapt or hold. Check "
            "matrix/matrix-inbox.jsonl for an invisiblethingslab.com answer after 2026-12-13T00:25Z about continuing "
            "work on existing user reports and hold if it asks to stop or slow down. The text still needs the prose "
            "pass and the clarity judge. "
            "Loose end outside this item: ISSUE-FIX-CLAIMS.txt line 24 says #7000 has no fix."),
    },
    "EXP-U25-btrfs-devices-file": {
        "id": "EXP-U25-btrfs-devices-file",
        "lane": "EXP-U25",
        "kind": "new-issue",
        "target": "QubesOS/qubes-issues, GraphQL createIssue with issueTemplate \"Minor bug report (Markdown template)\" "
                  "and the Bug type. Title: Btrfs installs have no LVM devices file, so a qube can block an LVM pool "
                  "added later [sec:low]",
        "planned": [
            f"{L}/planned/btrfs-devices-file-issue.md",
            f"{L}/proof/{NAMES['P3']}/README.md",
            f"{L}/SUMMARY.md",
        ],
        "proof": URL["P3"],
        "not_before": "",
        "notes": (
            "Verified by the separate verifier lane EXP-U25-ver on 13 Dec (SUMMARY.md, section 03): confirmed, kind sec, "
            "priority low. Same class and same setup (a) as QSB-078, on a fresh R4.3.2 install with the installer's "
            "Btrfs layout. Shown: with no devices file, a qube on the Btrfs pool blocks start, creation and resize of "
            "qubes in an LVM pool the user added, until that qube stops. Not shown: access to other qubes' data. New "
            "against EXP-U25: no prepared attacker is needed, any attached disk that already carries a volume group keeps "
            "the file from being created (logs/u25vb-vb08.txt, part D, D3); and 'lvmdevices --adddev' next to pvcreate "
            "prevents and repairs it, tested in both orders. "
            "Low because a Btrfs install with a second LVM pool is uncommon, only that pool is hit, and it ends when the "
            "qube stops. It was found by testing, with no user report. Under marmarek's steer it goes upstream only as a "
            "security item; if the priority judge does not accept sec, keep it in the tracker (held/) and do not post. "
            "No PR goes with it: the fix belongs in the installer or first-boot setup (create the empty devices file as "
            "qubes-dist-upgrade already does with 'lvmdevices --refresh --update'), and that change is not built or "
            "tested. The issue text says so. A one-line addition to the secondary-storage guide in qubes-doc is tested "
            "and could be a companion PR if a judge wants the issue to come with one; six qubes-doc items from EXP-U28 "
            "are already queued, so pace it. "
            "Duplicate check: no issue or forum post found for 'Not creating system devices file' or for a missing "
            "devices file on Btrfs installs (logs/12-duplicate-searches.txt and the forum searches listed in "
            "SUMMARY.md). The planned text has the proof link and traces filled in and uses the six official headings; "
            "it still needs the prose pass and the clarity judge. Four headings in its traces had the audit's internal "
            "label, which the planned text leaves out; the tracker copy of the traces keeps it."),
    },
}
XCHECK = (" Cross-check by two model families (EXP-RULES rule 7): only partly met. Gemini 4 Neon ran part of the evidence "
          "runs in fallback turns, but the verdict and the texts were written by Claude Fable 5.2 alone (MODELS.md in the "
          "verifier's lane dir). A second-family read of SUMMARY.md and the proof README is still open; nothing here "
          "claims it happened.")
for m in manifests.values():
    m["notes"] += XCHECK
for d in ("claimed", "held", "done"):
    taken = [p.name for p in (QUEUE / d).glob("*") if "U25" in p.name.upper()] if (QUEUE / d).exists() else []
    assert not taken, (d, taken)
for name, m in manifests.items():
    for path in m["planned"]:
        if not path.endswith("SUMMARY.md"):
            assert Path(path).exists(), path
    text = json.dumps(m, indent=2, ensure_ascii=False) + "\n"
    (JUDGE / f"{name}.json").write_text(text)
    item = QUEUE / "items" / f"{name}.json"
    assert item.exists(), item
    item.write_text(text)
    json.loads(item.read_text())
    print("manifest written:", item.name, len(text), "bytes")

summary = (OUT / "SUMMARY.md").read_text()
for key in NAMES:
    assert "{{%s}}" % key in summary
    summary = summary.replace("{{%s}}" % key, URL[key])
summary = summary.replace("{{CLEANUP}}", cleanup_note)
assert "{{" not in summary
(LANE / "SUMMARY.md").write_text(summary)
refs = sorted(set(re.findall(r"`((?:logs|patches|planned|judge|build)/[\w.+-]*)`", summary)))
missing = [r for r in refs if not (LANE / r).exists()]
print("SUMMARY.md written, %d file references, missing: %s" % (len(refs), missing))
print("last table row is on line", [i for i, l in enumerate(summary.splitlines(), 1) if l.startswith("| 05.")])
print("FINISH_STEP_DONE")
