# PLAN: title for Gizooyx/qubes-os-helper#2 (pre-judge hold, 16 Dec)

## Problem
The queue item RESUBMIT-V3-Gizooyx-qubes-os-helper-2 has no title_file, so the executor keeps the live title
"Harden tar extraction and Salt formula name validation [sec:high]". Gemini 4 Neon wrote that title, and
Gemini never writes submitted text. push.md step 6 already says the title becomes the commit subject.

## Options
1. Keep the live title. Rejected: written by Gemini, and it describes "hardening" rather than the behaviour.
2. A symptom title ("dom0 tool writes files a qube chooses when copying ..."). Rejected for a PR: D3.3 governs issue titles;
   for a PR the skill (D2.1, check 11) says the title is the commit subject plus the tag.
3. The fix commit's subject plus the tag: "Copy only the requested folder or formula from a qube [sec:high]".
   Chosen: matches D2.1/check 11, matches push.md step 6, and is what the pre-judge asked for.

## Steps
- Write PR-2/pr-title.txt (one line, the title above).
- One cut-only prose round on the title (council.py --kind prose).
- style-check --kind pr-body with --title on body.md.
- Add "title_file" (and list it in "planned") in the queue item; record the shape tree cf56cba5 in
  COUNCIL/RESUBMIT-V3-Gizooyx-qubes-os-helper-2-code-v4/round-1/TREE.
- Code, commits, tree, body and proof stay as they are.

Author: Claude Opus 5.5 (claude-opus-5-5), this lane.
