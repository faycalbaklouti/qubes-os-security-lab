# Round 7 (prose): responses of the author (Claude Fable 5.2)

Reviewed: the PR text written again after round 5 (`inputs/pr-body.md`, 548 visible words) with the title `api: refuse unexpected symlinks in a repo artifact [sec:low]`. Result: blocking, 6 blocking points (GPT 6.3 Astra 3, Gemini 4 Neon 1, Claude Opus 5.5 2). All three critics confirmed both decisions put to them: the last paragraph keeps one limitation sentence and one untested item, and the public observation of openqa.qubes-os.org stays, worded as what the HEAD responses show. The title was not questioned. The code did not change (tree `e407fbde02ddf49a6655b1862e340c435581597d`).

The six blocking points are three faults. Two claims were written as observations although they are inferences (who controls the archive, what the production web server does). One clause said what the test did not request, which is no limit of the bug and clashed with the table. One word ("routine") had no evidence on the linked page. All three are fixed in the text and in the proof README. New evidence in the proof folder: `openqarun-count.log`.

## openai/gpt-6.3-astra

Blocking:

1. "the attacker needs no rights" and "So the author controls what the `publish:repo` archive contains" state an inference as an observation. **Fixed**, close to the proposed wording: "the attacker is the author of a PR on a repository the API accepts, and needs no write access to it. In the three projects I checked, GitLab builds a merge of the PR within seconds and takes the CI configuration from that merge commit. So I expect the author can change what the repo archive contains." The proof README makes the same distinction ("can be expected to control", "No pull request was opened to try it", and in its evidence section: "The log does not show a pull request that changes the archive, because none was opened.").
2. "I requested no file that holds a key or a password" contradicts the folds, which request `key.pub`. **Fixed by removing the clause** from the PR text (Neon blocking 1, Opus blocking 1). The proof README now says which files matter: `database.ini` on the instance holds no password, and `client.conf`, which holds the API key and has the same owner and mode, was not requested.
3. The production sentence drew a categorical conclusion from response headers. **Fixed**: "In the archive of an existing build, the Arch database is a symlink to a file beside it. On openqa.qubes-os.org, HEAD requests for both return the same length and ETag, so I think the web server there follows symlinks in a build." The observation is stated as one, and the conclusion is marked as mine and limited to symlinks in a build (W4). The conclusion stays because the other two critics asked to keep it: it is what the 403 from Apache makes a reader ask. The proof README says "probably" and adds that the log says nothing about a symlink that points out of a build.

Non-blocking:

1. Keep the title and `[sec:low]`; don't imply that a Qubes OS installation is affected. **Kept.** The limit now reads "Only files of the openQA server are affected."
2. Move the command name next to the opening and drop "routine". **Taken**: the first paragraph ends "That request is an `openQArun` comment, which 84 PRs opened in 2026 in the QubesOS organisation have." The number replaces "routine" (D4.1 asks how common the precondition is) and is on the linked page.
3. The two boundary sentences. **Partly taken**: "The boundary is the build directory that the web server publishes. Symlinks in a crafted archive can point outside it." The proposed single sentence drops the boundary, which D4.1 asks for and the mechanical check requires in the first lines; the effect itself is sentence 1.
4. "Only the openQA server is affected" is wider than what was observed. **Narrowed** to "Only files of the openQA server are affected." The uwsgi detail moved into the note of the first fold.
5. Table: "same files, modes and symlinks". **Fixed** another way, because directory modes are compared too: "The same files, modes and symlinks are published, without the empty `repo` directory that `main` leaves."
6. Staging, the bare-name rule and the shared helper were not on the linked page; drop "Both entry points share this code". **Both done**: the README section "Why `zipfile` again" now states them, and the sentence is gone from the PR text.
7. The sentence about a check after `unzip`. **Rewritten** as the observed fact: "Keeping `unzip` and checking the result is easy to get wrong. A walk misses a symlink below a directory that the archive stores with mode 0311."
8. The umask sentence, past tense for the observed check. **Taken**: "With the default umask 0022 the real archives kept their modes. An executable file stored as 0755 came out as 0644."
9. Keep the last paragraph as written. **Kept.**
10. Keep the four folds, the proof link and both trailer lines. **Kept.**

Choice (keep the limitation and the worker sentence; keep the observation as matching HEAD responses): **followed**, with the conclusion kept as a marked inference (see blocking 3).

## ai-gateway/gemini/gemini-4-neon

Blocking:

1. The clause "and I requested no file that holds a key or a password" clashes with the table (a `database.ini` of mode 0640 is served), names no host, and puts what the tester left out in place of the limit of the bug. **Fixed by removing the clause.** The facts went to the proof README (GPT blocking 2). The table keeps the mode of `database.ini`, which is the observation a maintainer needs to judge what a web server can read.

Non-blocking:

1. `publish:repo` is not on the linked page, and control was stated as observed. **Fixed**: "the repo archive", and "So I expect the author can change" (GPT blocking 1).
2. The production sentence: connect it and report the HEAD response. **Fixed** (GPT blocking 3).
3. Two pronouns with different antecedents ("beside it. It refuses"). **Fixed**: "The API refuses an archive with any other symlink."
4. "Both entry points share this code" was misplaced. **Dropped** (GPT non-blocking 6).
5. "also below directories" and the 0755 example. **Fixed**: the sentence is rewritten (GPT non-blocking 7), and the example says "An executable file stored as 0755". The README says that directories come out as 0755.
6. "Symlinks in the archive point outside it" without a modal, and the late "The request is". **Fixed**: "Symlinks in a crafted archive can point outside it", and the precondition is the second sentence of the text.
7. Long paragraphs, table punctuation, code spans, "500709b" without "commit". **Mostly taken**: the umask trade-off has its own paragraph; every table cell starts with the HTTP status as its own sentence; the first column is three noun phrases, and the second row names two paths instead of four; "Commit 500709b". The reproduction sentence stays the last sentence of the grounds paragraph, because D4.1 puts what was shown into the grounds and the mechanical check reads only the first two paragraphs (a first draft with its own paragraph failed `security-grounds: missing: what was shown`).
8. The S6 warning on the `Models used:` line. **Recorded** in the lane note; the line is unchanged.

Choice (keep both sentences of the last paragraph if the key clause goes; keep the public observation): **followed.**

## anthropic/claude-opus-5-5

Blocking:

1. The key and password clause is a second untested item. **Fixed by removing the clause** (Neon blocking 1). "Only files of the openQA server are affected." stays as the limit.
2. "routine" is not on the page the PR links. **Fixed with evidence**, as proposed: `openqarun-count.log` in the proof folder (GitHub search: an `openQArun` comment on 193 pull requests of the organisation, 84 of them opened in 2026, 6 in the last 30 days). The text gives the number instead of the word, next to the precondition.

Non-blocking:

1. "the kind" had nothing to refer to. **Taken**: "It re-creates only the symlinks that `repo-add` makes for Arch: a symlink whose target is the bare name of a regular file beside it."
2. The production sentence started in lowercase and was wider than the evidence. **Fixed** (GPT blocking 3): it starts with "On openqa.qubes-os.org", reports length and ETag, and concludes only "follows symlinks in a build".
3. The umask sentence read as a contradiction. **Fixed** (GPT non-blocking 8).
4. "Both entry points" was never introduced. **Dropped** instead; two critics asked for that, and the diff shows both call sites.
5. Order of the fix paragraph, and the check after `unzip` as an observed fact. **Taken**: unpack and publish, re-create the Arch symlinks, refuse the others, then why not `unzip`, then the umask in its own paragraph.
6. "Symlinks in the archive point outside it". **Fixed** (Neon non-blocking 6).
7. A maintainer may ask why the zip listing is not checked before running `unzip`. **No text change**, as advised. The answer, if asked: two parsers can read one archive differently, so a check with `zipfile` does not bind what `unzip` writes.
8. Length: move the uwsgi clause into the fold. **Taken.** Visible words: 548 before the round, 584 after. The cuts (the key clause, "routine", the shared-code sentence, the uwsgi clause) are smaller than what the blocking points added (the scope of the control claim, the count for the precondition, the HEAD observation as two sentences). Sizes are reference data; every sentence carries a fact from the fact list.

Choice (keep the worker sentence and the stand-in sentence; keep the observation worded to the HEAD log, in the cause paragraph): **followed.**

## Changes outside the visible text since the round started

- The folds: five code fences got the language `text`, and two rows of the function-check table are shorter. One cell held a run of 300 "a", which made the rendered table 3343 px wide; `table.py` now prints "aaaaaaaa..." for such a run. `result.jsonl` is unchanged.
- The proof README was laid out again for phones (two tables became lists, the command blocks are fenced) and updated with the points above. `render_md.py --check`: 0 errors, 0 warnings for the README and for the PR body.
- `style-check --kind pr-body`: 0 FAIL, 1 WARN (S6 on the `Models used:` line, the prescribed form).

Next: prose round 8 on the rebuilt `pr-body.md`.
