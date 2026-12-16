#!/usr/bin/env python3
import hashlib, json, os, sys

Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items"
L = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029"
C = "/srv/qubes-lab/runs/completion-20261212/COUNCIL"
PROOF = L + "/proof-for-publish/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug"
STUB, XEN = "RESUBMIT-V3-core-admin-1029-stubdom-pr", "RESUBMIT-V3-core-admin-1029-vmm-xen-pr"
DECISION = "ORCHESTRATOR-DECISIONS.md 2026-12-16 21:45Z"


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def models(text_round):
    return {
        "finding": "users (QubesOS/qubes-issues#6829)",
        "design": "Claude Fable 5.1 (anthropic/claude-fable-5-1)",
        "patch": "Claude Fable 5.1 (anthropic/claude-fable-5-1)",
        "tests": "Claude Fable 5.1 wrote the test scripts; the scripts ran on the bare-metal host and Claude Fable 5.1 read the runs",
        "review": "GPT 6.3 Astra (openai/gpt-6.3-astra): plan, patch and shape rounds",
        "text": "Claude Fable 5.1 via prose_writer.py; hold fixes by Claude Opus 5.5 (anthropic/claude-opus-5-5, this hold-fix session)",
        "text_review": f"GPT 6.3 Astra (openai/gpt-6.3-astra): cut-only prose rounds 1 and 2 ({text_round})",
        "holdfix_plan_review": "GPT 6.3 Astra (openai/gpt-6.3-astra): " + C + "/RESUBMIT-V3-core-admin-1029-holdfix-plan/round-1 and round-2",
        "proof_page": "Claude Fable 5.1; the model line fixed by Claude Opus 5.5",
        "queueing": "Claude Opus 5.5 (anthropic/claude-opus-5-5): the closing span of the first session from 21:27 UTC, after both Fable 5.1 routes returned 404 (availability fallback, not a refusal), and this hold-fix session",
        "refusal_fallback": "none answered any step",
    }


OPEN_POINTS = (
    "Plan council for the hold fixes ended blocking at round 2 on two points only the orchestrator can settle "
    "(RESPONSES.md in " + C + "/RESUBMIT-V3-core-admin-1029-holdfix-plan/round-2): (1) the critic wants the stubdom body to link "
    "the vmm-xen PR directly through a later in-place edit, which the orchestrator's decision (a) rules out; (2) it wants the "
    "resolved bodies reviewed, which the lane can't produce before the PRs and the republished proof exist, so the allowed "
    "substitutions are listed here for the judge.")


def update(item_id, body, cut_round, style, extra, notes):
    p = f"{Q}/{item_id}.json"
    d = json.load(open(p))
    d["priority"] = "maintainer"
    d["lane"] = "RESUBMIT-V3-core-admin-1029"
    d["proof"] = PROOF
    for k in ("proof_published_from", "proof_placeholders_replaced"):
        d.pop(k, None)
    d["pr_body_sha256_before_placeholders"] = sha(body)
    d["reviewed_body_sha256"] = sha(cut_round + "/cut-body.md")
    assert d["reviewed_body_sha256"] == d["pr_body_sha256_before_placeholders"], item_id
    d["council"]["prose"] = [d["council"]["prose"] if isinstance(d["council"]["prose"], str) else d["council"]["prose"][0],
                             cut_round + " (clean, cut-only, on these bytes; RESPONSES.md answers every point)"]
    d["council"]["plan_holdfix"] = [C + "/RESUBMIT-V3-core-admin-1029-holdfix-plan/round-1 (blocking, answered)",
                                    C + "/RESUBMIT-V3-core-admin-1029-holdfix-plan/round-2 (blocking, 2 points for the orchestrator, answered)"]
    d["council"]["orchestrator"] = DECISION + " (e) settles plan round 1, (f) the patch council past round 3"
    d["models"] = models(cut_round)
    d["style_check"] = L + "/checks/" + style + " (0 failures, 2 warnings: a possessive the cut round introduced, and the disclosure sentence, long in its fixed form)"
    d.update(extra)
    d["notes"] = notes
    json.dump(d, open(p + ".tmp", "w"), indent=1)
    os.replace(p + ".tmp", p)
    print(item_id, d["pr_body_sha256_before_placeholders"], {k: d.get(k) for k in ("after", "fill_links", "placeholders")})


common = ("Maintainer-requested: marmarek on QubesOS/qubes-core-admin#1029 "
          "(https://github.com/QubesOS/qubes-core-admin/pull/1029#issuecomment-7776100555): \"I would insist on a proper fix here. "
          "Preferably also sent upstream (but parallel PR to our repo is okay too).\" SECURITY ITEM, no pacing. The pause on new "
          "submissions ended at 18:55 UTC (" + DECISION + " (g)). Hold fixes of 16 Dec 22:xx UTC by Claude Opus 5.5: see "
          + L + "/SUMMARY.md, section 'Hold fixes'. ")

update(STUB, L + "/PR-stubdom/body.md", C + "/RESUBMIT-V3-core-admin-1029-stubdom-body/round-2", "style-holdfix-stubdom.txt",
       {"placeholders": {"PROOF_URL": "the republished proof README permalink (shared with the vmm-xen PR)"},
        "companion": XEN},
       common + "Order (" + DECISION + " (a)): this PR goes first; the body names the libxl change as a separate PR in "
       "QubesOS/qubes-vmm-xen, no link; no after or fill_links. Allowed changes to the body after its last prose round: "
       "PROOF_URL (once, by proof_step.py) and nothing else; a judge diffs the resolved body against reviewed_body_sha256's "
       "bytes and holds on any other difference. " + OPEN_POINTS)

update(XEN, L + "/PR-vmm-xen/body.md", C + "/RESUBMIT-V3-core-admin-1029-vmm-xen-body/round-2", "style-holdfix-vmm.txt",
       {"after": [STUB], "fill_links": {"STUBDOM_PR_URL": STUB},
        "placeholders": {"PROOF_URL": "the republished proof README permalink (shared with the stubdom PR)",
                         "STUBDOM_PR_URL": "filled by links_step.py from " + STUB + " (twice)"},
        "companion": STUB},
       common + "The user told marmarek on #1029 (comment 7779872980) that upstream needs a DCO sign-off we cannot give: the "
       "libxl patch is carried here without a Signed-off-by, with a note below --- in the patch file; nothing goes to xen-devel. "
       "Order (" + DECISION + " (a)): after the stubdom PR; links_step.py fills STUBDOM_PR_URL. Allowed changes to the body after "
       "its last prose round: PROOF_URL (once, by proof_step.py) and STUBDOM_PR_URL (twice, by links_step.py), nothing else; a "
       "judge diffs the resolved body against reviewed_body_sha256's bytes and holds on any other difference. "
       "Our other open PRs on qubes-vmm-xen: #224 and #226. " + OPEN_POINTS)
