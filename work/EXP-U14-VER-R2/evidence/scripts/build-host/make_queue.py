import json
from pathlib import Path

LANE = "/srv/qubes-lab/runs/completion-20261212/EXP-U14-VER-R2"
OUT = Path("/srv/lanes/EXP-U14-VER-R2/work/out/queue")
OUT.mkdir(parents=True, exist_ok=True)

PUBLISH = (
    "Proof not published yet: publish the folder named in 'planned' together with the other five folders in "
    f"{LANE}/proof-for-publish/ (they link to each other; tracker notes for the code-analysis-only parts are in "
    f"{LANE}/tracker-notes/), then replace every TRACKER_SHA in the text (image raw URLs and the README link) with "
    "the tracker commit that publish_and_push.py prints."
)
REVIEW = (
    "This lane could not start subagents: the text still needs the independent clarity judgement, the Opus 5.5 "
    "prose pass and a maintainer-view review before posting."
)

items = [
    {
        "id": "EXP-U14-VER-R2-qm-strict-reset-5554",
        "lane": "EXP-U14-VER-R2",
        "kind": "new-pr",
        "target": "QubesOS/qubes-manager (new PR against main 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b, head branch "
                  "fix/settings-no-strict-reset-5554; fixes the closed user report QubesOS/qubes-issues#5554)",
        "planned": [
            f"{LANE}/planned/pr-5554-title.txt",
            f"{LANE}/planned/pr-5554-body.md",
            f"{LANE}/bundles/qubes-manager-pr-5554.bundle",
            f"{LANE}/patches/qubes-manager-5554/0001-settings-show-and-clear-the-no-strict-reset-option-o.patch",
            f"{LANE}/proof-for-publish/QubesOS__qubes-manager__settings-pci-strict-reset-5554",
        ],
        "proof": "",
        "not_before": "",
        "notes": " ".join([
            PUBLISH,
            "User report: qubes-issues#5554 (marmarek, R4.0, same symptom, closed not_planned by the EOL bot on "
            "2023-08-05), so it qualifies under marmarek's qubes-devel steer. Open and closed issues and PRs were "
            "searched; nothing else covers it (our closed qubes-issues#11357 is the related core fix, not a duplicate).",
            "Commit b6776a109a02ebaf1df66fb6614a3c6f1b3b7ce9 (author and committer faycalbaklouti noreply, unsigned) "
            "on main 55a87fe7, which is still the live main on 14 Dec; re-sign with C639016166787AC6 and check the "
            "tree is unchanged.",
            "Title suggestion [bug:low]: only users who manage no-strict-reset in this dialog are affected and "
            "qvm-pci shows and changes it correctly; mid is arguable because the window shows an option that weakens "
            "device isolation as off, and #5554 was filed at P: default.",
            "Live proof: three arms on the shared nested lab2 (e2e1, Qubes OS 4.3.2, KSM on at L0 and off in dom0, "
            "dom0 boot_id c9003412), 14 Dec 06:25-06:46 UTC: official 4.3.25-1, then 4.3.25-1.0.u14r2pr (tag "
            "v4.3.25-1 plus the settings.py change, same patch id as on main), then official again; restored with "
            "rpm -V clean (SWAP.log END line). Unit: the new tests 2 failed / 2 passed / 2 failed with the fix "
            "reverted; test_vm_settings 291 -> 293 on main, 280 -> 282 on release4.3 (clean cherry-pick). Merge "
            "check: no new conflict with any of the 16 open qubes-manager PRs (#485, #483, #474, #458 share "
            "settings.py and merge cleanly).",
            "Spacing: our last new qubes-manager PRs #485 and #486 opened 2026-12-13 00:55 UTC. Per ben's steer, "
            "answer pending reviews on our open qubes-manager PRs (#484, #485, #486) before opening this one.",
            "Not tested, said in the body: starting a qube with the device (no IOMMU in the lab), main on a live "
            "system (needs a newer core-admin-client than 4.3.2), pointer input (a script pressed the window's "
            "buttons).",
            REVIEW,
            "The one new comment line in settings.py ('# the values qubesd takes as \"on\"') can go if the "
            "reviewer prefers.",
        ]),
    },
    {
        "id": "EXP-U14-VER-R2-dlm-values-after-apply-8753",
        "lane": "EXP-U14-VER-R2",
        "kind": "new-pr",
        "target": "QubesOS/qubes-desktop-linux-manager (new PR against main 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2, "
                  "head branch fix/global-config-values-after-apply-8753; fixes the user report "
                  "QubesOS/qubes-issues#8753, closed in July as probably fixed)",
        "planned": [
            f"{LANE}/planned/pr-8753-title.txt",
            f"{LANE}/planned/pr-8753-body.md",
            f"{LANE}/bundles/qubes-desktop-linux-manager-pr-8753.bundle",
            f"{LANE}/patches/qubes-desktop-linux-manager-8753/0001-global-config-show-the-saved-values-after-Apply.patch",
            f"{LANE}/proof-for-publish/QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753",
        ],
        "proof": "",
        "not_before": "2026-12-15T07:00:00Z",
        "notes": " ".join([
            PUBLISH,
            "User report: qubes-issues#8753 (UndeadDevel, 4.2: the dom0 update qube and the exceptions list show "
            "the old value after Apply), closed 2026-07-30 by marmarta with 'I think this was fixed in 4.3 and/or by "
            "#319'. Both symptoms still happen on 4.3.26 and the code is unchanged on main; the body says so "
            "without arguing. The memory fields (same mechanism, General page) are in the same one-line-per-handler "
            "fix.",
            "Commit 74924d3d7667335fb234d0685fa9144d7f6f2b48 (author and committer faycalbaklouti noreply, unsigned) "
            "on main 364dc8a9, still the live main on 14 Dec; re-sign with C639016166787AC6 and check the tree is "
            "unchanged.",
            "Title suggestion [bug:mid]: a saved setting is silently undone by the next Apply on the same page (a "
            "qube taken out of update checks is checked again, a memory value goes back), and the user report was "
            "P: default; low is arguable because the first Apply saves correctly.",
            "Live proof: three arms on the shared nested lab2 (e2e1, Qubes OS 4.3.2, KSM on at L0 and off in dom0, "
            "dom0 boot_id c9003412), 14 Dec 06:26-06:41 UTC: official 4.3.26-1, then 4.3.26-1.0.u14r2pr (tag "
            "v4.3.26 plus this commit), then official again; restored with rpm -V clean. Unit: 3 failed / 3 passed "
            "/ 3 failed with the fix reverted; full suite 355 -> 356 on main, 301 -> 302 on release4.3 (clean "
            "cherry-pick). Merge check: no new conflict with any of the 22 open PRs; #345 (hippalectryon-0) "
            "changes the same function and merges cleanly.",
            "Spacing: IF4-dlm-missing-device-rules-10896-spaced (same repository) is queued ahead of this one; keep "
            "at least 24 h after it is posted (not_before assumes it posts around 14 Dec 07:00 UTC; move it later if "
            "it posts later). Our open PRs here are #363, #365, #366, #368; marmarta asked on #366 and #362 for "
            "testing on a real system with screenshots, which this proof has (nested lab, said plainly). Answer "
            "pending reviews on our open PRs first.",
            "Not tested, said in the body: main on a live system, pointer and keyboard input (a script set the "
            "fields and pressed the tool's buttons).",
            REVIEW,
        ]),
    },
    {
        "id": "EXP-U14-VER-R2-comment-10754",
        "lane": "EXP-U14-VER-R2",
        "kind": "comment",
        "target": "QubesOS/qubes-issues#10754",
        "planned": [
            f"{LANE}/planned/comment-10754.md",
            f"{LANE}/proof-for-publish/QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754",
        ],
        "proof": "",
        "not_before": "",
        "notes": " ".join([
            PUBLISH,
            "Diagnosis for an open, unassigned issue labelled 'needs diagnosis': the symptoms the reporter describes "
            "on 4.3.24 (a template drops out after it was started and shut down; a removed template stays listed) "
            "reproduce on the official 4.3.24 and not on 4.3.26; they were fixed by d1d371d "
            "(QubesOS/qubes-desktop-linux-manager#293, fixes #10618, first in 4.3.25, in the stable repository since "
            "July). A template that never shows up could not be reproduced on either version. The comment asks the "
            "reporter to retest with 4.3.26. No PR: nothing is left to fix for this report.",
            "Before posting re-read the issue: the last comment is rustybird's on 2026-03-08 and none is ours. Hold "
            "it if a maintainer has answered since, or if it reads as noise.",
            "Live proof: run twice, 13 Dec (private lab) and 14 Dec (shared lab2, boot_id c9003412), official "
            "packages only, real tray menu opened with real pointer input, full-screen captures.",
            REVIEW,
        ]),
    },
]

for item in items:
    path = OUT / f"{item['id']}.json"
    path.write_text(json.dumps(item, indent=1, ensure_ascii=False) + "\n")
    json.loads(path.read_text())
    print(path.name, len(path.read_text()), "bytes")
