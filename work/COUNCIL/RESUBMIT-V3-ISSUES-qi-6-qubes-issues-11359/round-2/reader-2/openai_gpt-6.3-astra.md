1. The issue concerns how dom0 handles repeated `rd.qubes.hide_pci=` options. Only the final option takes effect.

2. Users who specify multiple `rd.qubes.hide_pci=` options get devices from earlier options left visible to dom0.

3. Not stated.

4. Not stated.

5. Is repeating the option supported? I'd check whether devices from every occurrence are hidden and whether a single option listing multiple devices still works.

6. None.

7. Yes. I'd want to see which devices dom0 sees after booting with multiple options. No testing section is visible here.
