# Round 1 responses (plan), TrenchBoot/landing-zone#78. Author: Claude Opus 5.5

## BLOCKING
1. Misstated precedent. Accepted. The plan now says that #32 and #35 give a short description under a Description heading, that both are enhancements, and that neither sets a format for bug reports.
2. Title. Accepted: "Landing zone hashes stack bytes instead of Multiboot2 information for PCR 18 [bug:low]".
3. Reproducibility. Accepted, the second branch. The harness source isn't kept: a search of the tracker and the lane that made the proof (TR-issues) found only its two logs. So the body points to the source line as the check a maintainer can do by reading: `&tag` is the address of a local pointer variable. The two lines are labelled as recorded harness results, which check the address and length passed to extend_pcr. The body says no SKINIT boot, real or emulated, was run.
4. Disclosure. Accepted. The body ends with `Written with AI assistance: ...`, which says nobody re-ran the check by hand. The per-step models go on the proof page through the pipeline (the item's `models` field), as the brief requires.

## NON-BLOCKING
1. Opening. Accepted: it leads with the consequence, that the PCR 18 measurement omits the Multiboot2 information with the kernel and module command lines.
2. Cause and fix. Accepted: one permalink; one sentence says `&tag` points to the local variable, and a separate sentence says passing `tag` measures the intended buffer.
3. Evidence scope. Accepted: one labelled before/after fold; the build log stays on the proof page.
4. Scope and priority. Accepted: `[bug:low]` stays, and the body claims no attestation bypass. The "superseded" sentence and the comparison with secure-kernel-loader are dropped.
