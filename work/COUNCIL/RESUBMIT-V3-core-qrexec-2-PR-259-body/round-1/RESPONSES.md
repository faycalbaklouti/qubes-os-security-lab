# Prose round 1 answers, RESUBMIT-V3-core-qrexec-2-PR-259-body

Author of the text: Claude Opus 5.5 through prose_writer.py (WRITER-OUT model=claude-opus-5-5; the writer gate found Fable unavailable). The lane removed the writer's `Title:` line (the title doesn't change) and added the disclosure sentence from its records before the round. Critic: GPT 6.3 Astra (cut and reader). Result: clean.

- All 13 cuts taken. None removed a required fact; the deleted "Please check the SIGTERM handling around ppoll() in the main loop." was a request the facts didn't ask for. The fold went from six sentences to five, the lane's limit.
- After the round the lane replaced the trace fold, a summary it had written in FACTS.md, with the verbatim lines of the measurement from logs/live/run.log on the proof page (qube names as there), so the fold quotes the log. Round 2 judged that text.
- Reader, answer 5 and 7 (SIGTERM with a ready descriptor, expiry on time, inherited masks; how the tests show it): the three unit tests and their arms are on the proof page (busy-agent test: SIGTERM while a descriptor keeps the agent busy; data-process test: the mask; the live run: the 5 s drop).
- Style-check: 0 failures, 1 warning (S6 on the disclosure sentence, which the rules require to be one sentence).
