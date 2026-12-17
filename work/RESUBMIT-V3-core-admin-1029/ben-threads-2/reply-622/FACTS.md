# Facts for the reply to ben-grande's review comment r4959710479 on QubesOS/qubes-core-admin#1029

Input for prose_writer.py, not a text to post. Written 17 Dec 2026 by Claude Opus 5.5 from the branch fix/hvm-stubdom-netvm-change (one commit, tree e3e80477), `main` fb2b66d8 and the perf3bm runs of 17 Dec (boot_id 7824a2b8).

## What we answer

ben-grande, inline review comment (17 Dec 09:07 UTC) in the thread on qubes/vm/mix/net.py line 622 of #1029 (thread root 4947011327), quoting our two questions "Should I close this PR in favour of those two PRs? Should I instead write integration tests for the switch on both normal and Windows HVMs?". Verbatim:

> Yes. Even if both PRs on vmm-xen amd vmm-xen-stubdom-linux are merged, it is worth it to have regression tests.

His earlier request in the same thread (16 Dec 15:00 UTC): "This behavior of unplugging at boot should be included in the commit message. Also, please write integration tests for normal HVM and for Windows HVM."

The reply goes in his thread. Answer first: what this PR is now. Then the result in one sentence, then the Windows part and one question.

## Facts

1. This PR now carries the regression tests instead of the refusal (force-pushed, one commit). The refusal is gone, because it would block the switch that QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 make work.
2. Two integration tests sit next to the dynamic netvm tests: a normal HVM, which unplugs the emulated card at boot and uses the PV network driver, and an HVM that keeps the emulated card, the path Windows without the PV network driver takes. Each switches the running HVM to another net qube and pings an address that only the new net qube has.
3. The commit message now describes the unplug at boot.
4. Result on bare-metal Qubes OS 4.3.2: on stock packages the emulated-card test fails at its last ping, after the switch; with the builds of both PRs both tests pass. The normal HVM test passes on both.
5. Windows: there is no Windows test yet. When the suite finds templates by itself, it skips Windows templates.
6. On a Windows qube with the Qubes Windows Tools network driver, the switch moved its vif to the new net qube, but Windows kept only a 169.254 address and got no reply for 60 s. It got a reply 2 s after `network-setup.exe` ran again. This was the same on stock packages and with both fixes, since that qube uses its own vif, not the stubdomain's.
7. One question, as a direct question, the choice left to him: should the Windows test switch a qube with Qubes Windows Tools and expect it to reach the new net qube (it fails today until `network-setup.exe` runs again), or does the emulated-card test cover what you want for Windows?

## Leave out

Test names, file paths, packet counts, versions, the IPv6 class, libxl and stubdomain internals, the handler move (it has its own thread), process or lane names, and any model name outside the last line.

## Last line, exactly

Written with AI assistance (tests by Claude Opus 5.5, reviewed by GPT 6.3 Astra; reply drafted by WRITER_MODEL and trimmed by GPT 6.3 Astra).
