# Responses to round 5, part C (QubesOS)

One valid critique: GPT 6.3 Astra, with 5 blocking points. Gemini 4 Neon and Gemini 4 Carbon stopped at the 900 s limit, so the round is incomplete. Every point was checked against the page, its base page at `9ea4082` and the log it names, and all are answered here. Round 6 repeats the review of these nine pages in two smaller parts. The revision is by Claude Opus 5.5.

## Blocking

1. USB keyboard: the result table was clipped at 390 px. Accepted. It was fixed while round 5 ran: the label is now "USB not hidden" against "all USB hidden", the terms of the project's own code (the Salt state `unhide-usb-from-dom0` in qubes-mgmt-salt-dom0-virtual-machines, and `qubes-pciback.sh` in qubes-core-admin-linux). The key under the table gives both option strings and what `usbcore.authorized_default=0` does. The table now measures 324 px in a 324 px column at 390 px, with folds closed and open.
2. OEMDRV lead and title: "from any attached volume ... with the boot arguments of its default entry". Accepted, fixed: "from an attached USB stick labelled OEMDRV, although its boot arguments asked for neither", and the title says "from a volume labelled `OEMDRV`". The boot sentence is now "QEMU booted Xen and the installer kernel directly for five runs, with the official R4.3.2 ISO attached and four of them with a serial console."
3. dom0 notes lead: "dracut and kernel-install read one qube volume again on each run". Accepted, fixed: "In the test, dracut and kernel-install then reopened the one volume whose cached entry had the label and UUID of the dom0 root filesystem."
4. USB keyboard: "No keystrokes were injected in this test". Accepted, fixed: "No keystrokes were sent through sys-usb into dom0 in this test. It checked the policy that was written and the decision dom0 logged." Keys were sent with QMP `send-key`, including the disk passphrase before sys-usb started, as "How the runs were driven" says.
5. AEM: "each of these is refused". Accepted, fixed: "the installer kept the directory and relabelled the stick, and the boot and seal scripts refused the other cases".

## Non-blocking

1. USB keyboard: the first sentence repeated the title, and "What it shows is" is a cleft. Fixed: the lead now opens with the observation, and the limit sentence is "It checked ...".
2. USB keyboard, the regression sentence. Fixed: "the patched package with the box left ticked gave the stock values in all four rows".
3. USB keyboard, "the same as current upstream `main`". Fixed: "the same as upstream `main` when it was checked on 12 December 2026".
4. OEMDRV: the label precondition and the checksum. Fixed: "a qube with write access to a drive can set its filesystem label", and the fold summary says "shortened source tarball checksum".
5. AEM: "pr" and "the PR printed". Fixed: "PR build" in both tables and in the detail bullets; the file and folder names keep `pr`. The two long excerpts stay visible: they are the lines that decide each row, and the plan keeps decisive lines visible and full logs linked.
6. Image converter. Fixed: "The patched converter also converts a file whose name starts with a dash." and "The prefix of its SHA-256 changed from ...".
7. archive-exdev. Fixed: "The test used `/tmp` and a loop-mounted ext4 image." The detailed cases stay visible: each gives the command and the counts, which the table doesn't hold.
8. output-symlink. Fixed: "Upstream: nothing was sent." (the second tracker-only sentence is gone) and the PR is dated ("open on 14 December 2026"). "In words:" is gone, but the paragraph's facts stay as one pair of sentences: they are statements of the base page, and the fact guard keeps them.
9. pages-metadata. Fixed: "The issue includes the fix, and no pull request was opened."
10. password-needs-qpdf. Fixed: "The test ran on bare-metal Qubes OS 4.3.2." and "The converter processed the one file, and the output is encrypted with `secret`."
11. Keep the shared decisions. No change.

## Checks after the fixes

Fact guard: 0 findings on the nine pages. `render_md.py --check`: 0 errors, 0 warnings. `style-check --kind issue`: 0 FAIL, with S6 on the Models lines. Every table fits at 390 px with folds closed and open.
