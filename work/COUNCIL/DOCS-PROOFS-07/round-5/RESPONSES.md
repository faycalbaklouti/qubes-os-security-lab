# DOCS-PROOFS-07, round 5 (prose, re-run of the incomplete round 4): responses

Two critiques came back: GPT 6.3 Astra (2 blocking points) and Gemini 4 Carbon (0 blocking, "ready"). Gemini 4 Neon timed out at 900 s again (`SUMMARY.md` of this round). Every point is answered below; the revisions were written by Claude Opus 5.5. After the changes, all 26 pages show 0 guard problems, 0 render errors or warnings, no WARN, and FAIL only in the three exempt cases. Diff against the base, before this round: `26 files changed, 1771 insertions(+), 662 deletions(-)`; after: `26 files changed, 1769 insertions(+), 662 deletions(-)`.

Round 5 comes after four rounds (one of them incomplete). Both blocking points are accepted, so no point is in dispute. The next round is the final check that the skill prescribes after round four: an arbiter round with `--question` on whether the two points are resolved and whether anything else blocks.

## GPT 6.3 Astra

Blocking:

1. 11348, "This run repeated the steps from the issue". Accepted. The template was `fedora-44-xfce` instead of `fedora-41-xfce`, and the qrexec caller path did not run, as the page's own How it was run and Not covered sections say. The lead now says "In this run on a stock dom0 on 12 December 2026, both attempts to start a disposable from dom0 failed, and each left one such halted disposable."
2. 11369, "The tests ran between two throwaway PVH qubes". Accepted. The base said "All cross-qube demonstrations run strictly between consenting throwaway PVH qubes", and the topology run, the AMD boot check and the dom0 overhead runs had other setups. The sentence now begins "The cross-qube tests ran between two throwaway PVH qubes that took part on purpose".

Non-blocking:

- 11369, "machine B, stock, `EPP=0`". Accepted: "machine B, HDC on, `EPP=0`" in the table and the numbered list, as in the base ("Stock (`HDC on`) + `xenpm set-cpufreq-cppc performance` (`EPP=0`)").
- 11375-11376, "they went to the new resolver at once". Accepted: "both queries after the change got their answers from the new resolver" (`netns-packet-test.log`: `replies=['ANS_NEW:q_after_switch_0', 'ANS_NEW:q_after_switch_1']`).
- 11375-11376, script names dropped. Accepted: the base named "qubes-iptables / qubes-setup-dnat-to-ns", so the sentence now reads "Both tests ran the `qubes-iptables` and `qubes-setup-dnat-to-ns` scripts and the nft rule sets of qubes-core-agent-linux with real nft and conntrack, in Linux network namespaces instead of a qube."
- 198 title. Accepted: "with the PR, a microphone detach took milliseconds instead of about 8 seconds in every run". The PR runs took 2, 14, 30 and 17 ms (backport) and 33 ms (earlier build of `main`); the stock runs about 7.2 to 8.0 s.
- Screen-lock page, "the results of the 1st column". Accepted: "the results for the first commit alone".
- MapNotify lead. Accepted: "The GUI daemon leaves 4 bytes unset in the message that it sends the qube when dom0 maps the window of a docked tray icon." The possible origin of the value stays marked as unestablished.
- 199, "This is the situation of an interface qube". Accepted: "The test simulated the situation of QubesOS/qubes-issues#9717, an interface qube whose X server runs without privcmd access. It ran in dom0 ..., with dom0 standing in for the interface qube."
- 11354 lead sentence. Accepted: "The test ran again on 12 December 2026. Each hypervisor booted in a throwaway QEMU/KVM guest with a minimal Linux dom0." The test program stays in the numbered steps.
- 11373, "These tests wait seconds for a hung call". Accepted: "Without the fix, the GetDate test waited 9.17 s for the hung call. The tests don't measure small timing differences."
- Cross-page points. Kept as the critique asks.

## Gemini 4 Carbon

- 197, present tense in the lead. Accepted: "With the PR build it took none for pointer moves and about a tenth as many for key presses, and the input still reached the qube."
- Grant cap, "The first check" and "The second check". Accepted. In `asan-xvfb.log` the injected ioctl failure (lines 2-4 and 12-15) runs before the quota check (lines 5-10 and 16-23). The page now names the checks by topic, "The quota check" and "The ioctl-failure check", and says "In the log it runs before the quota check."
- 11350, "Details of each row:". Accepted: the label is gone, as on page 11348.
- Cross-page decisions. Kept.
