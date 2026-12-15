# Hold note for EXP-U56-F01 (internal verifier note)

`EXP-U56-F01` (`x86/fred: #PF on ERETU to a PV guest carries stale per-CPU event data`) is **confirmed** by independent cross-family verification (`Gemini 4 Neon` + `Gemini 4 Carbon`), including direct PV `dom0` -> unprivileged PV `domU` leakage of PV `dom0` user-space ASLR (`0x7...`) and Linux kernel direct-map (`0xffff8880...`) page-fault addresses on emulated FRED (`Bochs 1a795b1c94c3`), across stock `RELEASE-4.22.0`, `origin/staging` (`3ddf525d3708`), and shipped Qubes R4.4 `xen-hypervisor-4.22.0-1.18`.

Why no `proof-for-publish/` folder or `JUDGE-QUEUE/items/` entry was created here:
1. Xen's `AGENTS.md` (section 5) requires possible Xen security issues to be reported privately to `security@xenproject.org` first and kept off public repositories until the Xen Security Team agrees to disclosure. This conflicts with our zero-embargo publication rule, so the user must decide before any publication or mail is queued.
2. This verifier lane ran on Google Gemini models (`gemini-4-neon` / `gemini-4-carbon`), which under standing rules do not author submitted mail text or user-facing proof READMEs. All raw logs, Bochs serial transcripts, metadata, build hashes, and reproducer sources are stored under `../logs/`.
