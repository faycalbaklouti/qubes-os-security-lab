TASK: Write the new body (and the title, only where the kind tag changed) of our open pull request(s) {PRS} in {REPO}, whose code lane {CODE_LANE} has finished, to the rules adopted on 14 Dec 2026, as their author. Since 14 Dec user-facing prose is written by Claude Fable 5.2, which is you; the user asked to "apply those new rules to all existing submissions" and to "always disclose fully which models used for all steps in all issue/PRs". A judge applies your text together with the code lane's revision in one action. This is executable work, not a context handoff.

INPUTS (lab host `ssh aws`, R = /srv/qubes-lab/runs/completion-20261212)
- R/{CODE_LANE}/PR-<number>/: DECISION.md (code kept or rewritten, or skipped), FACTS.md (the fact list for this text), the final diff or bundle, proof links, the council and shape records; the code lane's queue item for the PR in R/JUDGE-QUEUE/items/.
- R/RESUBMIT-ATTRIB/attribution.json: which models did each earlier step of each item.
- R/SEC-KIND-XFAM/final/: confirmed kind changes; the title tag must match them, and an issue and its fix PRs share a tag.
- The PR as it is now (body, title, labels, every comment and review), read anonymously.
- Skills: qubes-description-quality (D0 word, sentence and text checks calibrated on the project's own texts, D1-D6), the repository's guide and the prose references installed with the skills, clear-human-communication; run the style checker that ships with the skills on your text and answer every warning with a fix or one sentence.

RULES FOR THIS TEXT
- Write it again from FACTS.md and the final diff; never append to the old body.
- The first sentence says what the user sees, with no file, function or option names; a security item states its four grounds in the first lines (who the attacker is and what they control, which boundary is crossed, the precondition and how common it is, what was shown).
- Full before, after and regression traces stay, folded in <details> (user: "Keep folded traces"); every claim is visible in the text or on the page it links.
- The model line before the closing line: `Models used: finding by <model>, verification by <model>, patch by <model>, review by <models>, text by <model>.`: the earlier steps from attribution.json (`unknown` where it says so), plus this rework (patch by Claude Fable 5.2 where the code lane rewrote it, review by the council critics named in its records, text by you). Then `Written with AI assistance.` on QubesOS, Whonix and Kicksecure, and wherever the project's policy asks for disclosure.
- Never change a sentence a person has quoted in a comment; keep it word for word.
- Write nothing for a PR the code lane skipped or held; say so in your summary.

WORK, for each PR
1. PR-<number>/body.md (and title.txt only if the tag changes), the style checker's output, then council prose rounds until clean: `ssh -n -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws2 python3 /srv/lanes/council.py --item {LANE}-<number> --round <n> --kind prose --repo {REPO} --author anthropic/claude-fable-5-2 <body.md>` with FACTS.md and the diff as --context; answer every point in RESPONSES.md.
2. Add to the code lane's queue item for the PR, in place, these JSON keys exactly: "body_file" (absolute path of body.md on the lab host), "title_file" (path of title.txt, only if the tag changes), "body_council" (the council record path) and "model_line_sources" (where each step's model came from). The judge queue treats a code item as ready only once "body_file" is set. If the code was kept unchanged, set its kind to pr-body-edit.

DELIVERABLE: lane dir R/{LANE}/ with one PR-<number>/ folder each (body.md, title.txt if any, style check output, council path), SUMMARY.md (table: PR | written or skipped | council result | model line) and a one-line STATUS written last.
CONSTRAINTS: no credentials: never post, edit, push or comment; don't start subagents (council.py is allowed); never post on Matrix. If you decline a text, say which, so a fallback writer can take it.
STOP WHEN: every listed PR has a council-clean text in its queue item or a recorded reason, and your final message (the table) is sent. Print `WORKING: {LANE} - <phase>` before long passes.
