# DOCS-PROOFS-01-A2, council round 1: responses

Round 1 (prose, combined `docs.patch`, author Claude Opus 5.5) came back clean: GPT 6.3 Astra applied 66 cuts with none missing, and the reader restated the lead. The cuts were applied to the README sources by hand, one by one, because the critic cut the patch file and these pages must keep every fact. Numbers refer to the order of the edits in `cut-1/openai_gpt-6.3-astra.md`.

## Cuts

| # | Page | Decision | Reason |
|---|---|---|---|
| 1 | quBSD 14-rebase | applied | Xvfb and `xdotool` are named in the test-script paragraph and step 3 |
| 2 | quBSD 14-rebase | not applied | the title names only the paste gate; this sentence is the lead's only pointer to the two other findings (the base page said "This run also found two more things") |
| 3 | quBSD 14-rebase | not applied | without the lead-in, the four steps read as one-off setup instead of what happens for each table row |
| 4 | quBSD 14-rebase | applied | |
| 5 | quBSD 14-rebase | applied | the sentence before it names the directory and its state |
| 6 | quBSD 14 | applied | |
| 7 | quBSD issue-13 | applied | |
| 8 | x11-probe | applied | the title says "checked on FreeBSD 14.5" |
| 9 | x11-probe | applied | |
| 10 | x11-probe | not applied | it is the verdict of the record ("the lead was real in the code"); verdicts stay |
| 11 | x11-probe | applied | the lead gives the date and `jexec` |
| 12 | x11-probe | applied | the results table shows it |
| 13 | qubes-os-helper 2 | applied | "both changed functions" keeps that the head changes two functions |
| 14 | qubes-core-wg 2 | not applied | without it the list reads as part of the fail-closed definition just above |
| 15 | qubes-core-wg 2 | applied | |
| 16 | qubes-core-wg 2 | applied | the behaviour change and its intent stay |
| 17 | olc 6, privleap 12 | applied | on both pages |
| 18 | olc 6 | applied | the path is given in "What was tested" |
| 19 | olc 6 | applied | |
| 20 | olc issue-5 | applied | the Brave excerpt shows it |
| 21 | privleap 12 | applied with a change | "Two real actions on the gateway worked with both builds": "Both gateway actions" had no referent in the lead |
| 22 | privleap 12 | applied | |
| 23 | sdwdate | applied | |
| 24 | sdwdate | applied with a change | kept "never lowers"; "proposed" dropped, because the patch is not proposed upstream |
| 25 | fm-shim | applied | |
| 26 | pam-su | applied with a change | "A small helper applies that rule by checking ...": "The helper" had no referent |
| 27 | pam-su | applied | |
| 28 | remount | applied | the sentence left starts with a capital |
| 29 | remount | applied | |
| 30 | systemcheck 8 | applied | the Result paragraph gives command, account and qubes |
| 31 | systemcheck issue-7 | applied | |
| 32 | systemcheck issue-7 | applied | |
| 33 | tor-control-panel 7 | applied with a change | "including four invalid or hostile ones" instead of "including for ..." |
| 34 | tor-control-panel 7 | applied | |
| 35 | tor-control-panel 7 | applied | |
| 36 | tor-control-panel 7 | applied | |
| 37 | tor-control-panel 7 | applied with a change | kept "printed a false error"; the cut also removed the referent of "They include ...", so the full plugin input moved into the bullet of that case |
| 38 | tor-control-panel 7 | applied | |
| 39 | tor-control-panel 7 | applied with a change | kept that the 20-second timeout was the test script's, not a failure of the helper; "checked it by hand" became "ran ... outside the script" |
| 40 | tor-control-panel issue-6 | applied | |
| 41 | tor-control-panel issue-6 | applied | |
| 42 | blkid | applied with a change | the next sentence now starts "After one, the cache held three loop entries" |
| 43 | blkid | applied with a change | "not whether an old key can still be used for anything" keeps the original scope |
| 44 | usb-keyboard | not applied | part of the security grounds; the next sentence needs it for its subject |
| 45 | usb-keyboard | applied | |
| 46 | usb-keyboard | applied | |
| 47 | oemdrv | applied | |
| 48 | oemdrv | applied | |
| 49 | oemdrv | applied | |
| 50 | antievilmaid 49 | applied | |
| 51 | antievilmaid 49 | applied | |
| 52 | antievilmaid 49 | applied | |
| 53 | antievilmaid 49 | applied | |
| 54 | antievilmaid 49 | applied | |
| 55 | antievilmaid 49 | applied | |
| 56 | antievilmaid 49 | applied | |
| 57 | antievilmaid 49 | not applied | it is why the untested parts don't affect the result, the question a reviewer asks first |
| 58 | img-converter | applied | the sentence names the symlink in full |
| 59 | img-converter | applied | |
| 60 | archive-exdev | applied with a change | kept "one-line" and "live": the merged fix differs from the tested one-line fix |
| 61 | archive-exdev | applied | |
| 62 | output-symlink | applied with a change | "If a symlink with the name of the output sits next to the PDF ...": "the output name is a symlink" was unclear |
| 63 | output-symlink | applied | |
| 64 | pages-metadata | not applied | it says the issue text claims only the title, so the untested fields are outside the claim |
| 65 | password-needs-qpdf | applied | the title gives the command |
| 66 | password-needs-qpdf | applied | |

## Reader, question 5

- privleap: right, the sentence was wrong. The quoted unit output differs between base and head. It now reads "A direct check of `parse_config_file` agrees with the live runs on both revisions".
- usb-keyboard: "each checked by eye" and "nothing checked by hand" both come from the base page. The screenshots were checked by the AI model that ran the test, so the sentence now says "each checked visually by the AI model that ran the test".
- Later records: every link resolves (render check, 0 errors). The image converter v3 record tests the `mv -fT` change that was merged, and the PDF converter revision record tests the rename with the EXDEV fallback that was merged. The pages don't claim more than that.

## Reader, question 6

- "The host display is `:0`." and "The nests are `:11` and `:12`.": merged into the sentence before ("as the host display `:0` and two Xephyr nests, `:11` and `:12`").
- "It wrote `/etc/devfs.rules` as well.": merged into the sentence before.
- "The files are copied unchanged ..." and "Lab host names ... would have been replaced ...": one sentence now on each of the four pages ("The files are unchanged copies from the test run, with no lab host names, addresses or instance IDs in them.").
- "The packages were built as Debian packages from the base and from the head.": shortened by cut 17.
- "Each run held the dom0 lock file `/root/e2e/LOCK` ...": removed; it is lab procedure, and the next sentence keeps that no dom0 package was changed.
- "The throwaway qube was removed after the run.": removed.
- "The other parts of these logs belong to other checks made in the same lab.": kept, because it tells a reader who opens the raw logs why they hold unrelated output.

## Changes made after the round

Besides the cuts and the answers above, one fact was corrected after the round. Five pages called the tested head the "first head" of their pull request. No source says so: the base pages say "PR head tested", and the queue has no record of the opening head. They now say "earlier head", which the snapshot of 18 December supports (each pull request has a newer head). On systemcheck#8 the page also said the tested head "was amended to remove the rule for `/usr/sbin/anondate` too". The base page says the tested head `e56b3410` was itself the amended one, and the v3 record says the current commit has the same tree with a new message. The sentence now says that.
