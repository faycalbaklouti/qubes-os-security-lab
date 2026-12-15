#!/usr/bin/env python3
import hashlib
import json
import os
import re
import subprocess
import sys

lane, current_json, out_path, read_time, main_now = sys.argv[1:6]
repo = lane + "/src/qubes-core-admin-linux"
branch = "fix/dracut-lvm-system-devices"
base = "/srv/qubes-lab/runs/completion-20261212/REV-255-FABLE"
council_local = "/srv/lanes/council/REV-255-FABLE"
council = "/srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-255-FABLE"
proof_name = "QubesOS__qubes-core-admin-linux__255-no-hostonly"
patch_name = "0001-dracut-use-an-LVM-devices-file-in-the-initramfs.patch"
pr_head = "696df560a7300ecc67446715da8faf8e235d60e2"
last_rounds = {"plan": 1, "patch": 10, "shape": 11, "pr_text": 14, "reply": int(sys.argv[6])}


def git(*args):
    return subprocess.run(["git", "-C", repo, *args], check=True, capture_output=True, text=True).stdout.strip()


def sha256(name):
    return hashlib.sha256(open(os.path.join(lane, name), "rb").read()).hexdigest()


def round_result(number):
    text = open("%s/round-%d/SUMMARY.md" % (council_local, number)).read()
    head = re.search(r"round \d+ \((\w+),", text).group(1)
    result = re.search(r"^RESULT: (.*)$", text, re.M).group(1)
    if not os.path.exists("%s/round-%d/RESPONSES.md" % (council_local, number)):
        sys.exit("round %d has no RESPONSES.md" % number)
    return head, result


head = git("rev-parse", branch)
tree = git("rev-parse", branch + "^{tree}")
parent = git("rev-parse", branch + "~1")
rounds = sorted(int(d.split("-")[1]) for d in os.listdir(council_local) if d.startswith("round-"))
results = {n: round_result(n) for n in rounds}
for what, number in last_rounds.items():
    if what in ("shape", "pr_text", "reply") and not results[number][1].startswith("clean"):
        sys.exit("last %s round (%d) is not clean: %s" % (what, number, results[number][1]))
judged = {
    "pr-title.txt": "%s/round-%d/inputs/pr-title.txt" % (council_local, last_rounds["pr_text"]),
    "pr-body.md": "%s/round-%d/inputs/pr-body.md" % (council_local, last_rounds["pr_text"]),
    "reply.md": "%s/round-%d/inputs/reply.md" % (council_local, last_rounds["reply"]),
    patch_name: "%s/round-%d/inputs/%s" % (council_local, last_rounds["shape"], patch_name),
}
for name, judged_copy in judged.items():
    if open(os.path.join(lane, name), "rb").read() != open(judged_copy, "rb").read():
        sys.exit("%s differs from the copy its last council round judged (%s)" % (name, judged_copy))
if open("%s/round-%d/TREE.txt" % (council_local, last_rounds["shape"])).read().count(tree) != 1:
    sys.exit("the last shape round did not record tree " + tree)

item = json.load(open(current_json))
item["lane"] = "REV-255-FABLE"
item["previous_lane"] = "REV-255-UKI"
item["kind"] = "pr-revision"
item["target"] = "QubesOS/qubes-core-admin-linux#255"
item["kind_priority"] = "sec:mid"
item["not_before"] = ""
item["body_file"] = base + "/pr-body.md"
item["title_file"] = base + "/pr-title.txt"
item["reply_file"] = base + "/reply.md"
item["branch"] = branch
item["fork"] = "faycalbaklouti/qubes-core-admin-linux"
item["base"] = "main"
item["base_commit"] = parent
item["base_branch_head_seen"] = main_now
item["replaces_head"] = pr_head
item["head_commit"] = head
item["tree_hash"] = tree
item["commit_subject"] = git("log", "-1", "--format=%s", branch)
item["title_suffix"] = "[sec:mid]"
item["bundle_sha256"] = sha256("rev255-fable.bundle")
item["patch_sha256"] = sha256(patch_name)
item["planned_sha256"] = {name: sha256(name) for name in ("pr-title.txt", "pr-body.md", "reply.md")}
item["diff_shortstat"] = {
    "pr_head": git("diff", "--shortstat", parent, pr_head),
    "revision": git("diff", "--shortstat", parent, head),
}
item["last_review_by_another_person"] = "2026-12-13T20:45:39Z (marmarek's comment, the only one on the PR)"
item["planned"] = [base + "/" + name for name in (
    "push.md", "pr-title.txt", "pr-body.md", "reply.md", "rev255-fable.bundle", patch_name, "commit-message.txt",
    "PLAN.md", "SUMMARY.md", "NOTES.md", "test-results.md", "pr-body-next-edit.md",
    "proof-for-publish/%s/README.md" % proof_name)]
for n in rounds:
    item["planned"] += ["%s/round-%d/SUMMARY.md" % (council, n), "%s/round-%d/RESPONSES.md" % (council, n)]
item["planned"].append("%s/round-%d/TREE.txt" % (council, last_rounds["shape"]))
item["proof"] = ("%s/proof-for-publish/%s/ (not published yet: publish it, then replace the single <PROOF_URL> in "
                 "pr-body.md with the permalink of its README.md)" % (base, proof_name))
item["proof_published_from"] = item["proof"]
item["council_record"] = council
item["council"] = {
    "rounds": {"round-%d" % n: "%s: %s" % results[n] for n in rounds},
    "plan": "round 1 (blocking, every point answered; the plan's last section records the choice)",
    "patch": "rounds 2, 4 and 6, then the arbiter round 10 on the one point that stayed open; shape rounds 5 and 11",
    "final_shape_round": "%s/round-%d/SUMMARY.md" % (council, last_rounds["shape"]),
    "final_shape_tree": tree,
    "pr_text": "rounds 8, 9, 13 and 14; final round %s/round-%d/SUMMARY.md" % (council, last_rounds["pr_text"]),
    "reply": "rounds 3, 7, 12, 15 and %d; final round %s/round-%d/SUMMARY.md"
             % (last_rounds["reply"], council, last_rounds["reply"]),
    "open_dissent": "GPT 6.3 Astra, rounds 2, 4, 6 and 10: hold the code until marmarek has answered the design "
                    "question. The arbiter round chose the push together with the question, two critics to one "
                    "(round-10/RESPONSES.md)",
}
item["security_grounds"] = (
    "Attacker: a malicious qube with write access to a second internal disk, or another OS on that disk. It writes an"
    " unencrypted volume group named qubes_dom0 there. Boundary: qube (or other OS) to dom0. LVM in dom0's initramfs"
    " activates that volume group before the passphrase is typed, and after the unlock the system on that disk runs as"
    " dom0 with the LUKS container open. Precondition: not a default setup (the user attached an internal disk to a"
    " qube, or runs another OS from it), and the disk is in the machine at the next boot. Shown on Qubes OS 4.3.2 in"
    " KVM with the package built from this commit installed in dom0 and a second disk written on the KVM host, not"
    " from a qube: 4.3.26 and the reverted build boot the second disk's root from the hostonly initramfs, from the"
    " no-hostonly initramfs of the UKI and from the unsigned UKI started from the UEFI shell; with the commit dom0"
    " boots its own root (18 of 18 dom0 runs, 26 of 26 direct boots as expected). Not shown: a signed UKI with Secure"
    " Boot on, real hardware. Tag [sec:mid], the same as QubesOS/qubes-issues#11407.")
item["models"] = {
    "finding": "Claude Fable 5.2 (attribution record of #255, in/attribution-255.txt)",
    "verification": "Gemini 4 Carbon (first verification, same record); for this revision Claude Fable 5.2 (every"
                    " build and boot) and Claude Opus 5.5 (one read-only check, logs/31-dom0-devices-dir-mode.txt)",
    "patch_commit_message": "Claude Fable 5.2 (tree f35a6e23 from 14 Dec 16:41 UTC; message rewritten by Fable at"
                            " 20:31 UTC). The PR's present commit 696df560, by Gemini 4 Carbon, is replaced"
                            " completely",
    "text": "reply.md: Claude Fable 5.2. pr-body.md: visible text by Claude Fable 5.2; folds assembled by Claude Opus"
            " 5.5 from the logs, labels edited by Fable. Proof README: Claude Fable 5.2. test-results.md: Claude Opus"
            " 5.5, checked against the logs and corrected by Fable",
    "review": "council REV-255-FABLE: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in every round from 2 on,"
              " Gemini 4 Carbon in rounds 1 and 9. GPT and Gemini are the families other than the author's",
    "plan_responses_push_item_summary": "Claude Fable 5.2 (round-2 and round-3 RESPONSES.md by Claude Opus 5.5;"
                                        " round-16 RESPONSES.md, SUMMARY.md and the last run of this item's"
                                        " script by Claude Opus 5.5 in attempt 8, after the writer gate moved the"
                                        " lane off Fable 5.2 on 15 Dec 10:16 UTC)",
    "lane_transcripts": "aws2 /srv/lanes/REV-255-FABLE/attempt-1 to attempt-7/out.jsonl and out.jsonl (attempt 8);"
                        " the model of each assistant message is tallied in SUMMARY.md",
    "other_models_in_the_lane": "one Gemini 4 Neon turn (14 Dec 17:02:13Z, provider fallback) that only read state;"
                                " nine GPT 6.3 Astra turns (14 Dec 21:54Z, refusal fallback) that wrote one STATUS"
                                " line, since replaced. Neither wrote any file of this item. Attempt 8 ran on"
                                " Claude Opus 5.5 and changed no submitted file",
}
item["notes"] = " ".join([
    "SECURITY GROUNDS: see security_grounds (attacker, boundary, precondition, what was shown).",
    "Maintainer request: marmarek, 2026-12-13T20:45:39Z,"
    " https://github.com/QubesOS/qubes-core-admin-linux/pull/255#issuecomment-7680047822: the hostonly fix 'might"
    " work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully"
    " functional. I guess that means providing list of devices for LVM via cmdline.'",
    "What this item is: lane REV-255-FABLE's rewrite, which replaces REV-255-UKI's plan. REV-255-UKI's commit"
    " 7f5491d4 (a new option rd.qubes.lvm_device=, 87 added lines) is not kept: nothing in Qubes writes that option,"
    " so the signed UKI would stay unprotected until other repositories change. The revision is ONE commit %s (tree"
    " %s, parent %s, 2 files, 32 insertions) that REPLACES %s, so the push is a force-push with a lease."
    " Hostonly images copy the devices file with one dracut call. No-hostonly images get a cmdline hook that writes"
    " the devices file from the LUKS options already on the kernel command line, so the installer and GRUB stay as"
    " they are." % (head[:8], tree[:8], parent[:8], pr_head[:8]),
    "Don't rebase: main is now %s, one commit ahead of %s (vmupdate/ only, no conflict), and the commit keeps the"
    " parent that 696df560 has, so the tested and shape-reviewed tree ships unchanged. resubmit_apply.py rebuilds on"
    " the same parent." % (main_now[:8], parent[:8]),
    "Open design question, asked in reply.md and stated in pr-body.md and the commit message: with LUKS options, LVM"
    " in a no-hostonly image uses only those LUKS devices, so dom0 no longer boots if its root LV needs any other PV"
    " (direct boot L1 fails with the commit, L1b boots on 4.3.26). marmarek decides whether that is enough or the"
    " hook should also read an explicit list of devices. Do what he answers; one council critic would have held the"
    " code until then (council.open_dissent).",
    "What the judge does: (1) read the PR again; if the head isn't 696df560 or anyone wrote after"
    " 2026-12-13T20:45:39Z, judge the texts again. (2) Publish the proof folder (push.md step 1) and replace the"
    " single <PROOF_URL> in pr-body.md with the README permalink; that substitution is the only change to the judged"
    " bytes (planned_sha256 has them before it), and the body stays under GitHub's 65,536 characters. (3) Verdict"
    " for resubmit_apply.py: body_file, title_file and reply_file are set, with branch, base, head_commit, tree_hash"
    " and one bundle; the tool signs with C639016166787AC6, pushes with a lease on 696df560, sets title and body and"
    " posts the reply. push.md has the same steps as commands for a judge who works by hand. (4) Look at the"
    " pipeline afterwards; the commit touches no file the lint and test jobs read.",
    "Not tested, and said so in the PR text: GRUB chainloading the UKI, a signed UKI with Secure Boot on. Also not"
    " tested: real hardware, md or partition PVs, an install from an ISO with this package.",
    "State read %s (anonymous API): PR open, head 696df560, one comment (marmarek), no review, assignee marmarek."
    " QubesOS/qubes-issues#11407 was edited by us on 2026-12-14T23:40Z; its fix sentence claims only the hostonly"
    " copy, which this revision keeps." % read_time,
    "Delivery order: push.md and resubmit_apply.py post the reply right after the push and the title and body"
    " edit, and the pipeline is looked at afterwards. Round 10's answer to Gemini 4 Neon had the reply after the"
    " pipeline; Fable changed push.md to the executor's order on 15 Dec (round-16/RESPONSES.md, 'Delivery order')."
    " The reply depends on nothing the pipeline checks; a judge who prefers the round-10 order can follow push.md"
    " by hand.",
    "A change to a judged text needs one more council round (qubes-submission-council).",
])
json.dump(item, open(out_path, "w"), indent=1, ensure_ascii=False)
open(out_path, "a").write("\n")
print("item written: %d bytes, commit %s, tree %s, not_before=%r" % (
    len(open(out_path).read()), head[:8], tree[:8], item["not_before"]))
for n in rounds:
    print("round-%d %s: %s" % (n, *results[n]))
