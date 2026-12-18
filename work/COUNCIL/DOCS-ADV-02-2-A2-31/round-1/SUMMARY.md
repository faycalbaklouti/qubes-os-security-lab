# Council DOCS-ADV-02-2-A2-31, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md: openai/gpt-6.3-astra | 27 cuts applied, 0 not found | - | - | 50 s |
| reader 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-31/round-1/cut-31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md` (27 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Nine bugs in helpers and backends that run in dom0 or Xen can crash a daemon, hang it, or corrupt its memory." WITH "Nine bugs in dom0 or Xen can crash or hang a daemon or corrupt its memory."
- DELETE "To reduce exposure, keep `xen-scsiback` unloaded, as it is by default, and turn off audio for untrusted qubes that don't need it."
- REPLACE "None of them is shown to be a security vulnerability under the Qubes threat model. Hostile verification confirmed each as a real upstream defect but placed it outside this tracker's QSB bar: it only denies service, it is in a module Qubes doesn't load, it needs an error on the host, or it stays inside one domain." WITH "Hostile verification confirmed all nine upstream defects but found no demonstrated security vulnerability under the Qubes threat model. Each falls below this tracker's QSB bar because it only denies service, affects an unloaded module, requires a host error or stays within one domain."
- REPLACE "They are still worth fixing, because they are memory-safety and lifecycle bugs in code that runs in dom0 or the hypervisor." WITH "These are memory-safety and lifecycle bugs in dom0 or the hypervisor."
- DELETE "The scsiback bug is HIGH upstream for hosts that load `xen-scsiback`."
- REPLACE "The nine bugs, with the hostile verification's limits" WITH "The nine bugs and their limits"
- REPLACE "The hostile review found that a guest alone can trigger only an abort, an unbounded leak of PulseAudio operations, a main-loop leak and a double close." WITH "A guest alone can trigger only an abort, an unbounded leak of PulseAudio operations, a main-loop leak and a double close."
- REPLACE "When setup fails, it frees an uninitialized path and buffer and unshares grants it never shared, and it leaves a blocking flag uninitialized in the root-owned `vchan-socket-proxy`." WITH "On setup failure, it frees an uninitialized path and buffer and unshares grants it never shared. It also leaves a blocking flag uninitialized in the root-owned `vchan-socket-proxy`."
- REPLACE "The hostile review refuted two parts. Qubes connects `xen-pciback` to the stubdomain (`sys-net-dm`, `sys-usb-dm`), not to the HVM. And the late-EOI use-after-free doesn't happen on normal paths." WITH "Qubes connects `xen-pciback` to the stubdomain (`sys-net-dm`, `sys-usb-dm`), not the HVM. The late-EOI use-after-free doesn't occur on normal paths."
- REPLACE "It confirmed one effect: a stubdomain can deadlock dom0's `xenwatch` every time, by keeping the device active across the closing state." WITH "A stubdomain can reliably deadlock dom0's `xenwatch` by keeping the device active across the closing state."
- REPLACE "A fifth sub-bug was downgraded to a UBSAN warning only." WITH "A fifth finding was only a UBSAN warning."
- REPLACE "This is not at the QSB bar, because `xen-scsiback` is never loaded in Qubes OS 4.3.2." WITH "This falls below the QSB bar because Qubes OS 4.3.2 never loads `xen-scsiback`."
- REPLACE "The first QMP message ID that libxl uses is fixed. So a compromised stubdomain can send its reply before libxl has flushed its own request, which hits an assertion inside the root-owned `virtxend`, a denial of service only." WITH "libxl uses a fixed initial QMP message ID. A compromised stubdomain can reply before libxl flushes its request, triggering an assertion in the root-owned `virtxend`. This only denies service."
- REPLACE "The path that discards a message by its timestamp leaks the data, 256 KiB per message." WITH "Discarding a message by timestamp leaks 256 KiB per message."
- DELETE ", and this patch no longer applies there"
- REPLACE "This audit has not re-tested `v4.3.20` against these cases." WITH "We haven't retested these cases on `v4.3.20`."
- REPLACE "Files, lines and exact mechanisms of the nine bugs" WITH "Source locations and mechanisms"
- REPLACE "## Fix and how it was tested" WITH "## Fixes and testing"
- REPLACE "All nine bugs have standalone replacement patches, built with `-Werror` and tested under sanitizers." WITH "All nine standalone patches were built with `-Werror` and tested under sanitizers."
- REPLACE "The state on 17 December 2026, from the [list of submissions](../../docs/submissions.md), the [submission manifest](../../docs/audit-completion-and-submission-manifest-2026-12-11.md) and the [accounting of unsent patches](../../docs/not-sent-accounting-2026-12-12.md#3-d-xen):" WITH "As of 17 December 2026: [submissions](../../docs/submissions.md), [manifest](../../docs/audit-completion-and-submission-manifest-2026-12-11.md) and [unsent patches](../../docs/not-sent-accounting-2026-12-12.md#3-d-xen)."
- REPLACE "A separate check asked whether these bugs could give an attacker control of an instruction pointer (`RIP`)." WITH "A separate check tested whether an attacker could control the instruction pointer (`RIP`)."
- REPLACE "What the two proofs found, the proof files and the commands to re-run them" WITH "Results, proof files and commands to rerun both checks"
- REPLACE "The first proof, `lane-08-11331-dom0-xen-devs-qrexec`, files `qrexec-daemon` as Class A1, with `0` dynamic indirect calls across the whole 4,919-instruction `.text`. It files `/dev/xen/*` as Class B: `0660 root:qubes`, local only, with `0` indirect calls across 4 `.ko` modules." WITH "The first proof, `lane-08-11331-dom0-xen-devs-qrexec`, classifies `qrexec-daemon` as Class A1 and `/dev/xen/*` as Class B (`0660 root:qubes`, local only)."
- REPLACE "To re-run them from a clone of this repository:" WITH "To rerun both checks from a clone:"
- REPLACE "On 12 December 2026 the page got an upstream status for each patch, now in [Upstream](#upstream)." WITH "12 December 2026: added [upstream status](#upstream) for each patch."
- DELETE "The old bundled patches 09, 10, 17, 23 and 25 are withdrawn, and the standalone patches above replace them."
- DELETE "The hostile verifiers were `v-m1m2`, `v-m4-kernel` and `v-w2-xen`."

### Reader

1. The advisory covers nine groups of bugs in dom0 and Xen, with fixes and evidence for each. The defects are real, but none demonstrated a security breach under the Qubes threat model.

2. A qube can crash its own audio helper or cause its GUI daemon to leak memory. A compromised stubdomain can hang dom0's `xenwatch` or crash `virtxend`. Other failures require host errors or affect configurations that Qubes doesn't use. The clipboard fixes haven't been retested against upstream `v4.3.20`.

3. The advisory identifies which configurations are affected, links standalone patches that replace withdrawn bundles, and records testing and upstream submission status. It also explains how to reduce exposure to the audio and SCSI bugs.

4. Some earlier bundles included unsafe or unrelated changes. Standalone patches let maintainers review and test each fix separately. The advisory distinguishes defects that affect ordinary Qubes installations from those that require additional conditions.

5. I'd check whether the evidence supports the claim that all nine fixes passed before-and-after sanitizer tests. I'd also ask which clipboard defects remain in `v4.3.20`, whether the pciback deadlock was reproduced live, and why the introduction counts nine bugs when several entries describe multiple distinct defects.

6. I would have skimmed these sentences:

   - “These are memory-safety and lifecycle bugs in dom0 or the hypervisor.”
   - “ASan showed it.”
   - “Patch 10 doesn't touch the proxy or Qubes patch `0609`.”
   - “Patch 10 doesn't touch the QMP code.”
   - “Old patch 23 touched only the audio helper.”
   - “The old bundles remain withdrawn: `09-xen-419`, `10-xenstored-libxenvchan`, `17-linux-pciback-scsiback`, `23-qubes-gui-daemon` and `25-qubes-core-qrexec`.”
   - “12 December 2026: added upstream status for each patch.”

7. There is no collapsed “Testing and verification” section. I would read the visible “Fixes and testing” section and open the linked traces to distinguish the live qrexec result from the sanitizer and kernel inspection evidence.
