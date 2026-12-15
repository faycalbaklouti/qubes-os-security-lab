# Responses to council round 3 (prose), item FINDINGS-EXP-U46

Author of the revisions and of these answers: Claude Opus 5.5.

## GPT 6.3 Astra

Blocking:

1. "They control the content of the repo archive" is an inference stated as a fact (W4, T7).
   Fixed. `who-controls-the-archive.log` shows the configuration (no custom CI path, a bot merge commit on an
   unprotected `pr-<number>` branch, the first pipeline within seconds), and no run changed an archive through a
   pull request. The grounds paragraph now reads: "the author of a pull request can make the openQA trigger API
   move files ... or publish symlinks to them, if they control the repo archive. ... They can probably control the
   repo archive that the CI pipeline of the pull request produces. In the three repositories checked, GitLab builds
   a pull request with the CI configuration that the pull request itself brings. No run tested that step." That
   matches PR #70 ("if they control the repo archive", "So I expect") and the "What limits it" bullet.

2. The `git status` check fails as root on a checkout that `geekotest` owns (T7).
   Fixed, and tested. The test instance had `git config --system --add safe.directory "*"`
   (`openqa-stack/scripts/host-run.sh` line 24). On this host with git 2.43 I made a checkout owned by another
   user: as root `git -C ... status --short --untracked-files=no` stopped with `fatal: detected dubious ownership`
   (exit 128), and `runuser -u <owner> -- git -C ... status ...` printed ` D api/gitlab_api.py` (exit 0). The third
   check now runs git as the owner of the checkout and says why, and the last paragraph of "Verify the fix" says
   where the command came from and where this form was run.

3. "The check under 'Verify the fix' does prove it" claims more than the check shows (T7).
   Fixed: "The function check under "Verify the fix" tests the unpack code in the file. It doesn't test the running
   service, which loads the file when it starts."

4. "This holds only where `USER_ALLOWLIST` is set": an empty value is set too (W4, T7).
   Fixed: "This holds only where `USER_ALLOWLIST` has a value, which is not the default." Case 2 of the stand-in log
   and `gitlab_api.py` line 416 back it.

Non-blocking:

- Operator action before the grounds (T1): rejected. The brief for these pages prescribes the order ("the four
  security grounds first, then impact in plain words, the 'Am I affected?' check, ..."), and D4.1 puts the grounds
  first in a `sec` item. The action paragraph follows the grounds paragraph directly.
- Bound the revision range (W4, T7): kept as it is. `git blame -s 75ca7bdb -- api/gitlab_api.py` gives `500709be`
  for both `unzip` calls and `c0e18589` (2021) and `acb2cd8b` (2022) for the two rename loops, both older than
  `500709b`. So every later revision has the bug in the same lines. The row already says "Run at `75ca7bdbab52`
  ... The older revisions were not run", which keeps the tested revision apart from the range.
- "no file that holds a key or a password" while `key.pub` was requested: fixed, "no file that holds a private key
  or a password".
- The stand-in sentence (S2, S6): fixed, "There the command printed nothing when the line was commented out or the
  file was missing, and a changed file showed only after a restart."
- "turned each of the three effects into an HTTP 500": fixed. `main` already answered 500 for the broken archive
  (`before-main.log` line 148). Now: "the patched API answered HTTP 500 to each crafted archive. It moved and
  published nothing, left no build directory behind and scheduled no job." `after-fix.log` lines 79 to 140 show
  that for all five crafted archives.
- Audit page, point first (T1, T6): fixed, "This audit found no way in which one job of qubes-builderv2 can change
  what a later, different job trusts."
- Chroot cache reuse: fixed. `chroot_rpm`, `chroot_deb` and `chroot_archlinux` compare the package list and the
  `install-packages` flag; `chroot_windows` reuses any existing record and creates no chroot. The bullet names the
  three plugins and says that the Windows plugin creates no chroot.
- "The repository holds only packages that the same builder built": replaced by what the code shows. In the
  plugins, `build_rpm`, `build_deb`, `build_archlinux` and `build_windows` provision the local repository, and
  `sign_rpm` and `sign_deb` re-provision it; `template`, `installer` and `publish_rpm` only copy it into a cage or
  read it. The bullet says "Only the build and sign stages of the same builder write packages into it."
- The `scp` exit status (S4, T7): fixed, "so the builder would not notice a failed copy. No failed copy was tried."
- Earlier-runs README, agent of the move (S3): fixed, "With a symlinked `repo`, the API moved the files ...".
- Stand-in README, the text as subject (T6): fixed, "I ran that command in seven cases on a stand-in ...".
- List-deps README, six of seven names: fixed, "gave the same answers for the six names it checked".
- Copy-out README, "It did not hold" (W7): fixed, "The lead did not hold."
- Absolute-path README (W2, S6): fixed, "the fetch stage then uses such a name as a path on the host" and "The
  checks show how the builder resolves those names."
- Evidence placement and the round-2 credits: kept as Astra asks. The stand-in page gets the reviewers of its text
  from this round's record.

## Critic in the Anthropic slot (configured Claude Fable 5.2, answered by Claude Opus 5.5)

The council summary records `actual: claude-opus-5-5` for this slot. Claude Opus 5.5 also wrote the corrections
that this round judged, so this critique is not independent of the author. GPT 6.3 Astra and Gemini 4 Neon were.
SUMMARY.md says so.

Blocking:

1. The grounds paragraph states control of the archive as a fact: same as Astra blocking 1, fixed there.
2. "The check under 'Verify the fix' does prove it": same as Astra blocking 3, fixed there. The suggested comparison
   of `ExecMainStartTimestamp` with the time of `gitlab_api.py` was not added: the text now says that the service
   loads the file when it starts, the workaround restarts it, and that comparison was not run anywhere.

Non-blocking:

- Judge the exact text in the next round: done. Round 4 judges `docs-prose.patch` rebuilt from the tracker clone,
  and only that tree goes into `docs.patch`.
- `key.pub`: fixed (Astra).
- Step names in the credit line: fixed. The advisory now says "verification by Gemini 4 Neon, independent review by
  Claude Opus 5.5, patch and its verification runs by Claude Fable 5.2" and "Claude Fable 5.2 declined the
  verification of the finding after reading the files", as the model record of the patch lane names the steps.
- "Run at" without a subject: fixed, "Tested at `75ca7bdbab52` ... The older revisions were not tested."
- The error case of the allow-list check: fixed, "An error about `/proc/0/environ` means that no unit named
  `gitlab-api` is running."
- "Run the check as root" before `runuser -u nobody`: fixed, "Start the check as root. `runuser` then runs it as
  the user `nobody`."
- The build name in the example listing: fixed, "The build name comes from the test instance, so it differs on a
  server".
- The Apache paragraph had no speech act: fixed, it opens with "Don't rely on a web server that doesn't follow
  symlinks."
- "#274 fixes the gap" without naming the gap: fixed from the text of #274: "Copy-out itself has one known gap,
  which #274 fixes: a compromised disposable of one component can write into the directories of other
  components." The section now starts "No new security issue was found on the paths below", so that the bullet
  doesn't contradict it.
- "came without a demonstrated security impact": fixed, "have no demonstrated security impact".
- "written and tested again", "written again": fixed, "written from scratch and tested in its own runs" and
  "written from scratch and is smaller".
- PR #70 gives the precondition as an allow-listed user: out of scope for this patch. It is our own posted PR, and
  this lane may not queue a body edit for a non-reply item. SUMMARY.md hands it to the orchestrator with the
  evidence (`gitlab_api.py` lines 40, 149-154 and 416-419, and the advisory's allow-list check).
- The rest checks out against the raw files: no change.

## Gemini 4 Neon

No blocking points.

- The stand-in table clipped at 390 px, case 5, the exit status and the row forms: fixed. The table is a numbered
  list, one sentence before it says that the number is the exit status of `grep`, case 5 says "A file with a value
  appears while the unit runs, and the unit is not restarted", case 7 names the shell error, and all seven items
  start with a clause in the present tense. The phone render was checked again.
- Stand-in page, S2, T6 and S4: fixed. The page opens with "[Advisory 75][adv] reads the allow-list ...", the
  second sentence is "I ran that command in seven cases on a stand-in", and "The value shows only after the unit
  starts with the line in place".
- The inference in the grounds paragraph: fixed (Astra blocking 1).
- The heavy subject in the allow-list note: fixed (Astra).
- The six names of `verification-check.log`: fixed (Astra).
- Credits and handoff: the stand-in page now names GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 as reviewers
  of its text, the critics of this round. No new model reviewed the other six pages in this round, so their
  reviewer lists stay. Number 75 is checked again at delivery, and SUMMARY.md carries the warning answers, the
  index rows, the WORKAROUNDS entry and the row of patch `03`.

## Size

Between the round-3 input and the round-4 input the seven pages changed by 82 insertions and 77 deletions, from
875 to 880 lines (`git diff --no-index --shortstat`). The five added lines are the git ownership note and the
sentence that marks the archive control as an inference; the stand-in table became a list of the same length.
The whole patch has 35 files and 2130 inserted lines.
