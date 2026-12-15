# Responses to council round 1 (prose), item FINDINGS-EXP-U46

Author: Claude Fable 5.2. Critics: GPT 6.3 Astra (10 blocking), Gemini 4 Neon (7 blocking), Claude Opus 5.5
(5 blocking). All three chose option (c) for the proof folder; that stays. Every point is answered below. The
revised pages are in `/srv/lanes/FINDINGS-EXP-U46/tracker`, and round 2 judges exactly that text.

## Blocking points

1. The precondition contradicts the code: `user_allowlist` is empty by default (GPT 1, Opus 1).
   Fixed. The advisory now states one precondition everywhere: an `openQArun` comment, which a deployment can
   limit and which the code accepts from any GitHub user by default. "A maintainer has to comment" is gone from
   the classification row. The first check under "Am I affected?" is the allow-list, and the first workaround
   step is to set it. The classification row writes out why LOW stands: only test infrastructure, no real
   secret read, and the production setting is not known. The audit page has the same fact under the trigger
   API. Opus and GPT both judged LOW defensible with the reason written out; that is the second-family
   judgement on the priority, and SUMMARY.md records it for the orchestrator.

2. "Nothing was sent to openqa.qubes-os.org" is false (GPT 3, Opus 2).
   Fixed. The advisory now says that the only requests were public reads (the job list and the response headers
   of four files in each of two builds) and that no request went to the trigger API. The inference is worded as
   one: the server "probably follows symlinks inside a build". The audit page says the same under "Not
   assessed". The audit-runs README now says only that its two runs sent nothing there.

3. `0` from `grep` does not prove the fix, and the symlink listing over-claims (GPT 2, Gemini 7 third part).
   Fixed. The `grep` result is described for the two checked revisions, with the note that versions from before
   June 2024 print `0` too, and the function check is named as the one that proves the fix. The listing now
   says "the six real archives that were checked hold no other symlink" and "look into any other line". The
   workaround says that the patch does not put moved files back or remove published symlinks. A second trace
   check was added from the logs (`git status` on the checkout, with its verbatim output).

4. "Apache refused every symlink" and "no file with a key or a password was read in any run" (GPT 4, Gemini 3).
   Fixed. The audit page says that Apache refused the database symlink in the second pass, that Apache served
   the moved test `client.conf` with a made-up key, that a harness run read a made-up key too, and that no real
   credential was read in any run. The advisory makes the same distinction. The audit-runs README says that the
   log records requests for one of the two links.

5. "A fix should only tighten the first character" is wrong: the URL starts with a letter (GPT 5, Gemini 5).
   Fixed in the audit page and in the list-deps README. Both now say that the tried patch stops the URL only
   because it removes the colon, and that a replacement has to tell a Debian qualifier from a URL and from an
   option-like name. No rule is prescribed. "The project's tests pass" became "all 51 tests of
   `tests/test_cli_list_deps.py` passed".

6. "Checked and found clean" over-claims (GPT 6).
   Fixed. The section is now "Other paths read in the code", with the sentence that no security issue was found
   there. The items were rewritten from the code: job order (a job runs after the jobs it depends on, earlier
   stage first among ready jobs), the build skip (hash comparison; the hash leaves out `.git` and what
   `.gitignore` matches), the fetch check (default mode, and what `builder.yml` can lower or skip), forced
   downloads. "Safe only because component cages cannot write it" is removed. In its place is a checked fact:
   among the stage plugins only the `init-cache` ones copy out into `cache/chroot/`
   (`grep -rn cache_dir qubesbuilder/plugins`).

7. The `openQArun` value checks are not general (GPT 7, Gemini 6).
   Fixed. The bullet now separates the two paths: without a label four values are checked against patterns;
   with a label only the label is checked and up to 14 allow-listed variables go to a pipeline on `main`.

8. The stated prerequisites are incomplete (GPT 8).
   Fixed, and tested as asked. In a fresh virtual environment the scripts needed `click`, `PyYAML`, `pathspec`,
   `packaging` and `python-dateutil`. With only those five, all four scripts give the logged output. Both
   READMEs now show the `pip install` line and say where it was tested.

9. The audit-runs README mixes the copied unpack snippet with the entry-point drivers, and claims a reverted
   pass for `run_test-run.log` (GPT 9, Gemini 4).
   Fixed. Section 1 now describes the two kinds of harness separately, says that `CASE A` and `CASE B` come
   from the copied lines, and gives the passes of each driver log. The Files list has one line per pair.

10. Number 68, a container host name in two logs, and two files missing from the build script (GPT 10,
    Opus 4, Gemini NB 5).
    Fixed. The advisory is `75-LOW-...`; the patch, FILES.txt and all links name 75. The host name of the test
    container is replaced by `container` in the three logs that carried one, and each README says so. The
    build script now includes the two Debian qualifier files, keeps the READMEs and can be run again.

11. Model lines don't match the records (Gemini 2, Opus 3).
    Fixed. The advisory lists the reviewers of the shipped patch as the reused README does. Verification lines
    no longer suggest that Claude Fable 5.2 verified in the verification lane: they say that it declined that
    step, and they name my re-runs as re-runs. On the advisory the verification step names what each model
    did (Gemini 4 Neon the first openQA run, Claude Opus 5.5 its own function check, Claude Fable 5.2 the runs
    in the proof folder). The audit-runs README and the list-deps README name who wrote the patches they ship;
    for the first fix and the list-deps patch the record names three models and not which one, and the line
    says that.

12. The advisory's commands do not work as written (Gemini 7).
    Fixed. The workaround says where to save the patch, applies it as the owner of the checkout and restarts as
    root. The verify step says where to copy `function-check/`, which Python to use, what goes to the file and
    what to the terminal. I ran the patch command and the check in exactly this form (file under `/tmp`,
    another owner, `python3.12`, `runuser`), and the page says what was and was not run.

13. An internal ID in the path `docs/audits/exp-u46-2026-12-14.md` (Gemini 1, Opus 5).
    Rejected. The path is not my choice: the brief for this work prescribes it word for word ("go on one audit
    notes page, docs/audits/exp-u46-2026-12-14.md"), every parallel lane uses the same scheme
    (`docs/audits/exp-u41-2026-12-14.md`, `exp-u42-...`, `exp-u43-...` are in their trees), and the
    documentation lanes add the index links by that name. An explicit instruction outranks a style rule here.
    Evidence: `/srv/lanes/FINDINGS-EXP-U46/BRIEF-EXCERPT.md`. The text of the page does not use the ID.
    SUMMARY.md tells the orchestrator that two critics object and lists the three places to change if the
    scheme is changed for all lanes.

## Non-blocking points

GPT 6.3 Astra:
- Lead with the effect: done. The grounds paragraph opens with what the author of a pull request can do, then
  control, boundary, precondition and what was shown.
- "Only operators need to act" before the details: done, second paragraph.
- Name the service as actor; fewer repeated archive layouts: done. "Fix state" no longer repeats the archives.
- 53 against 59 archives; the check exercises the helper, not the service: done.
- Workaround details: done (see 12).
- "The builder held up" and "the later result stands": both replaced.
- Narrower wording on what the builder checks show: done in the audit page and the absolute-paths README.
- Copy-out README lead: rewritten. The validator on the receiving side and the refusal by the stock sender are
  kept apart.
- List-deps README lead: taken as proposed. The style checker warns that the first sentence names code; the
  command name is what a user types, so the warning is answered in SUMMARY.md.
- Audit-runs README lead: taken as proposed.
- Model credits: updated after each round from the council records.
- Index and workaround links: SUMMARY.md has ready rows and the WORKAROUNDS entry for the documentation lanes,
  because the brief forbids editing index pages here.

Claude Opus 5.5:
- Where the files come from: done (see 12), with saved paths instead of a URL that does not exist before
  publication.
- History of the dropped fixes in "Fix state": cut to one sentence with a link.
- The "10 to 16 seconds" bullet: dropped from the advisory.
- Clausal subject, "One public fact is", ambiguous "it" twice, "This is about the server": all rewritten.
- First grounds sentence too long: split.
- Context for `500709b`: added from its commit message ("zipfile module doesn't support symlinks").
- Findings row 4 reads as fact: now starts with "Lead:".
- Bugs listed under "clean": heading changed, and the shell item says why it was not counted.
- "It is not repeated here": removed.
- Three lines for the patched file include the benign archive: corrected.
- No warning on the second fix: added.
- Rows that restate later sections: the finding-2 row is removed from the table.

Gemini 4 Neon:
- The 403 of the second nginx setup for `database.ini`: added.
- Relative targets with `..`: added to the listing advice.
- The assertion message ends with the file name: said.
- Finding 3 fix note: key and checksum files apart from `git-basename`: done.
- Who runs each command: said (root, the owner of the checkout, `nobody`).
- W11, W12, S2, S3, S6, W7, W10: the listed sentences were rewritten. Possessives on programs and files are
  gone; "our fix" became "pull request #274, which this audit project opened". Remaining style-check warnings
  are file lists, the prescribed `Models used:` line and the paths that are the content of a test archive;
  SUMMARY.md answers each.
