# Responses to council round 2: EXP-U54-BSD-GUESTS-base-errata

Writer: Claude Opus 5.5. Artifacts: `advisory.md` (private form) and `contact-request.md` (fallback issue). Critics: openai/gpt-6.3-astra (5 blocking), ai-gateway/gemini/gemini-4-neon (5 blocking), anthropic/claude-fable-5-2 (4 blocking). Several points were raised by two or three critics; each answer says which.

## Blocking points

1. No attacker gain (Astra 1, Neon 1, Fable 1). Fixed with Fable's wording, which SECURITY.md asks for ("what they gain") and which states the gain with its limit and its uncertainty: "With a crafted answer the attacker can attempt to exploit that overflow in any program in the qube that looks up a name. That would cross from the net qube into a qube it serves. At most it gives control of that program, inside that one qube. I didn't write an exploit and didn't analyse whether it gets that far." The precondition and how common it is are now in paragraph 2: networked qubes from the template before its updater has run, and the README's "Not for daily use or production networks yet".
   Astra also asked for `[bug:mid]`. Rejected, with the reason: the kind follows the four grounds. The attacker is a malicious net qube, which the Qubes threat model treats as untrusted. It controls the DNS answers. The boundary is the one between a net qube and the qubes it serves. What was shown is that the template lacks the fix that OpenBSD labels "SECURITY FIX" for that resolver, verified live (`syspatch -l`) and in the image (the `unpack_dname` limit). The text claims no exploit and attributes the classification to OpenBSD. Fable and Neon keep `sec` (D4.1a). The priority `mid` comes from the verifier's verdict, which the lane brief fixes; Fable's point that the README's early-testing line argues for `low` goes to the priority judge in SUMMARY.md.

2. Live and offline evidence mixed in one sentence (Astra 2, Neon 2, Fable 2). Fixed: paragraph 1 ends "I verified on Qubes OS 4.3.2 that the shipped template lists no installed OpenBSD patch." Paragraph 2 says "The libc in the image still has the limit that erratum 015 lowers. I read that from the image file, not in the running qube."

3. The workaround claimed more than the run shows (Astra 3). Fixed: the table says what the updater did ("In my tests the template's own updater ... installed the missing patches") and the static binaries' hashes stay "unchanged". Paragraph 6 says the updater stopped with exit 24 right after boot on the nested system and installed all 35 once `reorder_kernel` had finished, and that a qube created from the updated template started. Nothing says that running qubes pick up the patches.

4. Folds without commands, with script markers, and live claims without a fold (Astra 4, Neon 4). Fixed. Fold 1 is the first run's log, which prints each command above its output. Fold 2 gives the `sha256` command from the second run's script above the hash lines. Fold 3 gives the dom0 command above the exit-24 lines, and the two commands above the bare-metal lines (the template's boot log and `qubesdb-read` in dom0). Fold 4 starts with the `$ file` line and keeps the `qgui-xwin` line. No fold has a script marker. The three scripts of the second run are published under `scripts/` on the proof page, with role names; the bare-metal script stops where its log stops.

5. Model lines incomplete (Astra 5, Neon 5). Fixed: the advisory says "finding and first test run by Claude Fable 5.2, verification by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5". The contact request says "repository check by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5". The judge removes a critic whose review fails in round 3.

6. The documented update path (Fable 3). Fixed with Fable's facts, each linked: "The tester guide says errata come through `syspatch` in the template, but its test steps never run it." The README row "8.0, errata up to 035" is quoted and matched to the kernel. The update check sentence names the cause: `qubes_update_check` waits for the service key `qubes-update-check` to be 1, and dom0 sets no such key.

7. Two static binaries named where the evidence shows three, and the resolver claim in visible text (Neon 3, Fable 4). Fixed: "Three of the template's Qubes binaries are statically linked: `qubes-img-rgba`, `qubes-set-monitor-layout` and `qgui-xwin`. OpenBSD's patch for 015 says to rebuild statically linked programs after libc, and the updater doesn't change these three. I don't claim an attack through them." The `0x402` compare in the two unstripped binaries is only in fold 4. The remedy says "the three static binaries".

## Non-blocking points

Astra
1. Opening repeats the title. Fixed: the opening is now the attacker and the DNS answers.
2. "or anyone who controls the network behind it". Fixed: dropped; "A malicious net qube controls the DNS answers that reach the OpenBSD qubes behind it."
3. "Those answers are the input of erratum 015". Fixed: "the libc resolver that parses those answers lacks OpenBSD erratum 015, the fix for ..."
4. "dom0 and other qubes are not directly affected". Fixed: removed; the limit is "inside that one qube".
5. The component list. Kept in one sentence: the maintainer needs to see that X is among them, because the tester guide says X is only updated with a new package.
6. Who applies the kernel errata. Fixed: "The Xen kernel is built with all 26 kernel errata, which matches the README row".
7. Observation and conclusion mixed in the update-check sentence. Fixed: present tense for the behaviour, with its cause; the observations are in fold 3.
8. Status 24 and its cause. Fixed: paragraph 6.
9. "only a rebuild changes them". Fixed: "the updater doesn't change these three".
10. "Three changes would close this". Fixed: no count, one mood ("could"), and "I didn't build or test any of these changes."
11. The tester guide correction. Fixed: "and drop the line that X is only updated with a new template package".
12. The proof sentence. Fixed: "The logs, the scripts of the second run and the file comparisons are already public, in my tracker. They contain no exploit".
13. The contact request. Fixed: the first sentence is split; "Could you switch the form on, or tell me where to send it?". I kept "I'd like to send a security report", because the request needs a reason.
14. Norms files describe QubesOS repositories. Agreed; the project's SECURITY.md and issue forms decide channel and content.

Neon
1. Title without "userland". Fixed: "OpenBSD drop 1 template ships without seven userland security fixes [sec:mid]".
2. to 4. Sentence 1 and 2 subjects, the erratum sentence. Fixed, as Astra 1 to 3.
5. "on Qubes OS 4.3.2" twice. Fixed: once in paragraph 1.
6. "marks ... as security fixes". Fixed: "labels seven of the nine userland errata that the image lacks "SECURITY FIX"".
7. The update-check sentence. Fixed, as Astra 7, naming `qubes_update_check` and its check.
8. Table row 3. Fixed: "sha256 of the three static Qubes binaries"; the hashes are in fold 2.
9. The qube created from the updated template. Added to paragraph 6.
10. Heavy subjects in paragraph 4. Fixed: the `unpack_dname` detail moved to fold 4.
11. The remedy paragraph. Fixed, as Astra 10 and 11.
12. "It" in the proof sentence. Fixed: "They contain no exploit" follows "The logs, the scripts ... and the file comparisons".
13. The contact request's "private" and the config link. Fixed: no "private contact"; "The "Security problem" link on the new-issue page points to the same form."
14. Names and quotes missing on the proof page. Fixed: the index names the three binaries, `qubes.InstallUpdatesGUI` and `qubes_update_check`, quotes the README row and the tester guide line, and has a section on the update check with the Linux agent's lines.

Fable
1. Decisions to keep. Kept.
2. "Those answers are the input". Fixed, as Astra 3.
3. Paragraph 2 doing three jobs, and the 35. Fixed: "so `syspatch` offers all 35 patches, the kernel ones too"; the update-check sentences are their own paragraph.
4. "the unpatched bound" before its definition, and disassembly operands in visible text. Fixed: the visible text says "the limit that erratum 015 lowers"; fold 4 explains `MAXDNAME`, `MAXCDNAME` and the operands.
5. The exit-24 window seen only on the nested system. Fixed: "On my nested test system ..." and "On fast hardware the window is probably shorter." The index drops "No claim here is about timing or memory" and gives the start times.
6. "Three changes" and mixed moods. Fixed, as Astra 10.
7. "as the Linux agent does" not on the linked page. Fixed: linked to `qubes-sysinit.sh` lines 11-12 at upstream `main`, and the index quotes the template comment "dom0 turns it on by default" and the bare-metal result.
8. The tester guide's X line. Fixed, as Astra 11.
9. "my tracker". Fixed.
10. "0" and "none" in the table. Fixed: "0".
11. Fold 1 without commands. Fixed, as blocking 4; the scripts are published beside the logs.
12. Fold 2 without the `file` line and the `qgui-xwin` line. Fixed.
13. Priority and form severity. The priority stays `mid` from the verifier's verdict, and the point goes to the priority judge in SUMMARY.md. POSTING.md says the form's severity is "Moderate" and that the title tag stays for the case where the maintainer asks for a public issue.
14. "The logs keep only the sections of this report" was not true. Fixed: the index says which three logs were cut and that some logs hold other sections this report doesn't use.
15. Contact request sentence split. Fixed, with your wording.
16. "or name another private contact". Fixed, with your wording.
17. The trailer placement in the form. Kept at the end of the body, after the last field: the judge posts with GraphQL `createIssue` and `issueTemplate: "Bug"`, which applies the form's labels `type:bug` and `status:triage`, and the model line has to be last (the mechanical check fails otherwise). POSTING.md says so.
18. The contact request's model line. Fixed, as blocking 5.

## Choice

All three critics chose the private form if the judge finds it switched on, and otherwise the contact request alone, with no finding in it. That is the plan.

## Checks

`style-check.txt`: advisory 0 failures, 3 warnings (two identifier-dense lines that are the version line and the list of the three static binaries, which the remedy needs by name, and the long `Models used:` line); contact request 0 failures, 0 warnings. Proof index: 0 failures.
