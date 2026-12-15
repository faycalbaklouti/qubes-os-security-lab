# Responses to council round 3: EXP-U54-BSD-GUESTS-base-errata

Writer: Claude Opus 5.5 (ai-gateway-anthropic route from 21:19 UTC). Artifacts: `advisory.md` and `contact-request.md`. Result: blocking (3 valid critiques, 5 blocking points, all from openai/gpt-6.3-astra). ai-gateway/gemini/gemini-4-neon (which ran partly on Gemini 4 Carbon): ready after the non-blocking changes. anthropic/claude-fable-5-2: ready after the non-blocking changes. A first attempt of this round stalled before any critic ran (`round-3-stalled/STALLED.md`).

## Blocking points (openai/gpt-6.3-astra)

1. "in any program in the qube that looks up a name" and "At most it gives control of that program" stated a reach and a bound that the file comparison doesn't establish. Fixed: "With a crafted answer the attacker could attempt to exploit that overflow in a program that looks up a name. If the overflow can be exploited, the attacker would gain control of that program, inside a qube the net qube serves. I didn't write an exploit and didn't establish whether the overflow can be exploited." SECURITY.md asks for "what they gain", so the gain stays, as a condition, with the limit of what was established.
2. `[sec:mid]` unsupported; use `[bug:mid]`. Rejected again, with the reason given in round 2: the four grounds are stated in paragraph 1 (a malicious net qube, which the Qubes threat model treats as untrusted; the DNS answers it supplies; the boundary between a net qube and the qubes it serves; what was verified, the missing fix for that resolver, which OpenBSD labels "SECURITY FIX"). The text claims no exploit and states the gain only as a condition. Fable and Neon keep `sec` in this round. The kind and the priority come from the verifier's verdict, which the lane brief fixes; SUMMARY.md passes the doubt about the priority to the priority judge. If this point stays open after round 4, the arbiter round decides it.
3. "until the template's own updater has run" ignored the failed early run and running qubes. Fixed: "Affected are networked qubes that run on the unpatched template ... A qube that runs while the template is updated keeps the old files until it restarts." The table is introduced by "On a successful run, the template's own updater ... installed the missing patches", and the exit-24 paragraph follows it.
4. Fold 1 printed commands that would run in dom0 if pasted, because the log drops the quotes. Fixed: the fold opens with "The log prints each command after `$`, without its quotes. Each command after `qvm-run -p -u root openbsd-8` was passed as one quoted argument and ran in the template. The script is `scripts/first-run-16-update.sh` on the proof page." That script is now published, with role names. The log stays verbatim, apart from two section titles that pointed to a note outside this report (the proof index says so).
5. The folds lacked the first `syspatch -c` result and the start of the new qube. Fixed: fold 2 now shows the second run's `syspatch -l` and `syspatch -c` before the update (0 installed, 35 offered) and after it (35 installed, none offered), with the hashes. Fold 1 ends with the creation and start of a qube from the updated template.

## Non-blocking points

openai/gpt-6.3-astra
1. Opening sentence. Fixed: "A malicious net qube can supply the DNS answers of an OpenBSD qube that uses it for DNS."
2. The two observations together. Fixed: paragraph 1 ends "I verified on Qubes OS 4.3.2 that the shipped template lists no installed OpenBSD patch. I checked the resolver's limit in the image file, not in the running qube."
3. The errata sentence. Fixed: "The image lacks nine userland errata. OpenBSD's errata page labels seven of them "SECURITY FIX"." The component sentence stays, corrected (Fable 1).
4. The update-check sentence. Fixed: "starts only when the service key `qubes-update-check` is 1", the two runs are told apart: "On a bare-metal Qubes OS 4.3.2 system dom0 had no such key, and the check didn't start. On the nested system, dom0 showed a pending update only after I ran the check by hand."
5. Release and package together; commit on the proof page. Fixed in paragraph 2. The table's last row says "SHA-256 hashes of the three static Qubes programs".
6. "On fast hardware the window is probably shorter." Fixed: removed; the sentence keeps "On my nested test system".
7. The static programs sentence. Fixed: "The updater left three statically linked Qubes programs unchanged: ...". The names stay, because the remedy asks for their rebuild.
8. Remedy: the update check as a separate problem, with an opt-out and the override link. Fixed: "For the update check, the agent could start it when dom0 sets no service key, as the Linux agent does, while a dom0 setting still turns it off." The link now covers lines 66-80, where the defaults are applied and dom0 keys override them.
9. The proof sentence. Fixed: "I've already published the test logs, scripts and file comparisons in my tracker. The missing fixes are OpenBSD's published errata, and the page holds no exploit:" with the URL on its own line.
10. Fold 3 combined two machines. Fixed: two folds, "Nested system: right after boot the updater stops with exit 24" and "Bare metal: the update check stays off, and dom0 has no service key for it".
11. The contact request's first sentence. Kept as written, with the policy first; Fable judged it ready, and the sentence states the symptom in its second sentence.
12. Disclosure trailers and norms files. Kept; agreed.

ai-gateway/gemini/gemini-4-neon
1. Decisions to keep. Kept.
2. Erratum 005 adds a tool and ships a newer CA bundle; it doesn't fix an existing tool. Fixed, as Fable 1.
3. "waits for" is wrong, and the starter checks the key too. Fixed: "starts only when ... is 1: both `qubes_update_check` and its starter check it once at boot", with the link to `qubes-late-start` line 23, in the advisory and the proof index.
4. The guide says it twice. Fixed: lines 63 and 74, both linked.
5. Fold 1 quotes and the first-run script. Fixed, as blocking 4.
6. Restart of running qubes. Fixed, as blocking 3.
7. Modality and pronouns in paragraph 1. Fixed, as blocking 1; sentence 2 now starts with "The resolver in the libc of the drop 1 template".
8. Observations split across paragraphs, and the repeated no-exploit sentence. Fixed, as Astra 2 and 9 (the proof sentence says the page "holds no exploit", which tells the maintainer what the public page contains).
9. "Once that had finished, it installed". Fixed: "Once `reorder_kernel` had finished, the updater installed all 35 patches".
10. Reviewer lists. Fixed: the advisory, the contact request and the proof index list Gemini 4 Carbon; the contact request also lists Claude Opus 5.5, which reviewed its plan in round 1.

anthropic/claude-fable-5-2
1. Erratum 005. Fixed: "and one adds the `dbupdate` tool with a newer CA certificate file."
2. Two guide lines. Fixed, as Neon 4.
3. Running qubes. Fixed, as blocking 3.
4. The proof sentence. Fixed, as Astra 9.
5. The garden path in the errata sentence. Fixed, as Astra 3.
6. Pronoun chain in paragraph 1. Fixed, as blocking 1.
7. "This affects" and the place of the "Affected:" line. Fixed: paragraph 2 opens "Affected are networked qubes that run on the unpatched template, release ..., package ...".
8. "ship the base patched and recorded". Fixed: "ship the base with the patches applied and recorded in `/var/syspatch`".
9. The updater could wait for `reorder_kernel`. Fixed: "The updater could wait for `reorder_kernel` to finish, or the tester guide could ask testers to wait."
10. Fold 1 quotes. Fixed, as blocking 4.
11. Fold 1 section title "(what dom0's updater runs)". Fixed: "(started here with qvm-run)", in the log and the published script; the index says so.
12. "see the note on the update check". Fixed: removed from the title, in the log and the script.
13. The boot ID lines. Fixed: fold 1 starts at the date line.
14. The "test steps" link. Fixed: lines 50-58.
15. The title tag on a form. Kept: the tag stays in `advisory.md` so the queue and the priority judge see it. POSTING.md item 9 tells the judge to keep it in the form title too, for the case where the maintainer asks for a public issue; it does no harm there.
16. The contact request's "same form". Fixed: "leads to the form behind that button."
17. The labels after `createIssue`. Added to POSTING.md: the judge checks that `type:bug` and `status:triage` are on the issue after posting, and adds them if not.
18. The private-first trade-off. Kept, with the proof-sentence rewrite.

## Checks

`style-check.txt`: advisory 0 failures, 2 warnings (W11 on the line that names the three static programs, which the remedy needs by name; S6 on the `Models used:` line); contact request 0 failures, 0 warnings. Proof index: 0 failures.
