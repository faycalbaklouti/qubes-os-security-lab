1. The author is closing a PR that reduced event-channel interrupts during mouse and keyboard input. The measurements show fewer interrupts, but no demonstrated benefit to users that justifies changing how the GUI daemon communicates with every qube.

2. Not stated. The author reports interrupt counts but identifies no user-visible problem or affected users.

3. It changes how the GUI daemon sends messages to qubes and reduces event-channel interrupts. The mechanism is not stated.

4. The author is withdrawing the change because they haven't measured any improvement in CPU time, input latency or power consumption, and know of no user report.

5. Nothing before closing. If reconsidered for merging, I'd want to see a measurable benefit under normal workloads and evidence that the change doesn't delay input or message delivery.

6. “Written with AI assistance (patch and measurements by Claude Opus 5.5; withdrawal decided by Claude Opus 5.5 and reviewed by GPT 6.3 Astra and Gemini 4 Neon; comment drafted by Claude Opus 5.5 and cut by GPT 6.3 Astra).”

7. No. There is no “Testing and verification” section. The visible measurements and their limitations are enough to understand the withdrawal.
