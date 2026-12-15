# Responses to council round 4 (issue, PR and commit message), EXP-U36-01-FABLE

Author of the texts and of the revised commit message: Claude Opus 5.5. The tree is unchanged: 38f107f496626a5c92541174a4bcc3f8f54e8b49. The commit head is now 539b9d4032a9e29577b427add086c0d3bd8581c2 because only the message changed.

Valid critiques: GPT 6.3 Astra and Gemini 4 Neon. Gemini 4 Carbon timed out after 900 s and returned nothing, so it isn't counted or credited. A first start of this round was stopped before any critic answered and then restarted, as NOTES.md records. Both critiques keep option A and `[sec:low]`, and neither asks for a code change.

`git diff --shortstat fb2b66d8` is the same before and after the round: 3 files changed, 39 insertions(+), 6 deletions(-).

## GPT 6.3 Astra

Blocking
1. The issue fold was an unmarked excerpt. Fixed. The fold now carries the complete stock log (351 lines) and opens with "The complete run", with a direct link to that log. The excerpt under Actual behavior is marked: it is introduced with "From the trace below, with `[...]` for left-out lines", and `[...]` stands where the policy lines were left out.
2. The explanation of the full-suite failures was incomplete. Fixed, and checked test by test. In both logs each of the 50 failing tests has one section, and its last exception gives the cause:
   - 37 can't find `mkfs.btrfs`, `mkfs.ext4` or `mkfs.xfs`.
   - 4 fail in `create-snapshot`, with "Failed to find an unused loop device" in the captured stderr.
   - 9 raise `FileExistsError` for `/var/tmp/test-reflink-units-on-btrfs` (6 tests) and `/var/tmp/test-varlibqubes` (3 tests).
   The fold says: "In both logs, 37 of them can't find a `mkfs` tool, 4 can't find an unused loop device, and 9 find a test directory that already exists." The proof README says the same.
3. The 81 s figure had no trace. Fixed. The journal excerpt is now in the proof folder (`logs/live/g3-journal.txt`). Its header gives the command and says it was read at 10:26:38Z through the ssh connection the run scripts used. The sentence in the PR fold and the README link to it.

Non-blocking
4. The openings didn't say which changes alter the tags. Fixed: "as soon as an administrator switches it to or from a Whonix or Kicksecure template".
5. "The new policy would apply anyway" mixed up the rules with when they apply. Fixed: "The qube is meant to get that access at its next start, when it runs the new template."
6. The regression inventory belonged in the fold. Fixed. It moved into the intro of the "After" fold (A5 and B5, D, E, F). Two items stay visible: the `gui-events-max-delay` change and the scope of the Kicksecure test ("The Kicksecure case used a Debian template with the `kicksecure` feature set.").
7. Commit wording. Fixed: "The Whonix and Kicksecure extensions then set the tags of the qube according to the new template at once". This changes the message only.
8 to 10. Structure, complete live folds, code and trailers. Kept as recommended.

## Gemini 4 Neon

Blocking
1. The issue fold was an unmarked excerpt. Fixed as in GPT 1.

Non-blocking
2. The issue fold intro broke W11 and S11. Fixed. Each section now gets its own sentence, with no parentheticals, and no sentence has more than two code spans. The policy result is stated in words: "In A, opening URLs and files in `personal` evaluates to `ask`. With the `anon-vm` tag, the Whonix policy denies both".
3. The "After" fold was ambiguous and its 81 s had no source. Fixed: "Section G changes the template of the halted disposable template, so the new code returns at once for that change." The 81 s links to the journal (GPT 3).
4. The CI log paths carry another commit hash. Fixed with a sentence in the fold intro: "The logs of the fix are in `fix-02e01cde`, the commit that was tested, which has the same tree as this one." I didn't rename the directory, so its name still says which commit ran.
5. The label of the fourth unit run had three code spans. Fixed: "This commit with its two changed code files taken from `main`".
6. Minor wording.
   - The commit message is fixed as in GPT 7.
   - "its template changed to Fedora" is now "it was switched to a Fedora template", in both texts and the README.
   - The change-and-back sentence already has the change as its subject: "A change to a Whonix-Workstation template and back also no longer leaves the `gui-events-max-delay` feature on a running qube."
7. Per-file links for the three live folds. Fixed: each one opens with "The complete run ([log](...))".

## Checks after the round

- `issue.md` and `pr.md` (`--sec`): 0 FAIL. The one WARN in each is S6 on the required one-line `Models used:` disclosure.
- `commit-msg.txt`: 0 FAIL, 0 WARN.
- `--kind shape`: 0 FAIL, 1 WARN (31 changed non-test lines), tree 38f107f4.
- The PR body is 62,709 characters, about 64,700 once the issue number and links are filled in.
- Every link into the proof folder points at a file that exists.
