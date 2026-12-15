# qrexec-daemon logs the wrong identifier for an unmatched connect message (Qubes OS 4.3)

This is the run behind [QubesOS/qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331). The fix is [QubesOS/qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256).

With the stock package `qubes-core-qrexec-dom0-4.3.15-1.fc41` in dom0, the qrexec daemon of sys-firewall received a connect message for the identifier `UNMATCHED`. Its log line named `SOCKET15` instead, an identifier left in its call table. The package is the one in the R4.3 current repository.

The commands ran once, on 14 Dec 2026, from a script run as the normal dom0 user of Qubes OS 4.3.2 in a virtual machine. KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0) and on in the host below it. Nothing here depends on memory sharing. [run.txt](run.txt) is the complete output.

Models used: run by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5.
