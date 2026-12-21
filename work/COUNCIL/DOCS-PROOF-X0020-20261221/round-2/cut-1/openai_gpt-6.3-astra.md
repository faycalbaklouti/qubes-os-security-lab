REPLACE "The other three runs printed the same console lines." WITH "All four runs printed identical console lines." because the fold already identifies the first run.
REPLACE "`HVM 32bit` is the name of the test environment, and the domain ran as PVH." WITH "`HVM 32bit` names the test environment. The domain ran as PVH." because the distinction matters, not the extra wording.
REPLACE "The logs of all four runs are in [`logs/`](logs/): one run in each of three boots, and a trial run on the first boot." WITH "[`logs/`](logs/) contains all four runs: one per boot and a trial on the first." because the lead already gives the boot count.
REPLACE "Intel family 6 model 173 with VMX, nested in KVM, with hardware-assisted paging" WITH "Intel family 6 model 173 with VMX and hardware-assisted paging" because the setup sentence already specifies nested KVM.
REPLACE "The rest of the setup is in the [lab notes]" WITH "See the [lab notes] for the remaining setup" because the shorter wording points directly to the supporting evidence.
REPLACE "The test didn't run on AMD, on bare metal or on Qubes OS R4.3." WITH "The test didn't run on AMD, bare metal or Qubes OS R4.3." because the repeated prepositions add nothing.
REPLACE "Model of each step" WITH "Models by step" because the shorter fold label describes the table directly.
