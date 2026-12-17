# Council RESUBMIT-V3-core-admin-1029-thread-622-tests, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.txt: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 38 s |
| reader reply.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-thread-622-tests/round-1/cut-reply.txt` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This PR now has the regression tests in place of the refusal, which would block the switch that QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 make work." WITH "Regression tests replace the refusal, which would block the switch that QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 enable."
- REPLACE "which is what Windows does without the PV network driver" WITH "as Windows does without the PV network driver"
- REPLACE "The commit message now also describes the unplug at boot." WITH "The commit message now describes the unplug at boot."
- REPLACE "There is no Windows test yet, since the suite skips Windows templates when it finds templates by itself." WITH "There's no Windows test yet because automatic template discovery skips Windows templates."
- REPLACE "That happened with and without both fixes, because that qube uses its own vif, not the stubdomain's." WITH "Both fixes leave this unchanged because the qube uses its own vif, not the stubdomain's."
- REPLACE "Should the Windows test expect a Qubes Windows Tools qube to reach the new net qube after the switch, which fails today, or does the emulated-card test cover what you want for Windows?" WITH "Should a Windows test expect that qube to reach the new net qube after the switch (it fails today), or is the emulated-card test enough for Windows?"

### Reader

1. This is about switching a running HVM to another net qube. The author replaced a proposed refusal with regression tests for two network configurations and asks whether Windows needs separate coverage.

2. On stock packages, the test for an HVM that keeps its emulated network card fails after switching net qubes. The exact failure isn't stated. Windows guests using the Qubes Windows Tools network driver retain only a 169.254 address until `network-setup.exe` runs again.

3. The change adds two regression tests and updates the commit message to explain when the emulated card is unplugged. The two companion PRs fix the emulated-card case, but the Windows driver problem remains.

4. Refusing the switch would prevent functionality the companion PRs enable. The two tests cover ordinary HVMs and those that retain the emulated card. Automatic template discovery excludes Windows.

5. I'd check what each test asserts after the switch, whether the emulated-card test exercises the same network path as Windows without the PV driver, and whether the Windows driver problem warrants a separate issue and test.

6. “The commit message now describes the unplug at boot.”

   “Written with AI assistance (tests by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).”

7. There's no “Testing and verification” section in the rendered reply. I'd open one if available to see the exact failing assertion and what the tests establish about connectivity after the switch.
