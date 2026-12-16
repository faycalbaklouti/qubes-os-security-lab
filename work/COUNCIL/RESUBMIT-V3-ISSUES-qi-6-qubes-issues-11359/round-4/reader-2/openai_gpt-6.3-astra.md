1. This is about how dom0 handles repeated `rd.qubes.hide_pci=` boot options. Only the last one takes effect.

2. Users who specify multiple `rd.qubes.hide_pci=` options find that dom0 doesn't hide the devices listed in earlier options.

3. Not stated.

4. Not stated.

5. Is repeating the option supported? I'd check that all listed devices are hidden when the option is repeated and that a single option still works as before.

6. None.

7. Yes. I'd want to see which devices dom0 actually hides after booting with multiple options. No testing section is visible in the supplied text.
