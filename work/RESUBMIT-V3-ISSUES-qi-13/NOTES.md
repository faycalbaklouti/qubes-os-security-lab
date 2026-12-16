# RESUBMIT-V3-ISSUES-qi-13 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council (and the qubes-issues templates reference) 2026-12-16T04:10Z
Model of this lane: claude-opus-5-5 (PI_MODEL; the writer gate put the lane on Opus 5.5).

## Inputs read (16 Dec, 04:10-04:30 UTC)
- GITHUB-SNAPSHOT taken_at 2026-12-16T04:07:35Z: #11405 (no comments, no linked PR, labels C: windows-tools, P: minor, needs diagnosis, affects-4.3), #11418 (no comments; linked PR QubesOS/qubes-core-admin#1041 open; labels C: core, P: default, needs diagnosis, pr submitted, affects-4.4).
- #11418 body was edited in place on 15 Dec 23:19 UTC by REV-1041-BEN-issue-11418 (retag sec:low -> bug:low after ben-grande's review of #1041). Live body sha256 91164c95d9b6896622badf8062d6d616267b88a797f21f126dc88f1de5b34c46.
- #1041 thread: ben-grande review 6355605085 (usability, wants deferral to next boot, dislikes writing in pre-set), our comment proposing the fix in the extensions, ArrayBolt3 (Whonix) "that sounds like an acceptable solution to me", the user's manual comment at 23:39 (PR body still has "Security grounds:"; follow-up for the PR, not this lane).
- Nobody quoted either issue body (both have zero comments; ben quoted the PR body, ArrayBolt3 quoted our PR comment).
- Earlier rework of #11405 (RESUBMIT-ISSUES-qi-7, held, never posted): facts only; its published packer page proofs/QubesOS__qubes-issues__11405 at a53c43d6 is reused as the steps' tool.
- Code pointers checked on the lab clones: qubes-core-agent-windows main 02d51a15 (file-sender.c FIXME L190, TODO/#if 0 L223-L235, unchanged since the issue), Send To shortcut "Copy to other qube" runs `qrexec-client-vm @default|qubes.Filecopy|%USERNAME%|...\file-sender.exe` (qubes-installer-qubes-os-windows-tools c9bf9eed CoreComponents.wxs L249-L253), qubes-core-admin main fb2b66d8 appvm.py template_changed L61-L76, addon-whonix cc2b3689 L276-L286, addon-kicksecure a889f199 L67-L76.
