REPLACE "Also affected: the Qubes OS 4.4 development release" WITH "Also affected: Qubes OS 4.4 development release" because the article is unnecessary.
REPLACE "On both, I confirmed the affected code and the `struct hvm_irq` layout by reading the source only." WITH "On both, I verified the affected code and `struct hvm_irq` layout from source only." because the shorter wording retains the evidence limit.
REPLACE "The attack first needs a QEMU compromise, which I have not shown." WITH "I haven't demonstrated the required QEMU compromise." because the opening sentence already states the precondition.
REPLACE "I showed only the crash, not code execution in Xen. I did not run it on Qubes OS." WITH "I showed no code execution in Xen and didn't test on Qubes OS." because the preceding sentence already reports the crash.
REPLACE "For the user, this means an HVM qube that takes over QEMU in its stub domain could crash the whole host." WITH "An HVM qube that takes over QEMU in its stub domain could crash the whole host." because the introductory phrase adds nothing to the user impact.
REPLACE "The trace of the run is here:" WITH "Trace:" because the link needs only a label.
DELETE "In the run, " because the preceding sentence already introduces the run.
REPLACE "As of 21 Dec, nobody has replied to either." WITH "Neither had a reply by 21 Dec." because it preserves the date and status in fewer words.
REPLACE "Reference patch (with it, the bind fails with `-EINVAL` and Xen keeps running):" WITH "Reference patch (the bind returns `-EINVAL` and Xen keeps running):" because the parenthesis already ties the result to the patch.
