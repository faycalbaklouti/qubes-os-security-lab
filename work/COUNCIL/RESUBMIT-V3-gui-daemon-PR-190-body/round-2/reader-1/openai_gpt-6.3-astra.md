1. Pasting a valid clipboard image can disconnect a qube from the GUI because qubes-guid's send buffer is smaller than the images the protocol allows. The patch increases the buffer limit so a full image fits alongside other queued data.

2. On `main`, users who paste an image larger than about 10 MB into a qube lose all its windows until they restart the qube. Both qubes-guid and the GUI agent exit. `release4.3` is unaffected.

3. It raises the limit on queued outgoing data from 10,000,000 bytes to about 77 MB by adding 64 MiB.

4. The daemon queues the entire image at once. Adding the protocol's maximum image size preserves the existing allowance for other queued messages.

5. I'd check whether the largest permitted image fits with its message headers and an existing backlog. I'd also check the memory cost in dom0 when several qubes stop reading their vchans at once.

6. “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.”

7. Yes. I want to see how the `main` image clipboard was tested on Qubes OS 4.3.2, given that `release4.3` lacks the feature, and whether the test confirmed that the pasted image arrived intact.
