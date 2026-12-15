# Responses to round 2, RESUBMIT-ISSUES-qi-4-11378 (QubesOS/qubes-issues#11378)

Answers and the round-3 text by Claude Opus 5.5 (15 Dec). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. This is the first full review; round 1 was incomplete.

## Blocking points

GPT 6.3 Astra:
1. "The calls work again only after the file ... is removed" claimed more than after.log shows. Fixed. The sentence is gone from the summary. Additional information now says what happened in my run: the calls worked again after I removed the file of registered arguments and the test policy file. It adds, marked as an expectation, that removing only the invalid line should also work, because the error names only that line.
2. "A qube can do this only if a policy rule lets it register arguments for any service name" was an exclusivity claim. Fixed: "Registration is disabled by default" (linked: the service's own documentation, L36-L38 at v4.3.15). "My test used a custom rule that allows it for any service name." The text no longer claims that this is the only rule that triggers it.
3. The steps assumed that the named files and qubes belong to the test. Fixed. The steps open with "Run these in dom0 of a test system. Step 3 expects no registered arguments yet, and the cleanup removes the file it creates." The cleanup names exactly the test's qubes and files.
4. "the mode of the policy files that packages install" had no single value and no source. Fixed. Expected now says the file should be readable by the `qubes` group. Its source is qrexec's own policy admin API, which writes its policy files with mode `0664` and group `qubes` (qrexec/policy/admin.py L210-L219 at v4.3.15, `temp_path.chmod(0o664)` and `chown` to group `qubes`). The exact mode of the fix is left to the PR.

Gemini 4 Neon:
1. Overbroad recovery claim. Fixed, see GPT point 1.
2. Mismatch and no source on packaged modes. Fixed, see GPT point 4. The packaged modes stay in the proof folder (policy-file-modes.txt), linked from the visible text.
3. The proof link was only inside the fold. Fixed. Additional information links "the run logs and the modes of the packaged policy files" in the visible text, and the fold has no link left.
4. Bare "The file" and its scope. Fixed. The summary says "Any registration also creates the file of registered arguments readable only by its owner", so the owner-only mode isn't tied to the wildcard rule. Step 3, an ordinary registration, shows it.

Gemini 4 Carbon:
1. Two false "only" claims. Fixed, see GPT points 1 and 2. On the precondition: I checked the parser at v4.3.15 (qrexec/policy/parser.py L167). It rejects `+` in the service column, so a rule must allow `policy.RegisterArgument` for an argument that holds such a name. The text says only what my test used.
2. Contradictory and unsourced mode rule. Fixed, see GPT point 4. The line numbers Carbon gave for admin.py (L244-L248) are `policy.GetFiles` at v4.3.15. The code that sets the mode is `_common_replace`, L210-L219, which the link uses.

## Non-blocking points

GPT 6.3 Astra:
- Commas and order in sentence 1. Reworded, with the daemon as the subject ("The qrexec policy daemon stops loading the policy, and qrexec refuses calls from qubes, once ..."). I kept both effects: the first is in the daemon, the second is what the user sees.
- The permission problem as a second issue. Kept in this issue, because the title (frozen by the brief) names both problems and QubesOS/qubes-core-qrexec#262 fixes both. The summary gives it one sentence of its own.
- Steps as the subject of behaviour. Fixed. Expected and Actual name `policy.RegisterArgument`, the registration and qrexec.
- The journal line. Fixed: "The policy daemon recorded this error:".
- The 662cbf08 aside conflated two meanings of "argument". Fixed: "The code on `main` doesn't check it either." No commit is named.
- Fold title. Fixed: "Test run and recovery".
- Keep headings, release, tag, disclosure. Kept.

Gemini 4 Neon:
- Modality and actors in Expected and Actual. Fixed, with `should` in Expected.
- Tense shift in Actual. Fixed: the recovery sentence moved to Additional information.
- Commas in sentence 1. See above.
- "without a check", the umask wording, the PR sentence. Fixed: "without checking it". "The service inherits `umask(0077)` from `qrexec-daemon`." The PR "validates the tokens and creates the file with mode `0664` for the `qubes` group", as its description says.
- Pre-existing registrations. Fixed in the steps' introduction.

Gemini 4 Carbon:
- "qrexec" as the opening subject. Fixed: "The qrexec policy daemon".
- Cohesion of "The file". Fixed.
- "because" in Expected. Fixed: removed.
- "step 6 is refused", the recovery sentence, adjacent code blocks. Fixed. qrexec is the subject, the recovery moved out of Actual, and each code block has its own line before it.
- The 662cbf08 detour and other tokens. Fixed: one plain sentence about `main`. The PR sentence says "validates the tokens".

## Choice

All three chose B. Kept: one fold with the clean run of 14 Dec.

Model line: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon gave valid reviews in this round and are added to the review list.
