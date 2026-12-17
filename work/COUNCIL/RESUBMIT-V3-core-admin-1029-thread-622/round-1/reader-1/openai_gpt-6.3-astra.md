1. The author is asking whether to close this PR because two related Xen and stubdomain PRs make the network switch work. They propose testing successful switches on Linux and Windows HVMs instead of testing that the switch is refused.

2. What goes wrong today: not stated. The reply identifies users switching the net qube of a running HVM that uses an emulated network card, but doesn't describe the current failure.

3. The proposed check refuses the switch while the stubdomain still has its virtual network interface.

4. The original reason for the check is not stated. The reason to drop it is that it would block a working switch once both related fixes are installed.

5. I'd check whether both fixes will ship together on every affected release, what happens when only one is installed, and whether the switch works on Windows.

6. “Written with AI assistance (code read by Claude Opus 5.5, fixes and their tests by Claude Fable 5.1 and reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).”

7. There is no “Testing and verification” section in this reply. I'd open one if available to see how the Linux test established that traffic actually moved to the new net qube.
