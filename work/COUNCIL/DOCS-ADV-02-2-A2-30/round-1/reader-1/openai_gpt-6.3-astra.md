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
