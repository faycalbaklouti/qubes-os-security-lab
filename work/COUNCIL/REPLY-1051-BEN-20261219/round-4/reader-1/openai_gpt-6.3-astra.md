1. This explains which revisions the benchmark packages contain and how the approved #1051 revision performed. Its restart time and behaviour were comparable to the earlier build.

2. Not stated.

3. Outside the unit tests, sk2 removes an unused `qubes.vm.adminvm` import from sk. What #1051 itself changes is not stated.

4. The import was unused. The reason for the underlying #1051 change is not stated.

5. I’d check the restart times for sk and unmodified main alongside sk2, and which behaviour checks passed. I’d also check whether the combined build shows any interaction between #1046 and #1051.

6. “Written with AI assistance (benchmarks by Claude Opus 5.5, reply by Claude Fable 5.1 with edits by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. There’s no “Testing and verification” section in this reply. I’d open the proof link to see the comparison behind “about as fast as sk.”
