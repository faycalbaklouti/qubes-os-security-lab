1. This advisory covers a Heads firmware download that bypassed Tor, a boot option that can leave PCI devices attached to dom0, and several packaging and input-proxy bugs. It distinguishes the fixes already shipped from those still under review or kept in the tracker. None of the findings demonstrated an attack from an untrusted qube.

2. Users who repeat `rd.qubes.hide_pci=` can leave devices they intended to isolate attached to dom0. Before the Heads fix, users requesting updates over Tor could download the firmware directly, although neither current LVFS feed contains a Heads release. Users who upgraded their update qube to Debian 14 with `jcat` 0.2.5 can encounter a crash. The input proxy can free invalid memory with `--name`, and its fuzzer misses options after the first input.

3. The Heads fix passes the Whonix setting through to the firmware download. The Debian patch restores missing VM fixes, and the PCI patch makes repeated boot options work. The advisory also lists additional firmware checks and input-proxy fixes, but the exact input-proxy changes aren't stated in the visible text.

4. The Heads fix honors the user's existing routing choice. The PCI fix addresses dracut's single-value argument lookup, which discards earlier device groups. The rationale for grouping the other changes with these findings isn't stated.

5. I'd check whether the Heads detection command reliably identifies affected packages rather than just a particular source formatting style. I'd also check that the final PCI patch handles failed writes as well as repeated options, and that the Debian 14 workaround or fixed package is identified for affected users.

6. I would have skimmed these sentences:

   - “The manifest counts the Heads fix in fwupd/fwupd#11575 as contact for the fwupd patch.”
   - “It records no separate report for the Debian series or other hardening.”
   - “Standalone harnesses and static analysis covered fwupd, jcat, `qubes-pciback.sh` and the input proxy, among others.”
   - “Only a user-upgraded Debian 14 update qube crashed in container tests.”
   - “Debian 12, 13 and Whonix didn't.”

7. There is no collapsed “Testing and verification” section. I read the visible “Fix and how it was tested” section and would open the linked PCI proof because it distinguishes the final patch's reboot test from the earlier synthetic test and superseded prototype.
