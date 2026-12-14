TASK: Rewrite eleven of our recent comments and review texts to the rules adopted on 14 Dec 2026, as their author, for a judge to apply in place. Since 14 Dec user-facing prose is written by Claude Fable 5.2, which is you. The user asked for our recent posts to be tightened, for "all existing submissions" to follow the new rules, and to "always disclose fully which models used for all steps in all issue/PRs". This is executable work, not a context handoff.

THE ELEVEN (an earlier lane, TIGHTEN-POSTS-20261214, drafted shorter versions under an older length rule; use its drafts in R/JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-r<NN>-*.json and its lane dir only as a list of what was too long, not as wording):
r01 https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383
r02 https://github.com/mirage/qubes-mirage-firewall/pull/244#issuecomment-7676366459
r10 https://github.com/mirage/qubes-mirage-firewall/pull/243#issuecomment-7676363623
r14 https://github.com/palainp/qubes-mirage-dnshole/pull/14#issuecomment-7676368626
r19 https://github.com/QubesOS/qubes-issues/issues/8867#issuecomment-7688858107
r20 https://github.com/QubesOS/qubes-issues/issues/10754#issuecomment-7690929767
r22 https://github.com/reynir/qubes-mirage-ssh-agent/issues/19#issuecomment-7695928876
r23 https://github.com/QubesOS/qubes-core-admin-linux/pull/254#issuecomment-7690041101
r25 https://github.com/QubesOS/qubes-core-admin-linux/pull/246#pullrequestreview-6324499544
r26 https://github.com/mirage/mirage-qubes/pull/84#issuecomment-7674964247
r27 https://github.com/QubesOS/qubes-core-admin-linux/pull/246#discussion_r4908161024
(R = /srv/qubes-lab/runs/completion-20261212 on the lab host, `ssh aws`.) Our comment on qubes-issues#11352 is handled by another lane; leave it alone.

RULES
- Read each thread as it is now. If a person has quoted a sentence of the comment, or answered a specific point in it, keep that sentence or point word for word; change only what no reply depends on. If the thread has moved on so that an edit would confuse readers, change nothing except the closing line, and say why.
- Keep every fact, number and link that readers may rely on, and check each one against the page it links (description skill D6 row 9a). Remove what repeats the linked page or the PR.
- Skills: qubes-description-quality (D0 word, sentence and text checks; D5 replies), clear-human-communication; run the style checker that ships with the skills.
- End each with `Written with AI assistance (<steps and models>).`, the steps and models taken from the lane records behind the comment (R/RESUBMIT-ATTRIB/attribution.json covers the items, and the lanes' SUMMARY.md and aws2 transcripts the comments), including yourself as the writer of the new text.

WORK: for each, r<NN>/comment.md, the style checker's output, and council rounds until clean (`ssh -n -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws2 python3 /srv/lanes/council.py --item TIGHTEN-COMMENTS-r<NN> --round <n> --kind reply --repo <owner/repo> --author anthropic/claude-fable-5-2 r<NN>/comment.md` with the thread saved as --context); then update the matching TIGHTEN-POSTS-20261214-r<NN>-*.json queue item in place to point at your text, with the council record path.

DELIVERABLE: lane dir R/TIGHTEN-COMMENTS/ with r<NN>/ folders, SUMMARY.md (table: comment | rewritten, closing line only, or unchanged and why | council result) and a one-line STATUS written last.
CONSTRAINTS: no credentials: never post or edit; don't start subagents (council.py is allowed); never post on Matrix.
STOP WHEN: all eleven have a council-clean text in their queue items or a recorded reason, and your final message (the table) is sent. Print `WORKING: TIGHTEN-COMMENTS - <phase>` before long passes.
