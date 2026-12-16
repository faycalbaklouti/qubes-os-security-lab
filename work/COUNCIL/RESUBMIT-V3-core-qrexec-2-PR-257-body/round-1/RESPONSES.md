# Prose round 1 answers, RESUBMIT-V3-core-qrexec-2-PR-257-body

Author of the text: Claude Fable 5.1 (prose_writer.py). Critic: GPT 6.3 Astra (cut and reader). Result: clean.

- Cut text taken as the body without changes. No cut removed a required fact: the deleted "Calls without `--buffer-size` don't change." is reassurance; the testing fold still says default-size calls behave as before. The conditional offer became a direct question, which the description skill asks for (T4).
- The reader skimmed only the disclosure sentence, which always stays.
- The reader's questions in answer 5 (does the failed attempt release its resources, what if the retry fails too) are covered by the code (one retry, then the old error and exit) and by the two failure-path tests; answer 7 (both calls succeed, the requested size is used when pages are available) by the 12 December run's regression lines on the proof page.
- Style-check on the final body: 0 failures, 1 warning (lead: the first sentence names `qrexec-client-vm --buffer-size=N`, which is the command and option the user types).
- The title changes with the commit subject (the old subject was 64 characters, over the repository's limit of 60): round 2 judges the body and the title together.
