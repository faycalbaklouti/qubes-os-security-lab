#!/usr/bin/env python3
import hashlib
import json
import sys

LD = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ansible-collections"
LOCAL = "/srv/lanes/RESUBMIT-V3-ansible-collections"
COUNCIL = "/srv/qubes-lab/runs/completion-20261212/COUNCIL"


def sha(path):
    with open(path, "rb") as fh:
        return hashlib.sha256(fh.read()).hexdigest()


prose_critic, prose_round_note, text_extra = sys.argv[1], sys.argv[2], sys.argv[3]

item = {
    "id": "RESUBMIT-V3-ansible-collections-PR-5",
    "lane": "RESUBMIT-V3-ansible-collections",
    "kind": "pr-revision",
    "target": "QubesOS/qubes-ansible-collections#5",
    "branch": "fix/split-gpg-import-ask",
    "fork": "faycalbaklouti/qubes-ansible-collections",
    "base": "main",
    "base_commit": "71aa2456e23875fcb8353af684811cb7d800d214",
    "pr_head_seen": "9bd6c82d31e23dd2d8e04601aaca0b8489d70cc2",
    "replaces_head": "9bd6c82d31e23dd2d8e04601aaca0b8489d70cc2",
    "head_commit": "79c25d9e1f53704428e658499d5f85278e2fc46d",
    "tree_hash": "0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187",
    "fix_commit": "ef07f8a2f2c9998c508406d6493ebf02e4a13d82",
    "fix_commit_tree": "76ed08b2161208c6e0294978aa641dadf869e198",
    "commit_subjects": [
        "split_gpg: ask before a client imports keys into the vault",
        "split_gpg: test that the policy asks before key import",
    ],
    "planned": [
        f"{LD}/PR-5/qubes-ansible-collections-5.bundle",
        f"{LD}/PR-5/push.md",
        f"{LD}/PR-5/body.md",
    ],
    "body_file": f"{LD}/PR-5/body.md",
    "facts_file": f"{LD}/PR-5/FACTS.md",
    "title": "split_gpg: ask before a client imports keys into the vault [sec:low]",
    "title_suffix": "[sec:low]",
    "bundle_sha256": sha(f"{LOCAL}/PR-5/qubes-ansible-collections-5.bundle"),
    "body_sha256": sha(f"{LOCAL}/PR-5/body.md"),
    "diff_shortstat": {
        "pr_head": "2 files changed, 8 insertions(+), 1 deletion(-)",
        "revision": "2 files changed, 8 insertions(+), 1 deletion(-)",
    },
    "council_record": [
        f"{COUNCIL}/RESUBMIT-V3-ansible-collections-PR-5",
        f"{COUNCIL}/RESUBMIT-V3-ansible-collections-PR-5-body",
    ],
    "proof": f"{LD}/proof-for-publish/QubesOS__qubes-ansible-collections__5-rev",
    "proof_live_runs": "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/README.md",
    "models": {
        "finding": "Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (lane EXP-U45, transcript aws2 /srv/lanes/EXP-U45/out.jsonl: 116, 53 and 54 assistant messages without errors). RESUBMIT-ATTRIB/attribution.json was generated on 14 Dec, before this PR existed, and has no entry for it.",
        "verification": "Claude Opus 5.5 confirmed the finding and its kind in lane EXP-U45-ver (aws2 /srv/lanes/EXP-U45-ver/out.jsonl and attempt-1 to attempt-7: 127 Claude Opus 5.5 messages without errors); its Claude Fable 5.2 and GPT 6.3 Astra turns ended in errors or refusals and reached no verdict (that lane's SUMMARY.md). The live runs of 15 Dec on Qubes OS 4.3.2 (stock, patched with cancel and accept, normal use, reverted, no rule, CI check, lint, screenshots): Claude Opus 5.5 in lane EXP-U45-02-FABLE, per that lane's transcript-based record (its transcripts were on lanes4 and can't be read). The per-commit checks of 16 Dec (lint, install comparison, dom0 policy check): Claude Opus 5.5 in this lane.",
        "code": "Claude Opus 5.5 in this lane (aws2 /srv/lanes/RESUBMIT-V3-ansible-collections/out.jsonl, session 01a27ced; route anthropic, then from about 04:05Z ai-gateway-anthropic, same model): the template line, the test task and both commit messages, written on 16 Dec with its own edits from main. The same lines were first written by lane EXP-U45-02-FABLE (Claude Fable 5.1 first commit, Claude Opus 5.5 revision, per that lane's record; lanes4, no readable transcript); that commit is replaced.",
        "review": [
            "Earlier code and text, lane EXP-U45-02-FABLE council (15 Dec): rounds 1-2 GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; round 3 shape GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (ship); rounds 4-7 prose GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon",
            "Earlier text, lane EXP-U45-02-FABLE-A2 council (15 Dec): rounds 1-4 GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon",
            "Judge before the first post (15 Dec): Claude Opus 5.5 (ai-gateway-anthropic), verdicts/EXP-U45-02-FABLE-A2.json",
            "This lane, COUNCIL/RESUBMIT-V3-ansible-collections-PR-5: GPT 6.3 Astra for round 1 (plan, 3 blocking points, answered), round 2 (patch, clean) and round 3 (shape, ship, tree 0713fb8d); two earlier round-3 attempts produced no critique (round-3-incomplete-1)",
            f"This lane, COUNCIL/RESUBMIT-V3-ansible-collections-PR-5-body: {prose_critic} ({prose_round_note})",
        ],
        "text": f"PR body: Claude Opus 5.5 through prose_writer.py in a clean context (MODEL.txt claude-opus-5-5; second run, after the fact sheet named the required items), cut-only round by {prose_critic}; {text_extra}. Proof page of the revision (QubesOS__qubes-ansible-collections__5-rev/README.md): Claude Opus 5.5 in this lane. Proof page of the 15 Dec runs: Claude Opus 5.5 in lane EXP-U45-02-FABLE-A2.",
        "kind judgement": "sec:low: proposed by Claude Opus 5.5 in lane EXP-U45-ver; agreed by the judge, Claude Opus 5.5 (ai-gateway-anthropic), in verdicts/EXP-U45-02-FABLE-A2.json (\"sec:low, agrees\"); kept by Claude Opus 5.5 in this lane, since the shown effect and its precondition didn't change",
    },
    "records": [
        f"{LD}/NOTES.md",
        f"{LD}/SUMMARY.md",
        f"{LD}/PR-5/DECISION.md",
        f"{LD}/PR-5/PLAN.md",
        f"{LD}/PR-5/FACTS.md",
        f"{LD}/PR-5/commit-msg-1.txt",
        f"{LD}/PR-5/commit-msg-2.txt",
        f"{LD}/PR-5/final.diff",
        f"{LD}/PR-5/shape-check.txt",
        f"{LD}/PR-5/style-commit-msg-1.txt",
        f"{LD}/PR-5/style-commit-msg-2.txt",
        f"{LD}/PR-5/style-pr-body.txt",
        f"{LD}/PR-5/checks/out/lint-summary.txt",
        f"{LD}/PR-5/checks/out/install-compare.txt",
        f"{LD}/PR-5/checks/out/policy-summary.txt",
        f"{LD}/PR-5/examples/SOURCES.md",
        f"{COUNCIL}/RESUBMIT-V3-ansible-collections-PR-5/round-3/TREE.txt",
    ],
    "not_before": "",
    "notes": (
        "Security grounds: the attacker controls one client qube that the qubesos.setup split_gpg playbook configured. "
        "The rule 'qubes.GpgImportKey * <client> @default allow target=<vault>' lets that qube add its own key to the "
        "keyring of the vault, a separate qube, with no dom0 prompt (the vault side imports without asking; Qubes OS 4.2+ "
        "ships no rule for the call, so it is denied by default). Other clients of that vault check signatures against "
        "that keyring: on Qubes OS 4.3.2, git verify-commit in another client went from exit code 1 to 0 for a commit "
        "signed with that key, while gpg warned that no trusted signature certified the key. Precondition: the optional "
        "playbook, and a vault shared by two or more clients for the effect on another client. "
        "What the judge must know: the revision splits the posted commit into the fix and the test; the final tree "
        "equals the posted head's tree 0713fb8d (the tree of the 15 Dec live runs), so the GitHub diff doesn't change "
        "and no new live run was needed; every changed line was written again in this lane because the posted code's "
        "lane ran on lanes4 (no readable transcript). Publish proof-for-publish/QubesOS__qubes-ansible-collections__5-rev "
        "and put its README permalink where body.md says PROOF_URL; leave proofs/QubesOS__qubes-ansible-collections__"
        "split-gpg-import-prompt as it is (linked at 85ba428b). Title unchanged, no title file. Nobody reviewed or "
        "commented, so no reply. style-check WARNs: commit-msg prefix 'split_gpg:' (the checker's data is incomplete: "
        "main has three split_gpg: subjects and the guide lists it). Sign with C639016166787AC6 as push.md says."
    ),
}
json.dump(item, sys.stdout, indent=1, ensure_ascii=False)
sys.stdout.write("\n")
