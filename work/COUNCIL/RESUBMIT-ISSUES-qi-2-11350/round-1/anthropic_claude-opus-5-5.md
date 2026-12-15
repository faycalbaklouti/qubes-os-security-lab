BLOCKING: none

NON-BLOCKING:
- The cause is gone, but the comments refer to it. Antiz96 (Arch Linux maintainer) confirms that "f077e5e introduces a regression" and says this "is what this report is actually pointing out". marmarek wrote "(if correct) this definitely want fixing". The new body never names f077e5e, so the one confirming comment on the thread no longer matches anything in the body. D3.7 allows one cause pointer with a permalink, and PLAN decision 5 allows one clause. | Add this to Additional information: "The key gets into the image through a regression in [f077e5e](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), which an Arch Linux maintainer confirmed below."
- "which is the same in every installation" overstates the claim (T7). Each build has its own key: PR #712 matches 8 published fingerprints, and the proof README gives the R4.3 key as `3FF9 ... 71BA`. | Replace with: "which is the same in every installation of that build".
- The precondition doesn't say how common it is (D4.1: "default install or opt-in"). The old body named the R4.3 build's repository (`templates-community-testing`), and that tells a maintainer how many users can be affected. | Replace with: "Only systems that installed the opt-in community Arch Linux template (R4.3 build from `templates-community-testing`), or a clone or standalone made from it, are affected." Check the repository name against the current repo metadata first.
- "can compromise the template and every qube based on it" uses "can" for something that wasn't run (D4.3: "can" only for what was shown). The next paragraph does say "I didn't run an attack from a mirror", and the wording matches PRs #83 and #712, so the shared grounds should stay consistent. | Keep the sentence as it is, because the issue and its PRs share the same grounds. If the grounds are ever reworded, change it in all three at once.
- "I installed and booted only this build" leaves the reader asking about other builds. PR #712 says the R4.2, R4.3 and devel builds all hold a key, and the proof README says the other builds were checked only from their unpacked images (D3.7 asks for affected releases). | Replace with: "Other published builds (R4.2, devel) also hold a key. I checked those only from their unpacked images, and I installed and booted only the R4.3 build."
- In "pacman refused the same test package", the log shows that pacman stopped earlier, at the repository database (`database 'tr2a' is not valid`, rc=1). The regression result, which shows whether the workaround breaks normal updates, was also dropped (T7). | Replace with: "After a restart, step 2 printed nothing, pacman refused the test repository signed with the copied key, and an official Arch package signature still verified."
- "the RAM file system that is mounted over this directory" and "The README that the build puts into this directory" have no near antecedent for "this directory" (W7). | Write "over `private-keys-v1.d`" in the Steps note, and "The README that the build puts into `private-keys-v1.d`" in Expected.
- "It shows the test repository, its packages and its files under the name `test`, where the log has another name." is a long sentence with a vague ending (S6, W8). | Replace with: "In the excerpt, the test repository and its packages are named `test`. The log uses a lab name."
- "Fixes: QubesOS/qubes-builder-archlinux#83 ..." reads oddly in an issue, because an issue doesn't fix a PR. | Write "QubesOS/qubes-builder-archlinux#83 keeps the key out of new template builds. QubesOS/qubes-core-agent-linux#712 removes it from installed templates when `qubes-vm-core` is upgraded."
- The visible text proves only that the key is on disk. The security claim, that a package signed with the copied key installs, appears only inside the fold (D1.2, rule 6b). | Optional: quote the two decisive lines (`installing test-leaked-key-test...`, `rc=0`) under the "Shown on Qubes OS 4.3.2" sentence, or say there that the fold below shows it.
- "finding by unknown" reads as evasive in a public disclosure line. | Write "finding by an unrecorded model". This is still true to the attribution record.

I checked these facts against the files and found no errors:
- The 47 lines in the fold match `run11350.log` lines 36-82 exactly, with only the 15 stated `tr2a`→`test` renames.
- The Actual line matches log line 21.
- The two `arch-chroot-lite` links at 02f6d3b point to the right lines (L22-24 is the "compromise the built TemplateVM and all VMs based on it" comment, L38-41 is the README text "must not be stored on the root volume").
- The fix PR descriptions match the #83 and #712 snapshots.
- No comment quotes a sentence of the body.
- The style-check run gave 0 failures and 0 warnings.

CHOICE: n/a (the plan's option A applies. The body is a pointer issue with a reproduction and one fold, and it fits ben-grande's "issue better explained with a PR" and D3.1/D3.7.)

VERDICT: ready after the non-blocking changes
