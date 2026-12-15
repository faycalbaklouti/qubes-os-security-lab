# DOCS-PROOFS-03, round 6 (prose, part 2 of docs.patch): answers to every point

Author of the revision: Claude Opus 5.5. The round is incomplete: both Gemini critics timed out after 900 s. GPT 6.3 Astra is the valid critique, and every point of it is answered. Part 2 is the #254 and #255 records and vmupdate-agent-archive-cleanup. Every claim was checked against the published logs and scripts before the page changed.

## GPT 6.3 Astra

Blocking

1. 254: S6 "not run" and "the 4000 MB maximum". Fixed. logs/e2e-bd41250-again-fake.log shows S6 starting and the stop by hand at 06:13:20 UTC, with "memory 3984 of 4000 MB". The cell says "interrupted", and the text says "the runner stopped during S6, and the closing S1 didn't run ... it was using 3984 of 4000 MB of memory".
2. 254: the keyring "during each run" of R1. Fixed: logs/e2e-rework-real.log shows the keyring during the downgrade (line 37) and the update (line 87), not during the check. The text is now "during the downgrade and the update, and it was gone after each. The check in between created none."
3. 254: "every log in a fold" and "Each log opens with an environment block". Fixed: traces.md has nine folds. The raw-log line says it "has the end-to-end runs, the unit checks and the key-selection check in folds", the Files row says the same, and "Each end-to-end log opens with an environment block".
4. 255-uki: "extracted" initramfs. Fixed from scripts/dom0-usenoho.sh: the script takes the `.ramdisk` section out of the unified image, compares it with the initramfs of that build using `cmp`, then copies the initramfs into place. The lead says the initramfs "is byte for byte the one that an unsigned unified image embeds", and the dracut page says "the no-hostonly initramfs of an unsigned unified image".
5. 255-uki R4. Fixed: "no-hostonly, no option, no second disk" (logs/arms-summary.txt line 16, `testdisk=0`).
6. receive-updates-lock: the 4 KiB write and "48M free (25%)". Fixed: "During each run dom0 then tried to write 4 KiB to `/var/tmp`"; "`/var/tmp` had 16M used (25%) and 48M free".

Non-blocking

7. Raw-log links before the history on the #255 pages. Kept where they are: on each of the three pages the "Raw logs" line comes within the first three paragraphs, right after the status, which names the tested commit and the newer PR commit that the reader needs to place the logs.
8. 254 table narrations. Accepted: both are gone. The definition of "PR" and "Main", the stand-in and real-download distinction, the draft fold and the interrupted-run note stay.
9. 254 "This record tested commit" and the unlinked comment. Accepted: "The tests ran on commit `cda98ad...`, based on main `f2120f69f8fa`", and the review comment of marmarek is linked (#issuecomment-7656897383, whose steps the commit follows).
10. 254 Not covered wording. Accepted: "dnf options outside the 15 command lines tested."
11. 255-uki wording and the patches row. Accepted: "With both commits and the new command-line option, the no-hostonly initramfs also booted dom0's own root"; the patches row says "the second commit, and the combined diff of both tested commits".
12. dom0-built wording. Accepted: "The earlier test appended an archive to the stock initramfs. Here, `dracut` on a Qubes OS 4.3.2 dom0 built the image ..."; "The original description of #255 ... cited this run."
13. dracut container sentence. Accepted: "With `/etc/lvm/devices` at mode `0700`, the case of #8206, the non-root build skipped the file and exited 0."
14. receive-updates-lock lead and "current patch". Accepted: "Four parallel transfers from the UpdateVM filled the 64 MiB test filesystem in dom0."; "The patch tested here locks the existing directory instead."
15. vmupdate-cleanup wording. Accepted: "Each update through the Qubes updater leaves a temporary directory ..."; "No user report of the problem was found".
16. Folding the build and container excerpts. Kept visible: the build excerpt shows the only file-list difference between the two images, and the container excerpt shows the entry counts that the table summarises. Both are the decisive lines of their sections.
17. Disclosure lines. The "review by" names are the critics that completed a review of the text (GPT 6.3 Astra in rounds 2, 3 and 6, Gemini 4 Neon and Gemini 4 Carbon in round 2). Timeouts are not counted.
