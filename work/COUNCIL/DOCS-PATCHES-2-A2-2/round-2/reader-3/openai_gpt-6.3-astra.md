1. This is an index of six proposed fixes for Qubes Windows Tools and two reference patches for Xen Windows PV drivers. It records what each fix covers, where it stands upstream and how far testing went.

2. Users of Windows qubes with Qubes Windows Tools installed can inadvertently start programs when opening URLs or files sent to the qube. Any local Windows user can run commands as SYSTEM through the qrexec pipe. The GUI agent and two PV drivers also lack bounds checks, but the consequences aren't stated. Only Admin and SYSTEM can reach the affected `xeniface` interface.

3. The fixes restrict URL schemes and length, save incoming files without launching programs, identify pipe clients and prevent callers from choosing the service account. They also correct screen grant sizes, reject invalid keycodes and add bounds checks to both drivers.

4. The pipe fixes address both client identification and account selection. For file opening, the maintainer prefers explicitly approved handlers over an extension blocklist, but the storage design remains undecided. The rationale for the other implementation choices is not stated.

5. I'd ask whether diff `02` matches the current PR and whether `03` and `04` must ship together. I'd also check whether the six fixes work in a real Windows qube, including normal file opening and qrexec use. The Wine results don't establish that. Neither driver patch has been built with the WDK.

6. I would have skimmed or skipped these sentences:

   - “Upstream PRs `01` to `06` each address one problem.”
   - “Also reported to `security@qubes-os.org` on 10 December 2026.” (Both occurrences.)
   - “On 16 December this audit sent test results for two storage options.”
   - “For the `xenbus` and `xenvbd` submodule pins of `qubes-vmm-xen-windows-pvdrivers`, see qubes-issues#11361.”
   - “marmarek closed it on 11 December 2026: "Batch hypercall series is in process of upstreaming, we'll update once it's fully there".”
   - “The unchanged original saturation bundle keeps `pc-control-proofs` reproducible.”
   - “Using `.diff` avoids counting `.patch` files twice.”

7. There's no collapsed “Testing and verification” section. I would follow the Trace 49 link in the visible Testing section to see exactly what failed before and passed after, particularly for the two pipe fixes.
