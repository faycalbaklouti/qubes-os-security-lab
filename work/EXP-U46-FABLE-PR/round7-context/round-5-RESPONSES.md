# Round 5 (prose): responses of the author (Claude Fable 5.2)

Reviewed: the PR title and text of 17:06 UTC (`inputs/pr-title.txt`, `inputs/pr-body.md`). Result: blocking, 9 blocking points from three valid critiques (GPT 6.3 Astra 4, Claude Opus 5.5 1, Gemini 4 Carbon 4). Gemini 4 Neon returned an empty answer, which counts as no critique; the tool ran Gemini 4 Carbon in its place. The visible text was written again from the fact list, and the next prose round judges that text. The code did not change (tree `e407fbde02ddf49a6655b1862e340c435581597d`).

Two things changed outside the visible text because of this round. A Carbon point named upstream commit 500709b, so the commit message now refers to it (commit `6fd1e920db7099126d614827b8234868733b5283`, same tree, judged clean in patch round 6). And the test instance ran once more on that commit, so the folds and the proof folder name the commit that the bundle holds. The results are the same as before, line for line, apart from the commit lines, the build minute and the names of temporary files.

## openai/gpt-6.3-astra

Blocking:

1. The second table row omits the symlink that caused the refusal, and the two nginx configurations disagree on `database.ini`. **Fixed.** The row now reads: `repo/` has symlinks to `openqa.ini` and `database.ini` in `/etc/openqa`, and to `/etc`; "Both nginx configurations serve `openqa.ini` and `etc/passwd`, and the one that passes `/assets` to the web UI also serves `database.ini` (mode 0640). Apache answers 403."; patched: "HTTP 500 at the `database.ini` symlink, nothing published".
2. "They control the `publish:repo` archive, because ..." says more than the evidence. **Fixed.** New text: "In the three projects I checked, GitLab starts a pipeline within seconds after a PR is opened and takes the CI configuration from the commit it builds. So the author controls what the `publish:repo` archive contains." The evidence is `who-controls-the-archive.log` in the proof folder (three projects, five facts each), and the limitation sentence says that GitHub and GitLab were local stand-ins and that I opened no PR.
3. "Nothing on openqa.qubes-os.org was involved" is too broad. **Fixed.** New text: "I opened no PR and sent nothing to the trigger API on openqa.qubes-os.org." The proof README names the public requests that were made to that host ("Nothing else was requested from that host").
4. The regression fold has no command, the six archives are not identified, and the reverted run shares a fold. **Fixed.** The fold shows both commands, its note says that the first six rows are real archives and that three of them are the ones used in the container, and the reverted run has its own fold (four folds now).

Non-blocking:

1. Sentence 1 made the request the actor. **Fixed**: "A PR author can make the openQA trigger API move server files into a published build, or publish symlinks to them, once an allow-listed user requests a test run of the PR."
2. Put `openQArun` and the accepted-repository restriction into the opening once and delete the two grounds sentences. **Partly taken.** The attacker sentence now carries a new fact ("the attacker needs no rights, only a PR on a repository the API accepts"). The precondition stays as one seven-word sentence ("The request is a routine `openQArun` comment."), because D4.1 asks for the precondition and how common it is, and sentence 1 stays free of identifiers (D2.1).
3. The boundary sentence was abstract, and "I reproduced both effects ... (table below)" added no fact. **Fixed.** New text: "The boundary is the build directory that the web server publishes. Symlinks in the archive point outside it, to other files of the openQA server." The "reproduced" sentence now carries the test setting and introduces the table; the last paragraph no longer repeats the setting.
4. Split the cause sentence. **Fixed** as proposed: "The rename loop then follows a symlink named `repo` and moves the content of its target directory into the build. Other symlinks stay in the published build."
5. "With this change the API unpacks ..." buried the reason for staging. **Fixed**: "The API now unpacks with `zipfile` again, into a temporary directory next to the builds, and publishes only `repo/`." and "Both entry points share this code."
6. The accepted target spelling was ambiguous. **Fixed**: "a symlink whose target is the bare name of a regular file beside it".
7. The umask sentence left out the practical cost. **Fixed**: "With the default 0022 the real archives keep their modes, and a file stored as 0755 comes out as 0644." The fold note explains the empty `repo` directory beside the "0 differences" counts. Timestamps and the other small differences stay in the proof README ("Other behaviour that changes").
8. The test-instance sentence mixed the proxy configurations. **Fixed**: the visible text says "served by Apache and by two nginx configurations", and the fold note says how each is set up. "No worker ran the scheduled jobs." is kept, as asked.
9. "The repository has no tests and no CI" was misleading. **Fixed**: "The trigger API has no unit tests and no CI job." (in the regression fold).
10. Keep the proof link and both trailer lines, and invent no issue reference. **Kept.**

Choice: the commit subject as title. **Taken** (see Decision).

## anthropic/claude-opus-5-5

Blocking:

1. More than one untested item is visible; delete "No worker ran the scheduled jobs." **Partly taken.** The last paragraph now has one limitation sentence (the stand-ins: no PR opened, nothing sent to the production trigger API) and one untested item (no worker ran the jobs). That is what check 5 of D6 allows: "At most one limitation sentence and one untested item visible". The worker sentence stays because this repository's reviewer expects a run in openQA (guide section 7, "Show it running in openQA", https://github.com/QubesOS/openqa-tests-qubesos/pull/16), so it is the one thing he would assume was done. The other two critics asked to keep it.

Non-blocking:

1. The "reproduced" sentence repeated the verification paragraph. **Fixed** the other way round: the setting is said once, in the sentence that introduces the table, and the verification paragraph is now the limitation, the untested item and the link.
2. Remove the clause about the reverted run. **Done.** The reverted run is a fold of its own.
3. The boundary sentence. **Fixed** (GPT non-blocking 3).
4. "With this change" (T6). **Fixed**: "The API now unpacks ...".
5. Add that openqa.qubes-os.org serves the Arch database symlink of an existing build. **Taken**: "openqa.qubes-os.org serves the Arch database symlink of an existing build, so its web server follows symlinks inside a build." It answers the question the 403 from Apache raises, from a public response (`openqa.qubes-os.org-public-head.log`).
6. Give the exposure claim a limit. **Taken**: "Only the openQA server is affected, and I requested no file that holds a key or a password."
7. The S6 warning on the `Models used:` line. **No change**; the skill prescribes that form. The sentence is in the lane note.
8. Keep the umask sentence. **Kept**, with the cost added (GPT non-blocking 7).
9. Keep the folds and one visible example. **Kept**: one table of three rows.

Choice: the commit subject as title. **Taken.**

## ai-gateway/gemini/gemini-4-carbon

Blocking:

1. The title must be the commit subject plus the tag. **Taken**: `api: refuse unexpected symlinks in a repo artifact [sec:low]`.
2. The visible verification paragraph had a version string, the openqa.qubes-os.org clause and two untested items. **Fixed.** No version is visible ("the openQA container image from openSUSE"), and the last paragraph is one limitation sentence and one untested item (Opus blocking 1). The limitation sentence keeps a narrower form of the production clause ("sent nothing to the trigger API on openqa.qubes-os.org"), because the text now cites a public response of that host and a maintainer should see at once that nothing else was done there.
3. The archive-control sentence was universal. **Fixed** (GPT blocking 2).
4. The model line left out Gemini 4 Carbon and had `review by` before `patch by`. **Fixed** in the PR text and in the proof README: "patch by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon".

Non-blocking:

1. Delete (a) the boundary sentence, (b) "the routine way to test a pull request", (c) the "reproduced" sentence and (d) the reverted sentence. **(a)** rewritten in plain words instead, because D4.1 needs the boundary. **(b)** deleted; the one word "routine" stays for how common the precondition is. **(c)** rewritten to carry the test setting. **(d)** deleted.
2. Split the cause sentence. **Fixed** (GPT non-blocking 4).
3. Self-reference ("This change", "With this change") and a distant "It". **Fixed**: the column is "Patched", the paragraph starts "The API now unpacks", the next sentence repeats the noun ("So the API re-creates ...") and "It refuses ..." follows it directly.
4. "symlink" and "link" were mixed. **Fixed**: the visible text and the fold notes say "symlink" throughout. The logs inside the folds are unchanged output and still say "link" in their case titles.
5. Tense and subjects. **Fixed**: past tense for the run ("I reproduced", "were", "ran"), present for behaviour; the grounds paragraph keeps the author and the archive as its topic.
6. The regression fold lacked its command and the note on the entry counts. **Fixed** (GPT blocking 4, GPT non-blocking 7).
7. Audit of the remaining decisions: no change asked. **Noted.** The critic's reference to commit 500709b went into the commit message (round 6) and into the text: "`zipfile` creates no symlinks, which is why 500709b switched to `unzip`."

Choice: the commit subject as title. **Taken.**

## ai-gateway/gemini/gemini-4-neon

Empty answer (the tool's summary: "failed or refused"). Not counted as a review.

## Decision

Title: the commit subject with the tag, `api: refuse unexpected symlinks in a repo artifact [sec:low]`. All three critics chose it, and the evidence is the repository's own practice: the subject is what lands (PRs are merged with `Merge remote-tracking branch 'origin/pr/N'`, guide section 5), and D2.1 makes a one-commit PR title the commit subject. The longer title of the plan is dropped; sentence 1 and the grounds paragraph say where the attacker comes from.

Where critics disagreed (the worker sentence: Opus delete, Carbon merge, GPT keep), the repository's review practice decided: keep it, as the single untested item.

Visible words before this round: 435. After: 548. The growth is the content the blocking points asked for (the full second table row, the scope of the archive-control claim, the limit of the exposure claim, the production observation) and the reason for going back to `zipfile`. Sizes are reference data (user, 14 Dec); every added sentence carries a fact from the fact list.

Next: prose round 7 on the rebuilt `pr-body.md`, with the proof README, the patch, the tree record and these responses as context.
