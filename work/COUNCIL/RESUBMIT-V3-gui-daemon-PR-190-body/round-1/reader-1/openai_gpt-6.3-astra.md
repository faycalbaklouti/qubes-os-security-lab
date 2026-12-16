1. Pasting a large image can shut down a qube's GUI even when the image fits within the clipboard limit. The PR raises the send buffer limit to accommodate the largest image the protocol allows.

2. Users running `main` can lose all windows belonging to the destination qube when pasting an image larger than about 10 MB. Restarting the qube restores them. `release4.3` is unaffected.

3. It adds 64 MiB to the existing 10,000,000-byte send buffer limit. This also increases how much data qubes-guid will queue for a qube that stops reading its vchan.

4. The daemon queues the entire image at once. Adding the maximum image size to the existing limit preserves the previous allowance for other queued data.

5. I'd check whether the maximum image plus protocol headers fits, and whether the increased memory use is acceptable when several qubes stop reading. I'd also check which `main` components were installed for the Qubes OS 4.3.2 test, since that release lacks image clipboard support.

6. “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.”

7. Yes. I'd want to see the same large image fail before the change and paste successfully afterward, with the destination windows still usable. I'd also look for a test near the 64 MiB protocol limit.
