# Council DOCS-ADV-02-2-A2-30, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 39 s |
| reader 30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-30/round-1/cut-30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The QEMU that runs in the stubdomain of each HVM qube has memory-safety bugs in its emulated LSI SCSI controller, PCI and USB passthrough and IGD passthrough code, and the Qubes GUI buffer code has one too." WITH "Memory-safety bugs affect the emulated LSI SCSI controller, PCI, USB and IGD passthrough in QEMU, and the Qubes GUI buffer."
- DELETE "They were found by reading the source, and no complete live impact was shown."
- DELETE "No runtime workaround is verified, so the fixes are patches in this repository."
- REPLACE "The GUI buffer item, if a leak were demonstrated, would leak from the stubdomain toward dom0, not to the guest." WITH "Any GUI buffer leak would go from the stubdomain toward dom0, not to the guest."
- REPLACE "They are still worth fixing, because memory corruption inside a stubdomain is the first stage of the boundary between an HVM qube and Xen or dom0, as [the section on the stubdomain](#architectural-significance-stage-1-defense-in-depth) explains." WITH "Stubdomain memory corruption is the [first stage of an attack on Xen or dom0](#architectural-significance-stage-1-defense-in-depth)."
- REPLACE "The six findings, as source observations and not verified exploits" WITH "Six source findings"
- REPLACE "The hostile review **refuted** guest reachability: this code runs only while dom0 sets up or detaches a passthrough device." WITH "Guests cannot reach this code: it runs only while dom0 sets up or detaches a passthrough device."
- REPLACE "When a viewer reconnects, the Qubes function `double_buffer_init()` allocates a fresh 8 KiB buffer without freeing the old one or resetting its offset and count." WITH "On viewer reconnect, `double_buffer_init()` allocates a new 8 KiB buffer without freeing the old one or resetting its offset and count."
- REPLACE "The older harness in Trace 22 failed to link, and no live vchan leak was demonstrated." WITH "No live vchan leak was demonstrated."
- REPLACE "A second source-level finding suggests that a qube could make its own stubdomain abort." WITH "The source also suggests a qube could abort its own stubdomain."
- REPLACE "Like the first finding, this is unplugged at boot on default Linux HVMs." WITH "Default Linux HVMs unplug this controller at boot."
- REPLACE "The libusb host backend indexes the interface's alternate settings directly with the value the device reports, without searching the list or checking that it is not empty. This applies to USB host passthrough in `stubdom-full`." WITH "In `stubdom-full`, the libusb host backend uses the device-reported value as an index into the interface's alternate settings without searching the list or checking for an empty list."
- REPLACE "Qubes Patch `0017` maps `/dev/mem` with `MAP_ANONYMOUS`, and truncates the ROM's PCI offset to an `unsigned char`. This applies only to opt-in IGD passthrough." WITH "For opt-in IGD passthrough only, Qubes Patch `0017` maps `/dev/mem` with `MAP_ANONYMOUS` and truncates the ROM's PCI offset to `unsigned char`."
- REPLACE "Files, functions and the exact mechanism of each finding" WITH "Files, functions and mechanisms"
- REPLACE "Inside `<qube>-dm` (`sys-net-dm`, `sys-usb-dm`), QEMU runs as `UID 0` in a PV Xen domain with `XSM_DM_PRIV` target privileges." WITH "Inside `<qube>-dm`, QEMU runs as `UID 0` in a PV Xen domain with `XSM_DM_PRIV` target privileges."
- REPLACE "There is still no live run in a Xen stubdomain and no attack from a guest to the host." WITH "Neither a live Xen stubdomain run nor a guest-to-host attack was shown."
- REPLACE "A separate check asked whether these QEMU bugs could give a guest control of an instruction pointer (`RIP`). It found no path into Xen or dom0, because the QEMU of each HVM qube runs in its own unprivileged stubdomain (`PC_CONTROLLED = 0`)." WITH "The check found no path to guest control of Xen's or dom0's instruction pointer (`RIP`): each HVM's QEMU runs in its own unprivileged stubdomain (`PC_CONTROLLED = 0`)."
- DELETE "After the patches, `104/104` runs and the `-qtest` runs exit `0` with `PC_CONTROLLED = 0`."
- REPLACE "What the check found, the proof files and the command to re-run it" WITH "Results, proof files and command to repeat the check"
- DELETE "The earlier patches 13 and 15 are withdrawn, and 14 is a snapshot only."
- REPLACE "Finding IDs, the fourth-pass review and the ledger (links)" WITH "Finding IDs, fourth-pass review and ledger"
- REPLACE "The [master ledger of the fourth pass](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) has all findings of the pass." WITH "The [fourth-pass ledger](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) lists all findings from that review."

### Reader

1. This advisory describes six memory-safety findings in QEMU and the Qubes HVM stubdomain GUI buffer. It explains which configurations expose them, what the tests established, and why none qualifies as a demonstrated guest-to-host compromise.

2. Non-unplugging HVMs with SCSI disks can encounter memory corruption or a frozen controller. Default Linux HVMs unplug that controller before userspace starts. Other findings concern PCI, USB and IGD passthrough, and stale GUI buffer state after reconnect. No live guest-to-host attack or GUI data leak was demonstrated.

3. The advisory points to four replacement patches covering the LSI controller, PCI and USB passthrough, and both GUI buffer implementations. What each patch changes internally, and whether any addresses the IGD finding, is not stated.

4. The replacements compile and pass sanitizer tests that failed before the fixes. Earlier patches were withdrawn or apply only to a particular snapshot. The rationale for the individual implementation choices is not stated.

5. I'd ask for a mapping from each finding to its patch and passing test, especially for IGD and the GUI buffer. Which successful test supersedes the GUI test that failed to link? I'd also ask whether the HIGH rating for non-unplugging HVMs describes potential impact or demonstrated impact.

6. I skimmed these sentences:

   - “The hostile review verified that the VBE width stays `16000`, which is 128 MiB, not `32000` and 256 MiB.”
   - “Examples are the live-proven `#11325` (`00a`) on unpatched R4.3, `S1B-01` in Advisory 37, `S3-02` in Advisory 39, and the `xen-pciback` disconnect bug and `LIBXL-QMP-01` in Advisory 31.”
   - “The hostile verification `v-w2-qstub` checked the findings against live Qubes OS 4.3.2 (`xen-hvm-stubdom-linux-4.3.4`, QEMU `9.0.2`, `guest-sys-net.log`, `guest-sys-usb.log`).”
   - “Models used: finding and verification by Gemini 4 Neon, patches by a model the records don't name, patch review by Gemini 4 Neon, text by Claude Opus 5.5.”

7. Yes. I'd want to distinguish the successful before-and-after tests from the failed GUI test and the configuration checks. There is no collapsed “Testing and verification” section in this rendering, so I'd follow the “index and logs” link under “Fix and how it was tested.”
