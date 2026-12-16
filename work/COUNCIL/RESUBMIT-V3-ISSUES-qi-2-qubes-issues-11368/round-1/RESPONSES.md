# RESPONSES, 11368 prose round 1

- All 6 cuts taken (cut-body.md).
- Reader answer 3 ("what does the change do: not stated"): "QubesOS/qubes-gui-daemon#198 has the fix and the explanation." is replaced by one sentence on what the PR does: it stops these writes from blocking, so the detach disconnects the recording stream right away. The PR body says the same ("switches both vchans to non-blocking mode", "disconnect the capture stream on detach right away").
- The first cut merged two sentences and dropped "controls how fast it reads", which is a security-grounds fact. style-check found the grounds incomplete (FAIL) and the lead naming code (WARN). The lead is now rewritten without the device name, and "The qube controls how fast it reads the recorded audio" is back. "Reproduced on" goes in front of the observation (what was shown).
- Reader answer 6: "The same code is on `main` at `4d8c2519ec`." moves into the release line, because it holds the affected-releases fact. The test-program sentence stays, because the steps need it. The disclosure stays.
