# qubes-guid aborts on a cardinal property with an empty value or 1000 values (Qubes OS 4.3)

This is the run behind [QubesOS/qubes-issues#11330](https://github.com/QubesOS/qubes-issues/issues/11330). The fix is [QubesOS/qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191), which carries its own before and after runs.

Each `qubes-guid` command started the GUI daemon in the foreground for 9999, an unused domain ID. With the stock package `qubes-gui-daemon-4.3.20-1.fc41` in dom0, the daemon aborted with exit status 134 for an empty value and for a list of 1000 values. It read a list of three values and then exited with `Failed to connect to gui-agent`, because no domain 9999 exists.

On 14 Dec 2026 that package was in the R4.3 current-testing and security-testing repositories, and current had 4.3.18-1. With 4.3.18-1, the empty value fails the same assertion as in this run, at `xside.c:4367` instead of `xside.c:4421` ([earlier run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt#L24-L29)).

The commands ran once, on 14 Dec 2026, from a script run as the desktop user in the dom0 desktop session of Qubes OS 4.3.2 in a virtual machine. KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0) and on in the host below it. Nothing here depends on memory sharing. No core file was stored. [run.txt](run.txt) is the complete output.

Models used: run by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2.
