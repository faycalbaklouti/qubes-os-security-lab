# Council DOCS-PROOF-XEN-GATES-SOL, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 1 cuts applied, 0 not found | - | - | 214 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 194 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-XEN-GATES-SOL/round-2/cut-docs.patch` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The suite did not run to completion."

### Reader

1. This adds a new proof directory (`proofs/xenproject__xen__x86emul-pextr-vpcmpestri/`) documenting two correctness bugs in Xen's x86 instruction emulator observed with a userspace harness against native Intel hardware. Emulated register-destination `PEXTRB`/`PEXTRW` (and `VPEXTRB`/`VPEXTRW`) leave stale upper bits in the destination register instead of zero-extending, and emulated 32-bit `VPCMPESTRI`/`VPCMPESTRM` honor `VEX.W=1` instead of ignoring it. The patch includes a summary README, focused test traces from Xen staging and a Qubes-packaged Xen 4.22.0 build, and an upstream `test_x86_emulator` transcript that stops early on an unrelated EVEX `vmovq` failure.

2. Nothing in `faycalbaklouti/qubes-os-security-lab` itself is stated to be broken. In Xen's x86 emulator, two things go wrong: emulated byte and word register extracts run the memory form in a stub that writes only one or two bytes before writing back four bytes, leaving stale upper bits in the destination register (for example `0xdeadbe42` instead of `0x42`), and emulated 32-bit `VPCMPESTRI`/`VPCMPESTRM` keep `VEX.W=1` in the stub and return the wrong index/carry flag or mask (`ECX=1, CF=1` instead of `ECX=16, CF=0`; `XMM0=0xfffe` instead of `0`). Separately, an upstream `test_x86_emulator` case for EVEX `vmovq` fails because it initializes `%xmm11` while its encoded store reads `%xmm1`. For whom this goes wrong in practice: not stated (the README says only that these are userspace instruction-result mismatches and that no running guest or security impact was tested).

3. The change adds four new files under `proofs/xenproject__xen__x86emul-pextr-vpcmpestri/`:
   - `README.md`, summarizing the two emulator mismatches, linking to `x86_emulate.c` and `test_x86_emulator.c` on Xen staging `779c0514aa27`, describing the test setup, folding four summary lines in a collapsed block, noting limits, and listing the AI models used.
   - `staging.txt`, containing environment headers, native 32-bit hardware checks, and focused test and control results on Xen staging `779c0514aa27`.
   - `qubes-build.txt`, containing a shortened focused-test trace (2 of 14 `PEXTR` cases, the `PEXTR` summary, 4 `VPCMPESTR` cases, and the `VPCMPESTR` summary) attributed to Xen 4.22.0 with Qubes packaging at `9b0525df4bcc`.
   - `upstream-suite.txt`, containing 172 lines of output from Xen's `test_x86_emulator` suite up to the EVEX `vmovq` failure.
   It does not add a fix, harness source code, build/run commands, or an index entry in `proofs/README.md`.

4. Not stated. The patch does not explain why it relies on a userspace-only harness without committing the harness source or reproduction commands, why `qubes-build.txt` drops most test and control lines, why it includes the unrelated `upstream-suite.txt` failure, or why no fix or guest test was included.

5. Before merging, I would check or ask:
   - **Why `qubes-build.txt` is truncated and lacks version provenance:** The README claims the focused traces omit only run headers and internal labels, yet `qubes-build.txt` omits 12 of the 14 `PEXTR` failure lines, the entire 32-bit guest mode section, and all 12 control lines while still printing `14/14` and `controls_ok=8` / `controls_ok=4`. It also records no Xen version, Qubes packaging commit (`9b0525df4bcc`), repository name, compiler, or CPU inside the file. I would ask for the complete `qubes-build.txt` output with build metadata and a link or repo name for `9b0525df4bcc`.
   - **Where the harness source, test inputs, and build/run commands are:** Unlike other proof folders in this repository, there is no source code, script, or command showing how the harness links Xen's emulator objects, how the native 32-bit hardware check was built and run, or what inputs (`XMM0`, `XMM1`, `imm8`, initial destination register) produced the reported `VPCMPESTRI`/`VPCMPESTRM` and `PEXTR` outputs. I would ask to add the harness and exact reproduction steps so the traces can be independently verified.
   - **Clarification of the affected encodings and `VEX.W` mechanism:** In `staging.txt`, legacy `66 0f c5` and VEX `0f c5` `PEXTRW` actually matched hardware as controls, whereas the README describes `PEXTRB`/`PEXTRW` broadly across seven encodings without distinguishing which opcodes fail (`0f3a 14/15` and EVEX `0f c5`) or noting whether 64-bit destination registers (`REX.W=1`) were checked. For `VPCMPESTRI`/`VPCMPESTRM`, I would ask to explain briefly what `VEX.W` selects (64-bit vs 32-bit explicit length registers) instead of only saying "with the test inputs."
   - **Build provenance and purpose of `upstream-suite.txt`:** `upstream-suite.txt` has no build or commit header, and the README does not say which Xen build produced it, whether the suite stopped before reaching any existing `PEXTR`/`VPCMPESTR` tests, or why this separate upstream test bug belongs in this proof folder.
   - **Qubes OS 4.3 relevance and repository indexing:** The proof tests Xen staging and Xen 4.22.0 (Qubes packaging), without stating whether Qubes OS 4.3's shipped Xen 4.19.x is affected or tested, whether this is linked to any upstream Xen report or issue, or whether `proofs/README.md` should be updated to index this folder.
   - **External links and provenance wording:** Verify that the three GitHub permalinks to `xen-project/xen` at `779c0514aa27b5d6dc996d39f4c333fde9fa49fd` point to the exact code described; check whether "Council review" should be replaced with plain external-reader wording; and check why the same model (`Neon`) is listed for both the source checks/harness/tests and the review step rather than having an independent model family check the harness and technical claims.

6. Sentences from `README.md` I skimmed or would have skipped:
   - "The tests ran on December 22, 2026, with GCC 13.3.0 and KSM off."
   - "The upstream emulator suite logged 159 passes and 11 skips before stopping at a separate EVEX `vmovq` failure."
   - "That test case sets `%xmm11`, but its encoded store reads `%xmm1`."
   - "The suite transcript is unchanged."
   - "These tests show instruction-result mismatches in userspace."
   - "Models used: Neon is `ai-gateway/gemini/gemini-4-neon` and Sol is `openai/gpt-6.2-sol`."
   - "Written with AI assistance: the models ran the diagnostic tests, checked the retained output against the source logs, and wrote and reviewed this page."

7. There is no "Testing and verification" collapsed section in this text; the testing information is in the visible "What was tested" section, and the only collapsed block is titled "Native 32-bit results and focused test totals". I would not open that collapsed block on a first pass because the visible paragraphs directly above it already state the native 32-bit results and the exact failure and control totals (14/14, 4/4, and 12 controls), and when verifying the evidence I would open the linked `staging.txt` and `qubes-build.txt` logs directly rather than a folded summary.
