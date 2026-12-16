1. Qubes OS 4.3 honors only the last `rd.qubes.hide_pci=` option on the dom0 kernel command line. The linked fix makes repeated options work like a single comma-separated list.

2. Users who specify PCI devices in separate options leave the earlier devices bound to their normal dom0 drivers, even though they asked to hide them.

3. QubesOS/qubes-core-admin-linux#251 reads every occurrence of the option. Both devices bound to `pciback` after rebooting with the fix.

4. The suspected cause is that dracut’s `getarg` returns only the last occurrence, while `getargs` returns them all.

5. I’d check whether repeated options are intended to accumulate, whether existing comma-separated lists still work, and whether mixing the two forms works. I’d also ask why the reproduction advises against choosing a disk controller when the example shows `ahci`.

6. “The same code is on `main`.”

   “Written with AI assistance: AI models found the bug, tested it on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section in the rendered issue. I’d open the linked proof to check the post-fix output and regression tests. The visible trace already establishes the original failure.
