<!-- https://github.com/rustybird/qubes-split-dm-crypt/issues/2 -->
# Use TRESOR in-VM to protect against attacks on vRAM

From the readme:

> After detaching, the password and/or key will linger in more RAM locations than without Split dm-crypt. Until there is a way to wipe the DisposableVMs' memory, and qvm-block-split is modified not to pass the key through dom0's memory, power off your computer when memory forensics is a concern.

Could using Tresor help to mitigate this kind of attack? There are limits to Tresor's usefulness in virtualized environments but it seems like it would still bring some benefit:

> Cold boot attacks on the CPU: - on real processors registers are cleared to zero on both hardware resets and software resets ("Ctrl-Alt-Delete"). However CPU registers are currently vulnerable on virtual machines, since they are reset during simulated hardware resets but not during software resets. The authors deem this an apparent flaw in many implementations of virtual machines, but note that virtual systems would be inherently vulnerable even if this were rectified, since all registers on a virtual machine are likely to be accessible using the host system. [https://en.wikipedia.org/wiki/TRESOR](https://en.wikipedia.org/wiki/TRESOR)
