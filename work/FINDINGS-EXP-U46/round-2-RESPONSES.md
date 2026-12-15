# Responses to council round 2 (prose), item FINDINGS-EXP-U46

Critics: Claude Opus 5.5 (2 blocking), Gemini 4 Carbon (4 blocking), Gemini 4 Neon (0 blocking, ready after the
non-blocking changes). GPT 6.3 Astra returned no answer, so this round has no points from it.

Who changed what: Claude Fable 5.2 began the revisions on 14 December, until its session stopped; Claude Fable 5.1
made most of them on 15 December and wrote the stand-in page; Claude Opus 5.5 checked every change against the code
and the logs, made the corrections listed at the end, and wrote these answers. Round 3 therefore names Claude Opus
5.5 as author.

Size: the six pages that round 2 judged changed by 89 insertions and 71 deletions (798 lines before, 816 after),
measured with `git diff --no-index --shortstat` between the round-2 input and the current pages. The growth is the
allow-list check (the old one-line `grep` became a command, its result and the stand-in note), the pull request
row, and the `500709b` sentence. One page was added: `proofs/QubesOS__openqa-tests-qubesos__user-allowlist-check/README.md`
(57 lines), which the new check links.

## Blocking points

1. The allow-list check can report "protected" when the service accepts any user (Opus 1, Carbon 1, Neon NB 1).
   Fixed in the advisory. The first check now reads `USER_ALLOWLIST` from the environment of the running service:
   `tr '\0' '\n' < /proc/$(systemctl show -p MainPID --value gitlab-api)/environ | grep '^USER_ALLOWLIST='`. It
   uses the main PID of the unit instead of `pgrep`, because the unit starts uwsgi as its main process
   (`ExecStart=/usr/sbin/uwsgi --ini gitlab-api.ini`) and another uwsgi service may run on the same host. The text
   says that no output, or nothing after `=`, means any GitHub user is accepted, that the code enforces the list
   only when it has a value (`gitlab_api.py` lines 40, 149-154, 416-419), and what the error for a stopped service
   looks like. The command was tried on a transient systemd unit that loads an optional environment file the way
   the unit of the API does: a commented-out line, a missing file and an unloaded change print nothing, an empty
   value prints `USER_ALLOWLIST=`, and a changed file shows only after a restart. That run is its own proof folder,
   which the advisory links and which says it is a stand-in and not an openQA server. Workaround step 1 now ends
   with "Then restart the service and run the first check again."

2. The audit page links a row that contradicts the advisory (Opus 2, Carbon NB 3).
   Fixed. After the bullet the page says: "The row there says that only allow-listed members can trigger the
   handler. This holds only where `USER_ALLOWLIST` is set, which is not the default." The brief allows new files
   only, so the row itself stays; SUMMARY.md lists it for the documentation lanes
   (`patches/verified/final-completion-20261212/README.md`, the row of patch `03`).

3. Model credits disagree with the records, and four pages miss the reviewers of their text (Carbon 2, Neon NB 5).
   Fixed. The advisory now says "verification by Gemini 4 Neon and Claude Opus 5.5, patch and the runs in the proof
   folder by Claude Fable 5.2" and ends with "Claude Fable 5.2 declined the separate verification step after
   reading the files." Every page that rounds 1 and 2 judged now names the reviewers of its text from the council
   records: Claude Opus 5.5, GPT 6.3 Astra (round 1), Gemini 4 Neon and Gemini 4 Carbon (round 2). While checking
   these lines against the model record of the patch lane, I found one more error and corrected it: the patch was
   reviewed by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon (patch rounds 2, 3 and 6, shape round 4); Gemini 4
   Carbon reviewed only the text of the pull request. The advisory and the audit page now keep the two lists apart.
   The stand-in page was written after round 2, so it names no reviewer of its text yet; its line gets the critics
   of round 3 from that round's record.

4. The audit-runs README counts two renamed logs; `build_proofs.py` renamed three (Carbon 3, Neon NB 4).
   Fixed: "three logs were renamed: two of the harness and the one of the openQA run."

5. The table "These statements of the first pass changed" holds rows from later passes, and row 3 is a noun
   phrase (Carbon 4, Neon NB 3).
   Fixed. The lead-in is "These earlier statements and fixes changed:", the heading is "Earlier statement or fix",
   and row 3 reads "The second fix, with `zipfile` and a staging directory, is the one to send".

## Non-blocking points

Claude Opus 5.5:
- Affected version as a range: done. "Every revision of the trigger API in openqa-tests-qubesos since `500709b`
  (June 2024). Run at `75ca7bdbab52` ... The older revisions were not run." `git blame` at `75ca7bdb` gives
  `500709be` for both `unzip` calls, so no later commit changed them, and the Impact section says so.
- Verification credit that read as a contradiction: done (see blocking point 3).
- "Not sent" three times: the fix is now pull request QubesOS/openqa-tests-qubesos#70, so the Upstream row names it
  and the Fix state ends with "Two earlier fixes were dropped before the pull request".
- The size limit is a gap, not an untested step: moved to Fix state ("Like `main`, the patched code sets no limit on
  the size of what an archive unpacks to").
- Row label: now "Verified fix", as in advisory 63.
- Symlink listing: "which `repo-add` creates in builds that carry Arch packages".
- W7 and S3 in the grounds paragraph: "move files of the openQA server" and "It happens when someone requests a test
  run for that pull request."
- S6 in the grounds paragraph: split into two sentences.
- W7 in the classification row: "Whether openqa.qubes-os.org sets the allow-list is not known."
- S2 in "What limits it": "Only public facts about three of the twelve repositories back the claim that the author
  controls the archive."
- S2 in the workaround: "Apache didn't follow symlinks in the test, so it kept the targets unreadable."
- S9 on the audit page: "#274 fixes the gap in copy-out itself."
- T7 on the audit page: "The repository holds only packages that the same builder built."
- W11 on the file lists of the audit-runs README: kept as a file index; SUMMARY.md answers the warning.
- Style-check notes: recorded in SUMMARY.md (S6 on the prescribed `Models used:` lines, the list-deps lead).
- Choice: option (c) stays. The folder of the fix was published with PR #70 since then (tracker commit 4c136ed6),
  so the patch carries no copy and the pages link the published folder.

Gemini 4 Carbon:
- Affected range, the "Verified fix" label and the repeated not-sent phrase: done (see Opus).
- Arch symlink frequency: done (see Opus).
- Patch `03` cross-reference: done (blocking point 2).
- Unsourced design intent on the local repository: done (see Opus).
- W12 possessives: the titles and the findings table say "the repo archive of a pull request", and the audit-runs
  title says "earlier runs of the audit". W11 on the file lists: the list-deps item now says "a control file that
  names a dependency with a qualifier"; the other items are a file index, answered in SUMMARY.md.
- W7, T2 and T3: the grounds paragraph names the person who requests a run and the pull request instead of "its";
  the opening paragraph of the audit page varies its subjects ("It covered", "No such path turned up", "One security
  issue was demonstrated", "Two hardening issues ... came").
- S2, S4 and S6: the heavy subjects in the advisory and in the audit-runs README were rewritten, the colon-joined
  sentence was split, and the mixed-tense `unzip` sentence became two ("If `unzip` stops ... the build directory
  stays. In the test nginx served the target of such a symlink."). S6 on the prescribed `Models used:` lines is
  answered in SUMMARY.md.
- Structural decisions: kept. SUMMARY.md has the index rows and the WORKAROUNDS entry with the new allow-list check.
- Choice: option (c), as above.

Gemini 4 Neon:
- The edge cases of the allow-list check: done (blocking point 1).
- Tense and pronoun: done (see Carbon).
- Table parallelism and the opening subjects: done (blocking point 5 and Carbon).
- Renamed-log count: done (blocking point 4).
- Review credits: done (blocking point 3).
- Re-check number 75 at delivery: done on 15 December. Folder 02 of the tracker at `14dd354b` ends at 65, and the
  working trees of the other findings lanes hold 66, 67, 68 and 76.

## Changes no critic asked for (made before round 3)

- The grounds paragraph said that a deployment "can limit who may write that comment". Anyone can comment on
  GitHub; the API decides whose comment it acts on. It now says "A deployment can limit whose comment the API acts
  on".
- The audit page said of the openQA finding "Then it ran on a real openQA instance". It now says "Two later runs
  reproduced it on a real openQA instance in a container: one behind Apache, and one with the API started as its
  unit file starts it, behind Apache and nginx."
- The patch reviewers on the advisory and the audit page (blocking point 3).
- The stand-in page no longer names reviewers of its text (blocking point 3).
