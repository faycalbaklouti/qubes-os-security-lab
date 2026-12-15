# DOCS-PROOFS-03, round 3 (prose): answers to every point

Author of the revision: Claude Opus 5.5. The round is incomplete: Gemini 4 Neon and Gemini 4 Carbon timed out after 900 s, so GPT 6.3 Astra is the only valid critique. Every point of it is answered below, and round 4 runs on the revised patch.

`git diff --shortstat` against the base: before this round 26 files, +2647 -976; after it, see round 4. The diff grew by a few lines (the `--nogpgcheck` sentence, the #11404 note, the timing distinction on both #1006 pages, the note on the EFI runs).

## GPT 6.3 Astra

Blocking

1. 255-uki: "LVM activated it before the passphrase was typed". Fixed in the lead and in the result: "before the encrypted disk of dom0 is unlocked" and "so LVM activated it before the encrypted disk was unlocked". The device numbers show the order of the mappings. The mount order is attributed to the serial log of the stock boot in the dom0-built record, which the page links. The BIOS and unsigned-image limits stay.
2. qvm-template: the design statement against the observed keyring, and `--nogpgcheck` missing from the lead. Fixed. The lead now says: "The test installed them as local RPMs with signature checking turned off (`--nogpgcheck`), so no signed malicious package was tested." The design sentence reads "By that design, template keys are kept out of the dom0 RPM keyring ...", followed by "A fresh R4.3 install has the community templates key in that keyring anyway, as QubesOS/qubes-issues#11404 reports."
3. 254-keyring: "It can never add a key." Fixed. The sentence came from the old page, and the page's own draft comparison shows the opposite case: the draft dropped `--setopt` and so added the unstable key. It now reads "Options outside the allow-list are dropped. In the 15 command lines of the check above, the keys matched the repositories that dnf in the UpdateVM used, on both versions of dnf5." Not covered gains "Command lines with other dnf options than those of the 15 checked ones."
4. 1005: the guard explanation reversed the condition. Fixed: "So in the handler the check `current_task() is not _domain_stopped_future` was always true, and the handler went on to wait. It waited for the very future that was waiting for it." This matches the comment in the merged commit `5e6c1d25`: "handlers run in their own task while _domain_stopped_future waits for them, so waiting for that future here would deadlock".
5. #1006 pages: two starting points for the times. Fixed. The #1006 page says the times run "from the start of the `qvm-prefs` command" (lead, table definition, open point). The latency page says so in its lead ("Counted from the start of the `qvm-prefs` command"). Its raises section adds: "These times start later than those of the end-to-end record, which start with the `qvm-prefs` command. That command wrote the key after 0.13 to 0.14 s there." (run-1006.log: "hotplug-max raised at 0.14 s", "0.13 s"). The journal fold already says "Times are from the raise command." No value changed.
6. 1010: the prerequisite reintroduced. Fixed by quoting it as the reason the pull request gives, and stating the test boundary next to it: the pull request calls this "a consistency fix, not a cross-qube attack", because in its words "the creator must already be allowed to create qubes and set that feature on itself". "In this test dom0 set the feature, so the test shows which tags the new qube gets. It doesn't show that a management qube can set the feature on itself."
7. apt-partial: "after an update" and the template scope. Fixed: "APT downloads packages as root, instead of as its unprivileged download user, when the Qubes updater recreates the missing archive directory of APT in a template. ... The official Debian, Whonix and Kicksecure template builds leave the directory missing, and the live test reproduced the root download on a Debian 13 template." The build claim is the old page's ("Official Debian, Whonix, and Kicksecure template builds remove `/var/cache/apt/archives`").
8. receive-updates-lock: "can fill the disk of dom0". Fixed. Title: "Parallel update transfers from the UpdateVM bypass the free-space limit in dom0". Lead: "In this test they filled a 64 MiB tmpfs in dom0. ... So together they can fill the file system." The expected effect on the root filesystem stays in the result section, which the lead links. The denial-of-service verdict stays.
9. 9323: "with a packet capture of each run". Fixed: "Packet captures cover the stock IPv6 rule and the patched IPv6 and IPv4 rules", each linked.
10. template-download-overrun: "Peak bytes written". Fixed: "Peak bytes used in the download directory", as the log says.

Non-blocking

11. Revision history before the raw-log links. Accepted for 254-keyring, where the history was longest: the raw-log line now comes first, and it links the main-again stand-in log next to the patched one. On the other pages the status is one or two sentences that say which commit the logs belong to, so it stays before the links.
12. "Files lists every file" while some tables link folders. Accepted: "[Files](#files) lists the files" on all pages.
13. 254 table narration and the normal-use intro. Accepted: the two sentences that narrate the table are gone. The intro now says "R1 to R4 ran on main and on this commit, with the real `qubes-download-dom0-updates.sh` in the UpdateVM. The two stand-in rows repeat cases from above."
14. 254 "against the UpdateVM's dnf". Fixed: "against dnf in the UpdateVM".
15. 255-uki "booted the own root of dom0". Fixed: "dom0 booted its own root with a hostonly initramfs that carries its LVM devices file. It also did with the no-hostonly initramfs, given the second commit tested here and its command-line option." The three #255 records stay separate and link the new commit.
16. 7000 "The draft fixes the bug". Accepted: "In the normal run the draft left no stale entry, ... A forced race still left a stale entry, with the draft as with the 3-line rule." Also "removes the stale entries of #7000" in the result, and "#246 already addresses it" in the status.
17. Test method next to the revision. Accepted: 545 "ported to release4.3 and built as RPMs"; 250 "The Python package of each came from an RPM build and ran through `PYTHONPATH`"; 253 "built as an RPM and installed in dom0"; qvm-device and vm-klass-dom0 say "the tested commit" instead of "the PR head". The stock RPM name discrepancy on 253 stays explicit.
18. 8188 `zpool import`. Accepted: "Import `testpool` again and run the normal-use checks." The exact invocation is not in the published logs.
19. "The fix is correct" and "The run confirmed the problem end to end". Accepted: both removed. The low-impact verdict and the reasons for holding the patches stay.
20. EFI run differences. Accepted: a sentence under the table says that the patched plugin ran on a `dnf reinstall`, and that the shipped removal plugin was called directly while the patched one ran through `dnf remove`, with the log link.
21. #1006 titles and the repeated verdict. Accepted: "qmemman re-balances memory on almost every meminfo update"; "Why raising maxmem takes longer with the pull request". The H1 keeps the item reference, as on every page (round-1 decision). The repeated verdict became "So `is_balance_req_for_raised_max()` works as intended."
22. 1007 lead. Accepted: "The tar writer of a backup checks every 512-byte block of a volume for zeros in Python, also where the volume is all zeros."
23. Publication check with exemptions. Accepted: SUMMARY.md records the style-check result with its exemptions: lab names inside verbatim blocks, published log file names inside link targets, and the fixed-form "Models used" line.

CHOICE: agreed. The pages keep the result-first layout, narrow tables and folded secondary evidence, with the test boundaries stated next to each claim.

## Gemini 4 Neon, Gemini 4 Carbon

Both timed out after 900 s. Not counted as reviews; round 4 runs again with all critics.
