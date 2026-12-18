1. This README explains how to run eight sanitizer tests against three Xen components in QEMU at a specific upstream revision. All eight tests fail before patching and pass afterward.

2. The unpatched code fails all eight tests. What actually goes wrong and who is affected are not stated.

3. The patches make all eight tests pass. What they change in QEMU is not stated.

4. Not stated.

5. I'd check whether Trace 50 explains each failure and whether the linked patches match the tested revision. I'd also ask how to prepare the two build trees and what paths `run-all.sh` expects.

6. I would have skimmed these sentences:
   - “They back advisory [`38-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md), [Trace 50](../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt) and the patches in [`patches/verified/qemu-upstream-master/`](../../patches/verified/qemu-upstream-master/README.md).”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. I'd open Trace 50 to see what the eight failures actually demonstrate.
