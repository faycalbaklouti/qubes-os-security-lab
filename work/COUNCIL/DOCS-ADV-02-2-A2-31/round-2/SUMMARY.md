# Council DOCS-ADV-02-2-A2-31, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 43 s |
| reader 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-31/round-2/cut-31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md` (22 cuts applied, 0 not found in the text).

### Cuts

- DELETE "To reduce exposure, keep `xen-scsiback` unloaded, as it is by default, and turn off audio for untrusted qubes that don't need it."
- DELETE "They are still worth fixing, because they are memory-safety and lifecycle bugs in code that runs in dom0 or the hypervisor."
- DELETE "| Shown by | Hostile verification, `objdump` of the live 6.18.64 kernel, and sanitizer harnesses that fail before the fixes and pass after them. The qrexec fix was also checked live. |"
- REPLACE "When `pacat-simple-vchan` in `qubes-gui-daemon` reconnects, it doesn't zero the pointers it freed, and it closes the QubesDB watch descriptor twice." WITH "On reconnect, `pacat-simple-vchan` leaves freed pointers nonzero and closes the QubesDB watch descriptor twice."
- REPLACE "The use-after-free and double free also need the PulseAudio stream to end while it is still being created, or a QubesDB or out-of-memory failure on reconnect." WITH "The use-after-free and double free also require stream termination during PulseAudio setup or a QubesDB or out-of-memory failure on reconnect."
- REPLACE "Xen's `libxenvchan` allocates its control structure with `malloc()` instead of `calloc()`." WITH "Xen's `libxenvchan` allocates its control structure without zeroing it."
- REPLACE "Patch 10 doesn't touch the proxy or Qubes patch `0609`." WITH "Patch 10 covers neither the proxy nor `0609`."
- DELETE "The hostile review refuted two parts."
- REPLACE "And the late-EOI use-after-free doesn't happen on normal paths." WITH "The late-EOI use-after-free doesn't occur on normal paths."
- REPLACE "The review confirmed one effect: a stubdomain can reliably deadlock dom0's `xenwatch` by keeping the device active across the closing state." WITH "A stubdomain can reliably deadlock dom0's `xenwatch` by keeping the device active across the closing state."
- REPLACE "The live 6.18.64 `xen-scsiback.ko` has a crash on a zero-size scatter list, an 8-byte read past the end of a page, a double fetch of a length from the shared page, and a use-after-free on disconnect." WITH "The live 6.18.64 `xen-scsiback.ko` crashes on a zero-size scatter list, reads 8 bytes past a page, fetches a shared-page length twice and uses freed memory on disconnect."
- REPLACE "Discarding a message by timestamp leaks 256 KiB per message." WITH "Each timestamp rejection leaks 256 KiB."
- REPLACE "This audit has not re-tested `v4.3.20` against these cases." WITH "We haven't retested these cases on `v4.3.20`."
- REPLACE "In Xen, the grant-table function `get_paged_frame()` doesn't refuse a writable mapping of a read-only or ioreq-server page." WITH "Xen's `get_paged_frame()` allows writable mappings of read-only or ioreq-server pages."
- REPLACE "## Fix and how it was tested" WITH "## Fixes and tests"
- REPLACE "The evidence is hostile verification (`v-m1m2`, `v-m4-kernel`, `v-w2-xen`), `objdump` of the live `6.18.64` kernel, and ASan/UBSan harnesses that fail before each fix and pass after it" WITH "Evidence includes hostile verification, `objdump` of the live `6.18.64` kernel and ASan/UBSan harnesses that fail before each fix and pass afterward"
- REPLACE "A separate check tested whether an attacker could control the instruction pointer (`RIP`)." WITH "A separate check tested for attacker control of the instruction pointer (`RIP`)."
- DELETE "After the fixes, all subtests pass with `PC_CONTROLLED = 0`."
- REPLACE "The second proof, `lane-10-11330-gui-agent-pacat-pw`, files its result as Class A1 / B / C:" WITH "The second proof, `lane-10-11330-gui-agent-pacat-pw`, reports Class A1 / B / C:"
- REPLACE "In it, `#11330a` (`qubes-guid -p`) is a local command-line flag only (`Class B`, `0` guest reachability)." WITH "`#11330a` (`qubes-guid -p`) is a local-only flag (`Class B`, `0` guest reachability)."
- REPLACE "The `pipewire-qubes` `qdb_watch_source` unload use-after-free is local teardown inside one qube only (`Class B`)." WITH "The `pipewire-qubes` `qdb_watch_source` use-after-free occurs only during unload within one qube (`Class B`)."
- REPLACE "The qrexec items are `QREXEC-01` and `QREXEC-02`, and the libxl QMP item is `LIBXL-QMP-01`." WITH "qrexec: `QREXEC-01` and `QREXEC-02`. libxl QMP: `LIBXL-QMP-01`."

### Reader

1. This advisory covers nine bugs in Qubes and Xen components that can cause crashes, hangs, memory leaks or memory corruption. It explains why none demonstrated a security breach under the Qubes threat model and links to individual fixes and test results.

2. A qube can disrupt its own audio or GUI daemon. A compromised stubdomain can hang device management in dom0 or crash `virtxend`. Other failures require host errors, affect a module Qubes doesn't load or stay within one domain. The practical effect of the qrexec table overread on users is not stated.

3. The advisory identifies standalone patches for all nine findings, distinguishes them from withdrawn patches, and records which fixes went upstream. It also gives workarounds for audio and `xen-scsiback`.

4. Separate patches let maintainers take individual fixes without carrying unrelated or unsafe changes from the withdrawn bundles. The severity reflects what the tests demonstrated on Qubes, rather than the worst possible impact on other Xen configurations.

5. I'd check four things before merging:
   - Does the `pciback` patch fix the demonstrated `xenwatch` deadlock, the potential use-after-free, or both?
   - Does “live” for `scsiback` mean the installed module was inspected or that someone loaded it and reproduced the failures?
   - Does the clipboard finding still apply to `v4.3.20`? The opening says all nine defects were confirmed upstream, but that release hasn't been retested.
   - Does each patch have evidence supporting the blanket claim that all nine passed sanitizer tests before and after the fix, with the expected failure before?

6. I would have skipped these sentences:

   > ASan showed it.

   > Patch 10 covers neither the proxy nor `0609`.

   > Patch 10 doesn't touch the QMP code.

   > Old patch 23 touched only the audio helper.

   > 12 December 2026: added [upstream status](#upstream) for each patch.

   The patch history is already collected under “Fixes and tests.” The ASan sentence doesn't say which failure the sanitizer caught.

7. There is no “Testing and verification” fold. I'd read “Fixes and tests” and open the relevant logs to distinguish failures reproduced on a running Qubes system from those demonstrated in sanitizer harnesses. I'd open the control-flow results only if I needed to assess the security classification.
