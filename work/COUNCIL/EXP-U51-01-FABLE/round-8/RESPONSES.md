# Round 8 responses (prose: the qubes-issues ticket)

Answered by Claude Opus 5.5 on 15 Dec 2026, which also wrote every change below. RESULT was clean, with no blocking point from any critic. I accepted four non-blocking points that make the ticket more exact (title, variants, the #11323 attribution, the workaround after removing the key), so the revised ticket goes to round 9 as a confirmation round. No code changed: tree `af8ca7f581a7fdd41994033969cd7b267706592d`.

Facts checked for these answers, on 15 Dec:

- `run-stock-4.3.19.log` step 4 ("Remove admin-global-permissions from the pillar and apply"), lines 451-458 of the published log: after `rwx`, then `ro`, then removing the key, both include files keep three `sys-gui` lines ("admin-global-rwx 3, admin-global-ro 3").
- `qvm/sys-gui.sls` lines 9-10 and 32 on `release4.3` (823040c) and `main` (e0836d5): `{{ salt['pillar.get']('qvm:sys-gui:template', 'fedora-44-xfce') }}: qvm.template_installed`. So step 1 of the ticket installs the template that step 3 uses.
- The README at tracker commit 001b2a06, fetched anonymously (HTTP 200), is byte-identical to the local copy given to the critics.
- The lane transcripts: attempt 6 of this lane ran on `claude-fable-5-1` and wrote the ticket revision that round 7 judged. The steps' lead-ins and the fold's summary and note lines of that revision are still in the ticket.

## openai/gpt-6.3-astra

- W4, T7, "or one of its variants" claims more than was set up: accepted. Brief summary sentence 2 is now "This affects users who opt into sys-gui and lower its permissions after the first setup." The test record lists the variants under "Not covered" (rendered, not set up), and the PR text says so in its verification paragraph. The ticket now claims only what was run, and `sys-gui` is the one qube it names. Sentence 3 drops "with sys-gui" for the same reason: "I reproduced this with the stock package on Qubes OS 4.3.2."
- W1, D3.2, release line "R4.3": rejected. ISSUES.md rule 3 and `templates.md` ask for `R4.3` plus the one package version the bug lives in. 74% of human reports write just `4.3` or `R4.3`, and maintainers ask for the package version when it's missing (#11086). The point release 4.3.2 is in sentence 3 of the summary and in the fold (`cat /etc/qubes-release`). You noted yourself that no maintainer objection backs the other form.
- W7, T7, "which is how #11323 suggests limiting sys-gui" names an operation the comment doesn't: accepted in substance. The comment says "you can disable `admin-global-permissions`". The sentence now gives the action to the reader and only the description to the comment: "The lines also stay after you remove `admin-global-permissions` from pillar to get the limited `sys-gui` that #11323 describes." I didn't take "where marmarek suggests disabling this permission". Round 7 asked the ticket to cite the comment without narrating what a maintainer said (round-7 RESPONSES, Gemini 4 Neon), and the link opens that comment.
- D3.1, D3.7, the shape and the division between ticket and PR: no change asked. Kept.
- D4.1, S6, the opening and the model line: no change asked. Kept.

## ai-gateway/gemini/gemini-4-neon

- W7, T7, "I reproduced this ..." after a sentence that opens with "This": rejected. Both pronouns point at the problem that sentence 1 states. Bug reports use "I reproduced this" in exactly that sense, and T3 asks for cohesion by pronouns. Naming the two effects again would repeat Actual, which round 7 asked the summary not to do (round-7 RESPONSES, Gemini 4 Neon, third blocking point). The sentence still gives D4.1's last slot, what was shown and on what: the stock package on Qubes OS 4.3.2. It is now shorter, see the GPT point above.
- D1.5, sentence 2 repeats "lower the global permissions": accepted. It now reads "lower its permissions". The summary has 49 visible words, inside ISSUES.md rule 4.
- Title length and repeated "global": accepted. The title is now `sys-gui keeps global write access after its permissions are lowered to ro [sec:low]`, 73 characters before the tag. I kept "lowered" rather than "set": `ro` set before the first setup isn't affected (the control run), so the title names the change.
- Workaround incomplete after the key is removed: accepted. I confirmed it in the published stock log, step 4, lines 451-458. A sentence follows the one about removing the key: "In that case, also delete any `sys-gui` lines from `admin-global-ro`." With "any", it is also right for someone who removed the key straight from `rwx`, where `admin-global-ro` has no such lines. The workaround line for the reported case (lowering to `ro`) is unchanged.

## anthropic/claude-fable-5-2 slot (answered by Claude Opus 5.5, per the SUMMARY's "actual" column)

- D3.1 shape: no change asked. Kept.
- D4.1 grounds first: no change asked. Kept.
- Check 9, claims on the linked page: no change asked. The new sentence about `admin-global-ro` is backed by the published stock log, step 4. The README's file list links that log.
- Add the documented revert (`qvm-remove`, then a new setup) to the #11323 sentence: rejected. Round 7 removed the revert case from the ticket on a blocking point (round-7 RESPONSES, GPT 6.3 Astra: "the ticket repeats the PR's explanation"), and the PR text carries it ("even by removing the qube as documented and setting it up again with `ro`"). Sentence 2 of the summary still covers those users: their first setup had `rwx`, and their later setup lowered it.
- Title: accepted with your wording (see Gemini above).
- Sentence 2, repeated "the global permissions": accepted as "lower its permissions". I used "its" rather than "them", because "its" binds to the nearest noun, `sys-gui`, and "them" could also mean "users".
- Step 3 hard-codes `fedora-44-xfce`: rejected. Step 1 installs that template: `qvm/sys-gui.sls` lines 9-10 and 32 on `release4.3` and `main` set `fedora-44-xfce` as the default template of `sys-gui` and install it (`qvm.template_installed`). A reader who followed step 1 has it. The command stays as it was run, which D3.5 asks for.
- Model line, "text by ... Claude Fable 5.1": kept. The lane transcripts show attempt 6 on `claude-fable-5-1` writing the ticket revision that round 7 judged. Its step lead-ins and the fold's summary and note lines are still in the ticket, so Fable 5.1 did part of the text step. The critic in the Fable 5.2 slot of this round was Claude Opus 5.5, which the review list already names. The council record shows the actual model.
- S6 on the model line: kept on one line, as before.

## Result

These changes go to round 9, a confirmation round on the ticket exactly as it will be posted: the title, summary sentences 2 and 3, the #11323 sentence and the new sentence about `admin-global-ro`. Style check of the revised body (`--kind issue --repo QubesOS/qubes-issues --sec`, with the new title): see `checks/style-check-issue-r9.txt` in the lane dir.
