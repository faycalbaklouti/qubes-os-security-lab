1. Anti Evil Maid accepts a USB partition label that lets the sealing service build paths outside its intended directories. The reporter reproduced this in a Fedora VM with an emulated TPM, without booting Qubes OS.

2. AEM users with a stick carrying the malformed label see no secret at boot. If they unlock the disk anyway, the sealing service mounts the stick over `/usr/lib` and writes the freshness token to `/var/lib/secret.fre`.

3. QubesOS/qubes-antievilmaid#49 adds label validation to the seal, unseal and install scripts.

4. The existing check accepts anything beginning with `aem`. The sealing service uses the remaining characters to construct paths, so checking the label prevents an invalid suffix from reaching those paths.

5. Which labels does the fix allow? Does it preserve existing installations with valid custom labels? I'd also check that a rejected label prevents both the mount and the token write, and that normal sealing and unsealing still work on Qubes OS.

6. I would have skimmed these sentences:
   - “main has the same code.”
   - “AEM accepts the label at boot.”
   - “The sealing service later mounts the stick over /usr/lib and writes the freshness token to /var/lib.”
   - “The test VM was set up like dom0 for AEM: a LUKS2 root, swtpm, and two emulated USB sticks, sealing to PCRs 0 and 13.”
   - “Written with AI assistance: AI models found the bug, ran the test in a VM and wrote this text, and nobody checked it by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines from the stock boot” to see whether the trace confirms the mount over `/usr/lib` and the token write after unsealing failed.
