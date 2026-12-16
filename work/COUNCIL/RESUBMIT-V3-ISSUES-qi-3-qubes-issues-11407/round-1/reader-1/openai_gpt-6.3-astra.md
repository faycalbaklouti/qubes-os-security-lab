1. A compromised qube can trick dom0 into booting from an SD card or second disk the user gave it. The device's code runs as PID 1 after the user unlocks the encrypted system disk.

2. Users who give a qube write access to such a device and leave it connected through reboot are affected. For SD cards, the initramfs must also contain the SD driver. Neither device is assigned to a qube by default.

3. QubesOS/qubes-core-admin-linux#255 restricts which devices LVM scans during boot. Hostonly images inherit dom0's devices file. No-hostonly images build one from the LUKS devices specified on the kernel command line.

4. Running dom0 already restricts LVM to its own encrypted container, but dracut omits that restriction from the initramfs. The signed UKI is built outside dom0, so it needs another way to identify the intended devices.

5. I'd ask whether the same card written by a qube was subsequently used to boot dom0. The report explicitly tests those steps separately. I'd also check whether the fix was boot-tested with both image types, both device types, and supported installations with multiple encrypted disks.

6. I would have skimmed these sentences:
   - “A no-hostonly initramfs built in dom0 had the driver too.”
   - “Every rebuilt image contained the devices file.”
   - “I didn't test Anti Evil Maid.”
   - “Its source suggests `anti-evil-maid-check-mount-devs` should stop this boot because the root volume isn't on dm-crypt.”
   - “Written with AI assistance: AI models found the bug, ran the tests in KVM virtual machines and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section in the rendered text. I'd open “Serial console, stock boot with the card left in” to check that the marker ran as PID 1 and the unlocked system volume was visible to it.
