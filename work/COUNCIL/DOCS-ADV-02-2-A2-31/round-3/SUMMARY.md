# Council DOCS-ADV-02-2-A2-31, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md: openai/gpt-6.3-astra | 23 cuts applied, 0 not found | - | - | 48 s |
| reader 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-31/round-3/cut-31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md` (23 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Nine findings cover bugs in dom0 and Xen code that can crash or hang a daemon, or corrupt its memory." WITH "Nine bugs in dom0 and Xen can crash or hang a daemon or corrupt its memory."
- DELETE "To reduce exposure, keep `xen-scsiback` unloaded, as it is by default, and turn off audio for untrusted qubes that don't need it."
- REPLACE "Hostile verification confirmed all nine as real defects in the audited code but found no demonstrated security vulnerability under the Qubes threat model." WITH "Hostile verification confirmed all nine bugs but demonstrated no security vulnerability under the Qubes threat model."
- DELETE "They are still worth fixing, because they are memory-safety and lifecycle bugs in code that runs in dom0 or the hypervisor."
- REPLACE "Hostile verification, `objdump` of the live 6.18.64 kernel, and sanitizer harnesses that fail before the fixes and pass after them. The qrexec fix was also checked live." WITH "Hostile verification, live kernel inspection, sanitizer tests and a live qrexec test."
- REPLACE "Three items are in open pull requests or an RFC, the rest not sent, see [Upstream](#upstream)" WITH "Three items in open pull requests or an RFC; the rest unsent. See [Upstream](#upstream)"
- REPLACE "Xen's `libxenvchan` allocates its control structure without zeroing it." WITH "Xen's `libxenvchan` doesn't zero its new control structure."
- REPLACE "On `EAGAIN`, the proxy's input counter drops to `-1`, which wraps the size of a later `memmove`." WITH "On `EAGAIN`, the proxy's input counter drops to `-1`, wrapping the next `memmove` size."
- DELETE "The hostile review refuted two parts."
- REPLACE "The review confirmed one effect: a stubdomain can reliably deadlock dom0's `xenwatch` by keeping the device active across the closing state." WITH "A stubdomain can reliably deadlock dom0's `xenwatch` by keeping the device active across the closing state."
- REPLACE "A fifth finding was only a UBSAN warning. This falls below the QSB bar because Qubes OS 4.3.2 never loads `xen-scsiback`." WITH "A fifth finding was only a UBSAN warning. Qubes OS 4.3.2 never loads `xen-scsiback`, so the bugs fall below the QSB bar."
- REPLACE "`qrexec-daemon` reads one entry past its table of 256 pending calls, made worse because it leaks the slots of policy handlers killed by a signal." WITH "`qrexec-daemon` reads one entry past its 256-slot pending-call table. Policy handlers killed by a signal leak slots, making this worse."
- REPLACE "These patches apply only to trees up to `v4.3.18`." WITH "These patches apply only through `v4.3.18`."
- REPLACE "This audit has not re-tested `v4.3.20` against these cases." WITH "We haven't retested these cases on `v4.3.20`."
- REPLACE "Keep `xen-scsiback` blacklisted or unloaded, which is the default in Qubes." WITH "Keep `xen-scsiback` blacklisted or unloaded (the Qubes default)."
- REPLACE "The qrexec fix `11331a` was also verified live in `qrexec-daemon`" WITH "Live verification of `qrexec-daemon` fix `11331a`"
- REPLACE "A separate check tested for attacker control of the instruction pointer (`RIP`)." WITH "A separate check tested whether an attacker could control `RIP`."
- REPLACE "<summary>Results, proof files and commands to rerun both checks</summary>" WITH "<summary>Results, proofs and rerun commands</summary>"
- REPLACE "The first proof, `lane-08-11331-dom0-xen-devs-qrexec`, classifies" WITH "The first proof classifies"
- REPLACE "The second proof, `lane-10-11330-gui-agent-pacat-pw`, reports" WITH "The second proof reports"
- REPLACE "`#11330a` (`qubes-guid -p`) is a local-only flag (`Class B`, `0` guest reachability)." WITH "`#11330a` (`qubes-guid -p`) is local only (`Class B`)."
- REPLACE "<summary>Finding IDs, the hostile reviews and the ledger (links)</summary>" WITH "<summary>Finding IDs, hostile reviews and ledger</summary>"
- REPLACE "The IDs of the other findings are in the [master ledger of the fourth pass]" WITH "Other IDs are in the [fourth-pass master ledger]"

### Reader

1. This advisory covers nine groups of bugs in dom0 and Xen, with standalone fixes and evidence for each. The tests confirmed the bugs but didn't demonstrate a security breach under the Qubes threat model.

2. A qube can disrupt its own audio or GUI helper. Other failures can crash or hang dom0 services, leak memory or corrupt it, but some require a compromised stubdomain, a host error or a module Qubes doesn't load. Which bugs still affect current installations isn't always clear.

3. The advisory links standalone patches that correct memory handling, cleanup, bounds checks and synchronization. It identifies withdrawn patches, lists upstream submissions and gives workarounds for audio and `xen-scsiback`.

4. The standalone patches replace earlier bundles that were incomplete or contained unsafe changes. The advisory explains why each finding falls below the QSB threshold, but rarely explains why the particular implementation was chosen.

5. I'd check which findings still affect Qubes OS 4.3.2, whether the clipboard fixes in `v4.3.20` resolve the reported cases, and which results came from live systems versus sanitizer harnesses. I'd also ask whether the reliable `xenwatch` deadlock was demonstrated live.

6. I would have skimmed or skipped these sentences:
   - “ASan showed it.”
   - “Patch 10 covers neither the proxy nor `0609`.”
   - “Patch 10 doesn't touch the QMP code.”
   - “Old patch 23 touched only the audio helper.”
   - “12 December 2026: added [upstream status](#upstream) for each patch.”

7. There's no collapsed “Testing and verification” section. I'd read the visible “Fix and how it was tested” section and open the linked traces for the findings I was reviewing. I'd want to distinguish failures reproduced on a running Qubes system from those reproduced only in a harness.
