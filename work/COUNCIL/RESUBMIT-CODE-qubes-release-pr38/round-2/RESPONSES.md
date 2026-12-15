# Round 2 (patch): responses

Author: anthropic/claude-opus-5-5. Only GPT 6.3 Astra ran (see SUMMARY.md). Reviewed commit 71baea6 (tree 69a15574, `1 file changed, 12 insertions(+), 3 deletions(-)`). After this round: commit a305edc (tree 6b412a72, `1 file changed, 14 insertions(+), 3 deletions(-)`); the two added lines are the layout change of NB2, no new branch.

## GPT 6.3 Astra

B1. `gpg-pubkey-6d5c71b3-64108638` is added without being accounted for, and its identity and removal aren't shown. **Accepted, fixed in the records; the key stays.** DECISION.md now has a section "The R4.2 community templates key", and PLAN.md's decision records it. Identity: `key-ids.txt` maps the file `RPM-GPG-KEY-qubes-4.2-templates-community` of `release4.2` (blob e9ee469) to `gpg-pubkey-6d5c71b3-64108638`, "Qubes OS Release 4.2 Community Templates Signing Key". Why upgraded installs can have it: `release4.2` ships that file in `/etc/pki/rpm-gpg`, and the installer's `50-qubes.ks` on `release4.2` runs the same glob import. Nothing in R4.3 uses it; qvm-template has its own key files. The list already removes the R3 and R4 community templates keys (`0c8231bf`, `4022e393`; same file), and 87599ca added the R4.2 release keys but not this one. Removal shown: container arm `r43-revision` imports it with the other R4.2-era keys and removes it. Not shown: a real system upgraded from R4.2; that limitation is in the proof README and FACTS.md.

B2. The verification doesn't show that the deferred command works in the shipped package. **Accepted; the evidence now exists and goes to round 3.** (1) CI's `r4.3:build:host-fc41` job for both branches of the current tree, file lists and scriptlets compared with stock, and CI's install job (`compare-builds.log`, `install-job.log`). (2) Container arms that run the built scriptlets in timer order, with the real `qubes-repo-devel` 4.3.9-1 installed between scheduling and execution (`scriptlet-arms.log`). (3) A live run in a Qubes OS 4.3.2 dom0 with the real 5-minute timers: before, after, race and reverted on tree 69a15574 (`live-e2e.log`, `live-e2e-units.log`). The live run of the current tree 6b412a72 waits for the lab lock; its scriptlet differs from the one in (3) only in the whitespace of the `sh -c` string (`compare-builds.log`).

NB1. Keep the cleanup in `%posttrans`, preserve `%install`, `%files` and `import_keys`. **Accepted** (already so).

NB2. Positional `sh -c` form over several lines. **Partly accepted.** The command is now laid out over three lines, in the double-quoted form with backslash-newline continuations that the key scriptlets of qubes-meta-packages use (`qubes-repo-contrib` and `qubes-repo-devel` `%posttrans`). A backslash-newline inside double quotes is a line continuation, so the string that `sh -c` gets has the same words as before (`scratch/wrapcheck.sh` in the lane). The positional form is rejected for the reason of round 1: the nearest maintainer idiom is the double-quoted string with `\$` escapes, and Gemini 4 Neon (round 1, NB1) asked to keep it.

NB3. Keep one timer, one import; keep `9f30ddd4` with evidence. **Accepted.** `key-ids.txt` maps `RPM-GPG-KEY-qubes-devel-templates-community` of `main` to `gpg-pubkey-9f30ddd4-6a884ae5`; the container arm `main-revision` removes it.

NB4. Put the release distinction first in the body. **Rejected.** The body states the cause first, as this repository's commit bodies do (1d1a67f, b2387d6), and the release distinction is already in its first sentence.

NB5. Limit the acceptance claim. **Accepted.** The body now says "dom0 checks update packages against every key in rpmdb, but a default install needs neither of them", which is what `qubes-receive-updates` does (`rpmkeys -K` against the RPM database).

NB6. Name the removed community templates keys by release. **Accepted.** "Remove the R4.2, R4.3 and devel community templates keys on update."

NB7. The two exceptions are alternatives. **Accepted.** "Remove the devel host key too, unless this is the devel release or qubes-repo-devel is installed when the removal runs."

NB8. Keep the bare issue reference, one commit, identity, sign at submission. **Accepted** (already so).
