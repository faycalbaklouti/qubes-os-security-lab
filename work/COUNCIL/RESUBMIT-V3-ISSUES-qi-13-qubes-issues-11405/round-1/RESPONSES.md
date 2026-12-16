# Responses to round 1 (plan), RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405 (claude-opus-5-5, 16 Dec 2026)

Critic: GPT 6.3 Astra (2 blocking, 6 non-blocking). Choice B with the title change, as the critic chose.

## BLOCKING
1. Linux behaviour presented as the Windows design rule: accepted. Expected is now only the observable: "The copy finishes and holds only what is inside `fwd`." The Linux sender (pack.c sends a symlink as a symlink entry) moves to Additional information as a comparison beside the open question, and FACTS says the Windows policy is the maintainer's choice. The reason the steps use a test packer instead of `qvm-copy` (qvm-copy refuses a link pointing outside the copied folder, stated on the published packer page) stays in the steps.
2. Conclusion exceeds observation: accepted. The parent-link case is now "nothing arrived, and the sender was still running 15 s later, when the test stopped it" (the log line: "sender still running after 15 s (pid 9112); stopped by the test"). The test build is described by its two observed results (only `fwd` and `fwd/photo.txt` arrived in both cases; a link-free folder still copied in full), never as the fix.

## NON-BLOCKING
1. Title, template, tag: accepted, unchanged from the plan.
2. Opening sentence: accepted in substance. FACTS now opens with the effect, "Copy to other qube" in a Windows qube sends files from outside the selected folder when that folder contains a directory link, with the parent-link result as a separate sentence and no binary name.
3. Release and reproduction: accepted. Release line keeps R4.3 and Qubes Windows Tools 4.3.0-1; steps are numbered with the qube for each action, the packer is linked directly, and step 3 says the test ran the shortcut's command rather than clicking the menu.
4. Evidence placement: accepted. Actual names the files outside the selection; one plain fold under Additional information with the installed and test builds; stock build, regression run, hashes, boot ID and KSM stay on the proof page.
5. Design question: accepted. Asked as "Should the Windows sender skip directory links, send them as links, or refuse the copy?" with the receiver-created-link limitation visible.
6. Attribution: accepted. The plan's "ben, 12 Dec: an issue without a PR has to explain itself" was my paraphrase, not his words; it is replaced in PLAN.md by the rule itself (T4: ask with a question) and marmarek's verbosity feedback on qubes-core-admin#905. One-sentence disclosure at the end, model record in the item for the proof page.
