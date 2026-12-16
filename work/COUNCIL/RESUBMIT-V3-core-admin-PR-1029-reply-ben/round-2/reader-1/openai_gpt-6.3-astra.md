1. The author proposes fixing HVM net qube changes in both libxl and the Linux stubdomain. They ask whether to report the libxl bug upstream or have Qubes carry a patch.

2. When someone changes a running HVM's net qube, the stubdomain keeps its network interface on the old net qube. The user-visible consequence isn't stated.

3. The proposed libxl change would add and remove matching network interfaces in the stubdomain whenever it does so in the guest. The stubdomain would bridge the new interface and serve the new gateway.

4. libxl already mirrors PCI hotplug operations. The stubdomain needs libxl to provide the new interface, and it currently gets its gateway only at boot.

5. How will the stubdomain receive the new gateway? I'd check that switching net qubes removes the old interface, that disconnecting and reconnecting works, and that both changes pass the original reproducer together.

6. “Yes, I'd like to do both.”

7. There's no “Testing and verification” section in this reply. I'd open one on the eventual PR to see whether the two changes work together.
