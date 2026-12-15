#!/usr/bin/env python3
"""EXP-U27-ver: write the judge-queue manifests for EXP-U27's two findings after verification.
usage: mk-manifests.py PROOF_URL_F1 PROOF_URL_F2 OUTDIR   (OUTDIR gets the three files; copy them into JUDGE-QUEUE)"""
import json
import os
import sys

p1, p2, out = sys.argv[1:4]
V = "/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver"

f1 = {
    "id": "EXP-U27-expire-after-suspend-pr",
    "lane": "EXP-U27",
    "kind": "new-pr",
    "target": "QubesOS/qubes-core-admin (new PR against main e4f81ba169bc5cd467c26ab9cf7f2970497a07af; finding EXP-U27-01; "
              "commit d66a54e6d4635a99bb9c6569f887b6e09ff10a4b by the verification lane EXP-U27-ver, which replaces EXP-U27's eda02065)",
    "planned": [
        V + "/finding-01/planned/pr-title.txt",
        V + "/finding-01/planned/pr-body.md",
        V + "/finding-01/planned/tested-paragraph.md",
        V + "/finding-01/patch/0001-api-internal-drop-expired-firewall-rules-on-resume.patch",
        V + "/finding-01/patch/qubes-core-admin-expire-on-resume.bundle",
        V + "/review-f1.md",
        V + "/judgement.md",
    ],
    "proof": p1,
    "not_before": "",
    "notes": (
        "Verified by lane EXP-U27-ver (14 Dec, a different agent on anthropic/claude-fable-5-2, fresh nested labs): the stock leak "
        "reproduced, three arms shown (stock 4.3.53-1, patched RPM 4.3.53-3.u27v, stock again), must-keep-working list checked, proof "
        "published. Verdict: confirmed, [sec:low]; grounds are in the first lines of pr-body.md and in judgement.md. As a verified "
        "security fix it does not wait for the pacing rule, so not_before is empty. "
        "The patch changed: EXP-U27's eda02065 called the private Firewall._expire_rules(), which PR #999 (ours, open, changes "
        "requested by marmarek and answered) turns into a helper that no longer saves; after both merged the hook would have done "
        "nothing while its mocked test stayed green. Commit d66a54e6 calls the public Firewall.save() instead, passes its unit test on "
        "main, on v4.3.53 and on #999's head, and needs no variant for #999. Do not use the files under EXP-U27/finding-01/. "
        "The final form d66a54e6 selects the qubes with the two isinstance lines the neighbouring loops use and gives the test "
        "helper's mock qube a firewall; a first form (0160c2c9, package 4.3.53-2.u27v) used a getattr test instead, and three of "
        "the live runs and two must-keep-working checks were made with it (the proof README says which). "
        "Still owed before posting, because this lane wrote the revised commit and the PR text: a line-by-line review of the commit "
        "by a reviewer who did not write it, the prose pass by the Opus writer and the clarity judgement of pr-body.md, a "
        "second-family (Gemini) review of kind and priority (not done; only the Fable-family verifier has judged it), and a signed commit (the bundle's commit is unsigned, author faycalbaklouti noreply; branch name in the bundle: "
        "f1-main). Re-read #999 first: if it has merged, rebase (the hunk applies cleanly on its head cbb0d313). "
        "Say plainly in any reply: with the fix, forbidden packets still passed until the just-resumed firewall qube applied the "
        "update (tens of seconds in a nested lab whose qubes come back from suspend slowly; EXP-U27 measured 2.4 s in its lab); "
        "real hardware was not tested. No embargo applies to either item."
    ),
}

f2 = {
    "id": "EXP-U27-ver-forwarding-waits-for-firewall-pr",
    "lane": "EXP-U27-ver",
    "kind": "new-pr",
    "target": "QubesOS/qubes-core-agent-linux (new PR against main 573c5c057134b6966c2d507e671d7f55dfbd5e1b; finding EXP-U27-02; "
              "commit ad4c56c43ed4db734d789750bda6d5b937aa40ec; related open user request QubesOS/qubes-issues#2248)",
    "planned": [
        V + "/finding-02/planned/pr-title.txt",
        V + "/finding-02/planned/pr-body.md",
        V + "/finding-02/planned/tested-paragraph.md",
        V + "/finding-02/patch/0001-network-keep-forwarding-off-when-qubes-firewall-fail.patch",
        V + "/finding-02/patch/qubes-core-agent-linux-forwarding-waits-for-firewall.bundle",
        V + "/review-f2.md",
        V + "/judgement.md",
    ],
    "proof": p2,
    "not_before": "2026-12-15T20:00:00Z",
    "notes": (
        "Replaces EXP-U27-network-requires-firewall-pr (withdrawn, see held/). Verified by lane EXP-U27-ver (14 Dec, fresh nested "
        "labs): confirmed as a bug, not as a security fix: no qube behind the net qube can cause the failed start. Kind and priority "
        "[bug:low], the same as EXP-U27 proposed. It is not a new finding: it is one case of the open QubesOS/qubes-issues#2248 "
        "('firewall on-failure lockdown mode', help wanted, security label by ben-grande), which EXP-U27's duplicate check missed; "
        "the PR text says 'Related to' and must not say 'Fixes'. It does not answer #11352 (stop and restart), although "
        "ISSUE-FIX-CLAIMS.txt still claims #11352 for it. "
        "The patch changed: Requires=qubes-firewall.service also turned forwarding off on an intentional 'systemctl stop "
        "qubes-firewall' and did not bring it back on start, against the maintainers' decision in #3269 and against what the "
        "reporter of #11352 argued; after a one-off start failure it left forwarding off until qubes-network was started by hand "
        "(both shown live in the proof). Commit ad4c56c4 refuses forwarding in network-proxy-setup.sh only while qubes-firewall is "
        "failed or waiting for its automatic restart, and adds Restart=on-failure, so forwarding comes up by itself; a service "
        "that is turned off, never started or stopped by hand behaves as before (a first, stricter variant, 13d6ecd4, was dropped "
        "after its live run showed a side effect on a manual stop; see review-f2.md). pr-body.md offers Requires= as the alternative and "
        "leaves the choice to the maintainer. "
        "Pacing: not a security fix, so the hold stays (not_before kept from EXP-U27's manifest). QubesOS/qubes-core-agent-linux has "
        "seven of our PRs open without maintainer activity (#703, #704, #705, #709, #710, #711, #714); under the pacing rule a "
        "[bug:low] PR waits there. It may go out later because it answers an existing open user request (#2248) rather than a bug "
        "found only by code analysis. The judge decides; if it stays held, the proof is public in the tracker. "
        "Still owed before posting: a line-by-line review of the commit by a reviewer who did not write it, the prose pass by the "
        "Opus writer and the clarity judgement of pr-body.md, the priority judge's confirmation of the suffix, and a signed commit (unsigned here, author faycalbaklouti "
        "noreply; branch in the bundle: u27v-f2-final). Tested as: the two changed files installed over the packaged "
        "ones in a clone of the Fedora 44 template (hashes and rpm -V in every fw-state file); the RPM was not rebuilt and Debian "
        "was not tested. Not affected: sys-whonix (own network unit and script)."
    ),
}

held = """# EXP-U27-network-requires-firewall-pr: withdrawn by the verification lane

Lane EXP-U27-ver, 14 Dec 2026. I did not write the original patch or text.

Why: the planned patch (`Requires=qubes-firewall.service` in `qubes-network.service`) is not sent. Live runs show
that it also turns forwarding off when `qubes-firewall` is stopped by hand and does not bring it back when the
service is started again, and that after a one-off start failure forwarding stays off until `qubes-network` is
started by hand. The first effect goes against the maintainers' decision in QubesOS/qubes-issues#3269. Proof:
%s

What replaces it: `items/EXP-U27-ver-forwarding-waits-for-firewall-pr.json` (same finding, reworked patch, kind and
priority `[bug:low]`, related to the open QubesOS/qubes-issues#2248).

Nothing was posted for this item.
""" % p2

os.makedirs(out, exist_ok=True)
for name, obj in (("EXP-U27-expire-after-suspend-pr.json", f1), ("EXP-U27-ver-forwarding-waits-for-firewall-pr.json", f2)):
    with open(os.path.join(out, name), "w") as f:
        json.dump(obj, f, indent=2)
        f.write("\n")
with open(os.path.join(out, "EXP-U27-network-requires-firewall-pr.held.md"), "w") as f:
    f.write(held)
print("written:", ", ".join(sorted(os.listdir(out))))
