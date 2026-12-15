Context for mail round 1 (EXP-U39-XEN-FABLE, 15 Dec 2026)

The artifact is one plain-text bug report for xen-devel, exactly as it goes out: a header block (From, To, Cc, Subject), a blank line, the body. The send tool takes the Subject and the body from the file, and the other headers from its options, which match the header block. The publisher replaces PROOF_URL with the permalink of the published proof folder README before sending. That folder holds the full logs, the reproducer sources and the lab scripts. It holds no diff.

Read before you answer:
- /srv/lanes/EXP-U39-XEN-FABLE/out/CLASSIFY.md and /srv/lanes/EXP-U39-XEN-FABLE/out/PLAN.md: the classification and the plan these reports follow (plan rounds 1 and 2 with their answers are in /srv/lanes/council/EXP-U39-XEN-FABLE-plan/).
- Evidence for every claim: this lane's run logs in /srv/lanes/EXP-U39-XEN-FABLE/work/lablogs/ (run08-*.log, run09-*.log, run02c-*.log; "shipped" is the shipped package, "fixall" the rebuild with the test changes, "reverted" the same rebuild without them, "shipped-stockdm2" the 02 re-run with stock stub domain images). EXP-U55-ver's two earlier runs of 08 and its 09 runs, including the negative control, are in /srv/lanes/EXP-U39-XEN-FABLE/work/u55v-proof/.
- Source: the xen.git checkout /srv/lanes/EXP-U39-XEN-FABLE/xen, at staging 217b999d4264.
- Xen's own rules: /srv/lanes/EXP-U39-XEN-FABLE/in/policy/AGENTS-sec5-3ddf525d3708.txt (sections 1 and 5) and https://handbook.xenproject.org/contribution/reporting-bugs.html ("Use [BUG] as the first word of your subject line"; include the package name and version, steps to reproduce and the relevant configuration).

Fixed by the account owner or the orchestrator, not by the author. Judge the text as the text that goes out under these decisions. Raise one of them again only if you see a change to the text that would resolve it:
1. Route: public mail to xen-devel, Cc security@xenproject.org and the get_maintainer.pl names. Our research is public from the start (the user's standing rule), and the orchestrator set this route on 15 Dec. The queue item tells the mail judge about the conflict with Xen's AGENTS.md rule 1, and about our other lane that sends to security@ alone.
2. No patch or diff anywhere (Stefano Stabellini, xen-devel msg01088, 15 Dec: patches need a real person's Signed-off-by; bug reports without a patch, ideally with a short description and a reproducer, are welcome).
3. Sender: the mail judge, an AI model. The user's rule is that all work stays AI-done and disclosed, and the project was told so in msg01030. The report states it in one sentence.
4. The last two lines: one "Models used: ..." line from the lane records, then "Written with AI assistance.". The model line is one physical line, as the disclosure rule requires. The style checker's S6 warning on it is expected. Its "review by" entry names the critics that returned a valid critique.

Mechanical state: style-check --kind mail --repo xen-project/xen gives 0 failures. The only warnings are S11 on verbatim Xen console lines in the 08 report, which can't be reworded, and S6 on the model line. Own lines are at most 72 columns, except the verbatim console lines and the model line.

Please judge the text against what Xen's maintainers and its security team want to receive: what it says first, whether every claim matches the logs, what is missing or superfluous, the reproducer, the question (02 and 09), and the subject and recipients.
