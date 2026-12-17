# Round 3 (patch, QubesOS/qubes-builder-gentoo#15): responses

Critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`). RESULT: clean, with 0 blocking and 6 non-blocking points. Author: Claude Opus 5.5. Only commit messages changed after this round; the trees are the same (`0aada69`, `0178146`). The commits are now `6ae2679` and `70ce1fc`. `git diff --shortstat main` is unchanged: 3 files changed, 317 insertions(+), 432 deletions(-).

1. Wrap the two `sqv` lines. Rejected, to keep the file's own style (C2.1). `prepare-chroot-base` has no command wrapped with a backslash anywhere (0 continuation lines). 18 of its lines run past 80 columns, up to 139 characters (line 66, the Portage listing); lines 41 and 56 have 103. The awk line this PR removes had 110. The two new lines have 115 and 100 characters (measured with `awk 'length > 80'`).
2. "sqv rejects signatures from the expired key copies" mixes up the key and the local certificate. Fixed: "Unlike gpg, sqv rejects the Gentoo signatures when given the expired 2020 key copies, and with the default Fedora policy it rejects DSA-1024 signatures." The checker then flagged a double possessive, so the sentence says "the Gentoo signatures" and "the default Fedora policy".
3. Tense and the split in the mechanism sentence. Fixed: "The script verifies the signature of the clearsigned .DIGESTS file but takes SHA512 lines from the whole file, including lines appended after the signed part." The attacker and the effect stay first.
4. Commit 1's long sentence. Fixed: split after "package", then "The SHA512 of its distfile, gentoo-release.asc.20260125.gz, matches the Manifest in the Gentoo repository. Its keys expire on 2028-07-01."
5. Image provenance and merge order. The images were built from commit `5cfbced`, whose message was reworded afterwards as `241bb76`. The tree is the same, `c73edfb`, and the proof page says so. The body's trailer is `Requires: <the companion PR link>`, filled in once that PR exists, and the body says that the image change comes first.
6. The limits of the runs. They go into FACTS.md and the bold testing fold: the extraction checks, not a full template build; the existing and the new GnuPG home; the listing workaround, the sudo layer and the stop at the first package build in the `qb` runs; L1 and L2 stopping at the listing bug.

Both commit messages pass the checker: 0 failures, 0 warnings.
