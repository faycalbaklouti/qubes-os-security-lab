1. This is a small allocation fix in `xside` for cardinal values supplied through `-p`. Each value should occupy the size of a C `long`.

2. Not stated.

3. Allocates `sizeof(long)` bytes per cardinal value.

4. Not stated.

5. I’d check what size the current code allocates, what Xlib expects for 32-bit properties on 64-bit systems, and whether multiple cardinal values are handled correctly.

6. None. Only the title was visible.

7. Yes. I’d want to see what fails before the fix and whether the resulting property contains the expected values. No testing section was visible.
