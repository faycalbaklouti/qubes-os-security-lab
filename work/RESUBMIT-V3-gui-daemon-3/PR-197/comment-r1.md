I'm closing this PR. I haven't shown a benefit that warrants changing how the GUI daemon sends messages to every qube.

On Qubes OS 4.3.2 on real hardware, `qubes-guid` took about 3000 event-channel interrupts for 3000 pointer moves with `main`, and 0 with this PR. For 500 key presses it took 1060 with `main` and 113 with this PR. I didn't measure CPU time, input latency or power consumption, and I haven't seen a user report about it.

Measurements: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f9fa27d24f6b8d93aceab3694f6a41be06e14ad/proofs/QubesOS__qubes-gui-daemon__197/README.md

Written with AI assistance (patch and measurements by Claude Opus 5.5; withdrawal decided by Claude Opus 5.5 and reviewed by GPT 6.3 Astra and Gemini 4 Neon; comment drafted by Claude Opus 5.5 and cut by GPT 6.3 Astra).
