#!/usr/bin/python3
import hashlib
import json
import sys

R = "/srv/qubes-lab/runs/completion-20261212"
LANE = f"{R}/EXP-U50-01-FABLE"
PROOF = "QubesOS__qubes-issues__6768-prompt-under-qube-popup"
local_comment, last_round, council_models, result = sys.argv[1:5]

with open(local_comment, "rb") as f:
    sha = hashlib.sha256(f.read()).hexdigest()

item = {
    "id": "EXP-U50-01-FABLE",
    "lane": "EXP-U50-01-FABLE",
    "kind": "comment",
    "action": "Post ONE new comment on QubesOS/qubes-issues#6768. No new issue, no PR.",
    "target": "QubesOS/qubes-issues#6768",
    "target_ref": "https://github.com/QubesOS/qubes-issues/issues/6768",
    "planned": [f"{LANE}/texts/comment.md"],
    "planned_sha256": sha,
    "proof": "",
    "proof_published_from": f"{LANE}/proof-for-publish/{PROOF}/ (publish first; the comment links "
                            f"https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/{PROOF}/README.md; "
                            "replace TRACKER_SHA in texts/comment.md and in nothing else)",
    "proof_placeholders": [[f"{LANE}/texts/comment.md", "TRACKER_SHA"]],
    "not_before": "",
    "tag": "[sec:mid], internal only: a comment has no title. Finder EXP-U50 proposed [sec:low], both verifiers [sec:mid]; "
           "council rounds 4 and 5 kept [sec:mid].",
    "security_grounds": "Attacker: a compromised qube that can show windows (no window open beforehand, no root needed for the popup). "
                        "Boundary: the user's approval in the dom0 qrexec confirmation prompt for a call from that qube. "
                        "Precondition: an ask rule with default_target= for a call the qube can make, and an Enter at least 1 s after the "
                        "prompt took focus with nothing typed first; installs with sys-usb ship qubes.InputMouse * sys-usb dom0 ask "
                        "default_target=dom0 (logged from the policy files of both test systems), and sys-usb can make that call at any time. "
                        "Shown: stock R4.3 with Xfce, covered prompt approved by Enter in the trials of run 2 (and run 1 on bare metal); "
                        "KDE Plasma X11 10/10 when KWin focuses the prompt, 0/5 when it doesn't.",
    "snapshot": "Thread read 15 Dec: all 10 comments (11:50 UTC copy); issue record at about 22:35 UTC: open, not locked, 10 comments, "
                "updated_at 2026-02-06T14:04:35Z (ben-grande), labels C: gui-virtualization, ux, P: default, x11-specific. "
                "Re-read the live thread before posting; a maintainer's newer word wins.",
    "council": {
        "plan": f"{LANE}/PLAN.md (options G, P, C with trade-offs and the maintainers' preference with links; choice C)",
        "rounds": f"{R}/COUNCIL/EXP-U50-01-FABLE/round-1 .. {last_round}, each with SUMMARY.md; RESPONSES.md for rounds 3 and later "
                  "(rounds 1 and 2 produced no valid summary). Round 3: plan G by Claude Fable 5.2, blocking. Round 4: plan C, blocking 8, "
                  "answered in round-4/RESPONSES.md. Later rounds: see each SUMMARY.md.",
        "last_round": f"{R}/COUNCIL/EXP-U50-01-FABLE/{last_round}",
        "last_round_result": result,
        "critics": council_models,
        "last_round_artifact_sha256": {"comment.md": sha},
    },
    "writer": "Claude Opus 5.5 (anthropic/claude-opus-5-5) wrote comment.md, the proof README, PLAN.md (round 5) and the responses; "
              "the writer gate found no Fable model at 22:06:23Z (family.note).",
    "models_used": "See SUMMARY.md, Model record. The comment ends with the parenthesised disclosure.",
    "claims": "Every number in the comment is in the proof README and its files: run 2 table and per-trial lines (xfce/run-2), "
              "run 1 (xfce/run-1-bare-metal), KDE (kde/approvals-*.txt, kde/stacking-check.json, kde/focus-check-gtk-dialogs.json), "
              "the source permalinks (qubes-gui-daemon 4d8c2519, qubes-core-qrexec af105736, both upstream main on 15 Dec).",
    "supersedes": "none: no earlier EXP-U50, EXP-U65 or #6768 item exists in items, claimed, done, held or prejudge.",
    "notes": "Not a PR: G (qubes-gui-daemon restacking) is defeated by a qube with root that stalls its own qubes-guid (source read, "
             "not tested), and P (policy agent) adds X11 stacking code to the agent; #881 asks for a design question first. "
             "Don't mention our QubesOS/qubes-gui-daemon#193 or #201. No @ mention (ben's rule covers only new issues). "
             "Post nothing if the thread gained a maintainer answer that changes the question.",
}
json.dump(item, sys.stdout, indent=1)
print()
