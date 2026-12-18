# Page 33, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "This page is here because split-ssh is opt-in.". The sentence tells the reader why a page with a `[sec:mid]` item sits in this folder.
1. Rejected: DELETE "They are still worth fixing.". The brief asks each page to say why it is still worth fixing.
2. Rejected: DELETE "One client qube can stop SSH for all the others, and the PDF converter can save an unencrypted file next to a PDF that the user asked to ...". The brief asks each page to say why the findings are still worth fixing, and this sentence gives the reasons.
3. Rejected: REPLACE "Tag of this audit". Every page of this folder that has a tag row labels it "Tag of this audit".
4. Rejected: DELETE "| Workaround | `ask` rules for `qubes.SshAgent`, and a separate vault per security domain |". Every page of this folder ends its status table with a Workaround row, so readers can compare pages at a glance.
5. Accepted: DELETE "This patch changes one behaviour: ".
6. Accepted: REPLACE "For that reason, only the filter was posted upstream, as [Upstream](#upstream) says.".
7. Rejected: REPLACE "SELinux denies the read check that `start-agent` makes on a key's option file.". The possessive on a script name reads worse than the relative clause.
8. Rejected: REPLACE "The pull request reports a live test of the revision on Qubes OS 4.3.2.". The cut isn't shorter, and "a live test of the revision" names the kind of evidence that follows.
9. Rejected: REPLACE "Three more bugs were reported on 12 December 2026 after testing the shipped and patched packages end to end:". The cut isn't shorter, and the subject first tells the reader that a list of bugs follows.
10. Accepted with a change: REPLACE "A PDF whose title contains `Pages:` fails with `invalid literal for int()`. This was reproduced live, and only the title field was tested.", applied as "A PDF with `Pages:` in its title fails with `invalid literal for int()`. This was reproduced live, and only the title field was tested.". The first sentence as proposed. The second keeps the old wording: "reproduced this only in the title field" would say that other fields were tested and not affected, but only the title field was tested.
11. Accepted with a change: REPLACE "The last command shows your `qubes.SshAgent` rules: an `allow` rule lets a client use the vault's agent without a prompt.", applied as "In the last command's output, an `allow` rule lets a client use the vault's agent without a prompt.". "an `allow` rule" instead of "`allow`", so the sentence names the policy line.
12. Accepted: REPLACE "The closest official Qubes bulletins concern similar split tools:".
13. Accepted: REPLACE "The proof index files it as Class A1 / Class A2.".
14. Rejected: REPLACE "On 12 December 2026 the page added the status of the newer reports.". The cut turns the sentence into a date label with a colon; the full sentence reads more easily.
15. Accepted: REPLACE "A build and test matrix verified the revised commits, with no second Gemini pass or Fable review.".

## Reader

The reader restated the lead. Answer 5: (a) The linked split-ssh patch is the older five-commit series for the shared agent, with `-P ""` and the filter, and it doesn't carry the option-file fix. The Fix section now says so and points to pull request #3 for the option files. (b) The lifetime limit: the live results in the body of qubes-app-linux-split-ssh#3 cover `-c`, `-h github.com` and a linked `-c` option file, not the lifetime limit; the option-file section now says so. (c) The `ask` rule: the Workarounds section now says that it only lets the user refuse a connection, and that on a Fedora vault an allowed connection can still use keys without their limits. (d) The Video Companion changes are in the fold of What goes wrong. Which released packages carry the merged PDF fix is not in the records (follow-up in SUMMARY.md).

## Other changes after this round

The three additions under answer 5. This is the third and last round for this page, and its result was clean.
