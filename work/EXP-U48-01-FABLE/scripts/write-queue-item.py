#!/usr/bin/python3
"""Write JUDGE-QUEUE/items/EXP-U48-01-FABLE.json on the lab host, with hashes of the files the judge reads."""
import datetime
import hashlib
import json
import os

R = "/srv/qubes-lab/runs/completion-20261212"
D = f"{R}/EXP-U48-01-FABLE"
PROOF = f"{D}/proof-for-publish/fwupd__fwupd__qubes-metadata-pkcs7"
ITEM = f"{R}/JUDGE-QUEUE/items/EXP-U48-01-FABLE.json"


def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


for name in ("held", "done", "claimed"):
    assert not os.path.exists(f"{R}/JUDGE-QUEUE/{name}/EXP-U48-01-FABLE.md"), name
    assert not os.path.exists(f"{R}/JUDGE-QUEUE/{name}/EXP-U48-01-FABLE"), name
title = open(f"{D}/PR/title.txt").read().strip()
body = open(f"{D}/PR/body.md").read()
assert body.count("PROOF_URL") == 1 and body.rstrip().splitlines()[-1].startswith("Written with AI assistance: ")
bundle = f"{D}/PR/fwupd-qubes-metadata-signature.bundle"
now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
item = {
    "id": "EXP-U48-01-FABLE",
    "lane": "EXP-U48-01-FABLE",
    "kind": "new-pr",
    "target": "fwupd/fwupd",
    "repo": "fwupd/fwupd",
    "title": title,
    "title_file": f"{D}/PR/title.txt",
    "body_file": f"{D}/PR/body.md",
    "planned": [f"{D}/PR/title.txt", f"{D}/PR/body.md", bundle],
    "base": "main",
    "base_commit": "c1774c693ec1ff5ca93d89ff5be8f4a6524ce8c6",
    "branch": "qubes-metadata-signature",
    "fork": "faycalbaklouti/fwupd",
    "draft": False,
    "head_commit": "b28e27ba279d27a671d7a482e11c5fde37c5c8ba",
    "tree_hash": "86a283b09908f7bc378507ed5e8f15f6cacb5c84",
    "commits": [
        "5dcb49da0fa460e99b6d562a2520d37fc1865521 qubes: Require a PKCS#7 signature on downloaded metadata",
        "b28e27ba279d27a671d7a482e11c5fde37c5c8ba qubes: Test that unsigned metadata is refused",
    ],
    "commit_msg_files": [f"{D}/PR/commit-msg-fix.txt", f"{D}/PR/commit-msg-tests.txt"],
    "bundle": bundle,
    "bundle_sha256": sha(bundle),
    "bundle_check": "verified 17 Dec against a fresh clone of https://github.com/fwupd/fwupd: prerequisite c1774c693 "
    "(still upstream main), head b28e27ba2, tree 86a283b09908f7bc378507ed5e8f15f6cacb5c84, two unsigned commits by "
    "faycalbaklouti, 3 files changed, 181 insertions(+), 1 deletion(-)",
    "diff_shortstat": "3 files changed, 181 insertions(+), 1 deletion(-)",
    "title_suffix": "[sec:low]",
    "kind_priority": "sec:low",
    "security_grounds": (
        "Security grounds: a compromised UpdateVM, which Qubes OS treats as untrusted, controls the firmware "
        "metadata, its jcat file and the archive the metadata names. dom0 takes such metadata as verified when the "
        "jcat file lists only a matching checksum, and qubes-fwupdmgr update-heads uses it to stage the firmware "
        "image from that archive in /boot/updates/<version>/ and ask for a reboot; nothing is flashed. "
        "Preconditions: upstream fwupd 2.1.x or main in dom0 (the Qubes OS R4.3 package carries its own check, "
        "patch 0011) and the experimental update-heads command. Shown on a bare-metal Qubes OS 4.3.2 dom0: forged "
        "metadata reached dom0's trusted metadata directory with unmodified 2.1.10 and with main, the patched code "
        "refused it, and a harness showed the forged image staged."
    ),
    "proof": PROOF,
    "proof_readme_sha256": sha(f"{PROOF}/README.md"),
    "plan": f"{D}/PLAN.md",
    "summary": f"{D}/SUMMARY.md",
    "council": {
        "code": f"{R}/COUNCIL/EXP-U48-01-FABLE (round 1 plan, round 2 patch, round 3 shape: RESULT clean, "
        "verdict ship, tree 86a283b09908f7bc378507ed5e8f15f6cacb5c84; RESPONSES.md in every round)",
        "text": f"{R}/COUNCIL/EXP-U48-01-FABLE-PR (rounds 1-2 prose, cut-only with a reader test, both RESULT "
        "clean; PR/title.txt and PR/body.md are round 2's cut files byte for byte)",
    },
    "models": {
        "finding": "Claude Opus 5.5 (lane EXP-U48, per the verifier's attribution)",
        "verification": "Gemini 4 Neon (lane EXP-U48-ver)",
        "plan_patch_tests_lab_runs": "Claude Opus 5.5 (this lane; every assistant turn in its transcripts)",
        "text": "Claude Opus 5.5 (PR title and body, commit messages, proof README)",
        "patch_review": "GPT 6.3 Astra (council rounds 1-3, actual model recorded)",
        "text_review": "GPT 6.3 Astra (council EXP-U48-01-FABLE-PR rounds 1-2, actual model recorded)",
        "refusal_fallback": "none in this run; the earlier attempt's Claude Fable 5.1 retries all errored and left "
        "nothing in the deliverable; no Gemini or GPT model wrote code or text",
    },
    "models_line": "on the proof page (README.md, the Models used line before the disclosure)",
    "duplicate_search": f"{D}/SUMMARY.md (section Route and rules): fwupd/fwupd and QubesOS/qubes-fwupd issues and "
    "PRs, tracker docs/submissions.md and the JUDGE-QUEUE, 17 Dec: not a duplicate",
    "supersedes": f"{R}/JUDGE-QUEUE/items/EXP-U3-ver-fwupd-jcat-issue.json (held: fwupd's issue form needs a human "
    "checkbox; it stays held for good, this PR carries the explanation)",
    "writer_lane": "EXP-U48-01-FABLE",
    "author_model": "anthropic/claude-opus-5-5",
    "signing": "fwupd requires neither signed commits nor Signed-off-by (our merged fwupd#11575 had neither); push "
    "the two commits as they are, and push only tree 86a283b09908f7bc378507ed5e8f15f6cacb5c84",
    "placeholders": {"PROOF_URL": "permalink of the published proof README (once, in the Testing and verification fold)"},
    "not_before": "",
    "notes": (
        "Security fix, public PR route: fwupd's SECURITY.md treats low-severity security bugs as normal public "
        "issues and asks AI-found ones to come with a PR and unit tests. Body layout: the security grounds come in "
        "the first two paragraphs and fwupd's PR template checklist (Code fix ticked) sits right above the "
        "disclosure line, because style-check reads the first two paragraphs for the grounds. Lab substitutions are "
        "stated in the testing fold and on the proof page: the main-based runs add the missing wait in "
        "_check_updatevm() (separate bug EXP-U48-02), and the harness adds --filter-escape-chars to the archive "
        "download (separate bug EXP-U48-03); both stay tracker-only. style-check: pr-body 0 FAIL with 1 WARN (the "
        "one-sentence disclosure), commit-msg 0/0 on both commits, shape 0 FAIL with 1 WARN (size, reason in "
        "NOTES.md), proof README 0 FAIL with 2 WARN (the per-step model line on the proof page)."
    ),
    "updated_by": f"EXP-U48-01-FABLE {now}",
}
tmp = ITEM + ".tmp"
with open(tmp, "w") as f:
    json.dump(item, f, indent=2)
    f.write("\n")
os.rename(tmp, ITEM)
json.load(open(ITEM))
for p in item["planned"] + [item["proof"] + "/README.md", item["plan"], item["summary"]]:
    assert os.path.exists(p), p
print("queued", ITEM, "bundle", item["bundle_sha256"][:16], "readme", item["proof_readme_sha256"][:16])
