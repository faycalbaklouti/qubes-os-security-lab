# Council RESUBMIT-V3-core-admin-client-2-PR-544-prose, round 1 (prose, QubesOS/qubes-core-admin-client), author claude-fable-5-1+claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 34 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-2-PR-544-prose/round-1/cut-body-r1.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The audio qube, such as sys-audio from the qvm.sys-audio formula, runs qvm-start-daemon with only the audiovm service." WITH "The audio qube runs qvm-start-daemon with only the audiovm service."
- REPLACE "When a watched HVM qube that uses it starts, the daemon calls admin.vm.feature.CheckWithTemplate+gui on that qube, and the sys-audio policy denies the call." WITH "When a watched HVM using it starts, sys-audio policy denies the daemon's admin.vm.feature.CheckWithTemplate+gui call on that HVM."
- REPLACE "on_domain_spawn() returned early only when the guivm service was enabled and the qube's guivm was another qube, so an audio-only qube fell through to the GUI feature check." WITH "The old on_domain_spawn() check for another GUI qube required the guivm service, so audio-only qubes reached the GUI feature check."
- REPLACE "It now returns when the guivm service is not enabled, the same service on_domain_start() requires before it starts a GUI daemon." WITH "It now returns unless the guivm service is enabled, as on_domain_start() requires for GUI startup."
- DELETE "With the guivm service enabled nothing changes."
- REPLACE "I chose this over a notify=no policy rule because that would hide the notification and keep the useless call." WITH "A notify=no rule would hide the notification but still make the unnecessary call."
- REPLACE "I did not test a sys-audio with a real PCI sound card, nor a combined GUI and audio qube live." WITH "I didn't test sys-audio with a real PCI sound card or a combined GUI and audio qube live."

### Reader

1. Starting an HVM that uses a separate audio qube triggers an unnecessary GUI feature check from the audio qube. The PR stops that check when the daemon handles audio only.

2. Qubes OS 4.3 users with a separate audio qube see a “Denied” notification in dom0 each time a watched HVM starts. The opening sentence suggests this affects all qubes, but the explanation only covers HVMs.

3. `on_domain_spawn()` now returns early unless the `guivm` service is enabled.

4. This matches the condition for GUI startup in `on_domain_start()` and avoids making an unnecessary policy request. Setting `notify=no` would only hide the denial.

5. I’d check that the early return doesn’t skip any work needed for audio, that GUI startup still works when both services are enabled, and whether the problem is limited to HVMs.

6. I skimmed the disclosure sentence: “Written with AI assistance: a user reported the problem and its cause, and AI models wrote the fix, the tests and this description and ran the tests on a Qubes OS 4.3.2 machine and in the CI container, with no step checked by hand.”

7. Yes. The policy log should show whether the unwanted call disappeared. I’d open “Testing and verification” to see whether the tests also confirmed that audio and GUI startup still work.
