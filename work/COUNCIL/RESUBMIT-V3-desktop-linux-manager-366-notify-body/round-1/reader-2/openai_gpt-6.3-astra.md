1. This changes how `qui-devices` displays device names. It escapes them before Pango interprets the markup.

2. Not stated. I can infer that certain device names interfere with formatting, but the title doesn't say what users see.

3. It escapes device names before inserting them into Pango markup.

4. Not stated.

5. I'd check how names containing `<`, `>` and `&` appear before and after the change, whether ordinary names still display correctly, and whether any names are escaped twice.

6. None. There's only a title.

7. Yes, if available. I'd want to see the original display problem and the corrected notification on a real Qubes desktop. There's no visible testing section in the supplied text.
