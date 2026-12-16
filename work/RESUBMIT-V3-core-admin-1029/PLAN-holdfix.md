# Hold fixes for the two new-pr items (stubdom PR, vmm-xen PR)

Problem: the pre-judges held both PR bodies (QubesOS/qubes-vmm-xen-stubdom-linux and QubesOS/qubes-vmm-xen) because they were edited after their only cut-only prose round. The stubdom body also lost its boundary clause, quotes run 1's counts in the spoiler against run 2's in the lead and folds, and carries a VMMXEN_PR_URL placeholder nothing fills. The proof page's model line leaves out Claude Opus 5.5. The orchestrator settled the order (stubdom PR first, vmm-xen PR second with STUBDOM_PR_URL filled by links_step.py), the plan and patch council records, and the pause. Code and trees don't change.

## Options

1. Smallest text fix: change only what the holds name, then run one cut-only prose round per body on the final bytes.
   - Stubdom body: lead back to the council-cut wording "can bypass the user's choice of net qube by controlling only its own traffic" (round 1 had it); spoiler counts to run 2 (stock 21 in net-a; both changes 0 and 21); both VMMXEN_PR_URL places become a plain mention "the libxl change, a separate PR in QubesOS/qubes-vmm-xen" (GitHub adds the backlink when the vmm-xen PR links this one).
   - vmm-xen body: no change the holds ask for, apart from one number the round should see. The spoiler says "the stock packages again gave 21 in net-a", while the fold right below it and the run-2 table show 20 for that step (`hvm=20`, 21:13:23). Make it 20.
   - Both bodies: the disclosure sentence names Claude Opus 5.5 as a writer of the text (this session, Opus 5.5, makes these edits), and PROOF_URL goes back in place of the f8ed577 permalink, so the publisher republishes the corrected proof page and fills the new permalink.
   - Proof page: the "Models used" line names Claude Opus 5.5 for the lane's closing span (75 messages: queue placement and file-name checks) and for these text fixes. Facts and traces are unchanged.
2. Rewrite both bodies with prose_writer.py from FACTS.md and run a fresh round. Rejected: the holds name small defects, the bodies passed their reader rounds, and a rewrite would bring new wording for the judges to check again.
3. Leave the old permalink and fix the model line only on the tracker later. Rejected: the PR bodies would then link a page whose model list is wrong, which the judge already flagged.

## Pick

Option 1. Maintainers' preference: marmarek (status room, 15 Dec) wants concise what-and-why with testing in its own spoiler, which both bodies already follow; ben's "less PRs, but more quality" argues against churn in texts that already passed review. The stubdom lead's boundary clause is the security grounds the standing rule asks for in the first lines (user, 14 Dec, on QubesOS/qubes-issues#11412).

## Decision after plan round 1 (RESPONSES.md there)

- Stubdom lead: no counts; it says the reproducer showed the guest's packets still arriving in the old net qube. Counts only in the spoiler and folds (run 2: 21 and 0; 0 and 21).
- Stubdom dependency: "This also requires the libxl change in QubesOS/qubes-vmm-xen (a separate PR), which adds a stubdomain vif on each change of net qube. Without it the handler never runs after boot."
- vmm-xen: "and a second run of the stock packages gave 20 in net-a".
- Each body ships as its last prose round's cut text, byte for byte apart from the pipeline's placeholder fills (PROOF_URL by the publisher; STUBDOM_PR_URL in the vmm-xen body by links_step.py). A rejected cut means one more prose round on the resulting bytes, at most round 3; still blocking means hold.
- The item notes record each body's sha256 before any fill and name the allowed substitutions.

## After the text rounds

- Answer every cut and reader point in each round's RESPONSES.md.
- style-check --kind pr-body on both final bodies, --kind issue on the proof README.
- Items: stubdom without after or fill_links; vmm-xen with "after": ["RESUBMIT-V3-core-admin-1029-stubdom-pr"] and "fill_links": {"STUBDOM_PR_URL": "RESUBMIT-V3-core-admin-1029-stubdom-pr"}; both "proof" set to the proof-for-publish folder, "priority": "maintainer", models record with one key per step, the stale pause note removed.
