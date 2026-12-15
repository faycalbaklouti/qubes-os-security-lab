# RESPONSES, council EXP-U56-F01-WRITER-README round 1 (prose)

RESULT was incomplete with no valid critique: GPT 6.3 Astra ended after its opening line (no sections, no verdict), and Gemini 4 Neon and Gemini 4 Carbon timed out at 900 s. Nothing to answer from this round.

Changes since this round's input, carried over from the mail council (EXP-U56-F01-WRITER round 2, GPT 6.3 Astra) where the same sentences appear in the README:

- The leak is conditional: "Usually that event belongs to the guest itself. When another PV vCPU ran in between, the guest gets the event data of that vCPU."
- `#DB`, NMI and `XFD_ERR` values are marked as code reading; only page-fault addresses were observed. "Never memory contents" removed as a stated observation.
- Intel versus AMD: the runs used an emulated Intel CPU with `fred=1` (tech preview there); AMD, where FRED is fully supported and on by default, wasn't tested; by the code the path is the same.
- R4.4 dom0 test count: "64 of 250,000 returns carried a non-zero value, and the 32 values the test recorded were all dom0 addresses" (was "64 dom0 addresses").
- Wine and dosemu examples removed; the sentence now points at the second phase of the one-vCPU test.
- Qubes paragraph: configuration facts, the stub domain reaches dom0 and not just its own target, observed result in the emulator, "It wasn't tested on an installed Qubes OS system with FRED hardware."
- Added after this round's input: the published-steps run of the dom0 test, the provenance of the recovered dom0 files and the hash note; code fences tagged (render check 0 errors, 0 warnings).

Round 2 runs on the revised README with a shorter context file.
