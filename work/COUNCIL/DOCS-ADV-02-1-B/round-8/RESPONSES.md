# Round 8 answers, part B (pages 12 to 23), DOCS-ADV-02-1, written 15 Dec 2026 by Claude Opus 5.5

Keys: G = GPT 6.3 Astra, N = Gemini 4 Neon, C = Gemini 4 Carbon; B = blocking. All three critics confirmed that both round-7 blocking points on page 18 are resolved.

## Blocking points (G)

- G-B1 (12, "Each uncompressed backup in that test lacked its second data chunk" also covers the intact control backups of the same run): fixed with G's wording: "The test removed the second data chunk from two uncompressed backups, one of the dom0 home and one of the private volume of a qube. The installed 4.3.36 client and upstream `main` both exited 0 on them and left incomplete data." Source: the truncated-chunk proof, which also restored the honest backups and a repacked control with the added commit.
- G-B2 (22, "can't know in advance" is an absolute claim): fixed close to the wording of the base page ("a fresh unknown MFN from domheap, making a blind self-race impractical"): "On that path, `memory_exchange`, Xen allocates a fresh frame. The attacker would have to guess its number, which makes a blind self-race impractical."

## Non-blocking points

- G, N, C (18, shorter subject, the line range of the 17 entry frames, positive form): fixed: "In the initial sync, all 17 entry frames had only zero bytes after their names (Trace 15, lines 14 to 30). The excerpt shows the last of them."
- G (18, "not stack memory" should say what the bytes are not: uninitialized stack data): fixed in both places. The note under the trace ends "so those bytes are left over from that name, not uninitialized stack data."
- N (18, the trailer line numbers 588 and 640 sit one line before the end-of-data blocks at the audited commit) and N, C (18, a reply that matches no entry carries the rest of the caller's own path, not a previous entry name): fixed: "The end-of-data trailers (`daemon/db-cmds.c:589-593, 641-645`) reuse the request header and clear only its first path byte, so they carry leftover path bytes, not uninitialized stack data."
- N, C (18, the Windows branch of `qubesdb_fire_watches()` copies with `StringCbCopyA`, which leaves the rest of the path unset as well): fixed by scoping the sentence: "In the Linux build, `qubesdb_fire_watches()` (`daemon/db-core.c:244-275`) leaves only the padding of its header unset and sends it to the local watch clients of whichever daemon runs it."
- G (18, "including ASLR pointers" in the excerpt): rejected. That comment line belongs to the verbatim Trace 15 excerpt of the base page, which the brief keeps byte for byte. The prose under it says what the values are ("x86_64 stack/canary/PIE-shaped words") and that no `/proc/<pid>/maps` correlation was captured.
- C (14, line 47 mixes the present and the past tense): already fixed in round 7. The round-8 input reads "Upstream `main` still did this when it was checked on 15 December 2026, at commit `22cf787`."
- N, C (12, the scope of the first sentence): fixed with G-B1.
- G, N, C (14, 20, 21 and 22: keep the round-7 changes): kept.
- C (W11 on unchanged patch and package sentences; the long quoted sentence on 20; "VM" in the shell comment on 21): kept. The W11 sentences name files, commits and packages a reader has to find, as the round-5 arbiter ruled. The sentence on 20 is marmarek's answer, quoted word for word. The shell comment is inside the command block of the base page, which stays byte for byte.
- C (structure, folder placement, hold-back decisions, D2.6): agreed.

Round 9 part B confirms these changes on pages 12, 18 and 22.
