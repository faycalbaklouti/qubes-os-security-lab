REPLACE "When the resolution increases, it sends too few grants." WITH "At higher resolutions, it sends too few grants." because the preceding sentence establishes the resolution change.
REPLACE "Qubes Windows Tools are opt-in, and this sits outside the Qubes security bulletin bar, in" WITH "Qubes Windows Tools are opt-in. This falls below the Qubes security bulletin threshold. See" because the advisory link needs no extra introduction.
REPLACE "The evidence is a sanitizer test bound to the real source." WITH "A sanitizer test used the real source." because the shorter sentence preserves the evidence type.
DELETE " for `800x600`" because the sentence already gives the new resolution.
REPLACE "It reads past the end of `context->GrantRefs`" WITH "It reads past `context->GrantRefs`" because the sanitizer output already identifies the array boundary.
DELETE " and announces the stale dimensions to `qubes-guid`" because the opening sentence already states this consequence.
REPLACE "At `2560x1440` after an increase," WITH "After resizing up to `2560x1440`," because this states the direction and resolution together.
DELETE "The same `CAPTURE_CONTEXT` allocated `context->GrantRefs`." because the lead already explains that the capture allocated the array, and the preceding section names the context.
REPLACE "when the requested mode matches `g_ScreenWidth` / `g_ScreenHeight`" WITH "when the requested mode matches both globals" because the preceding section names both globals.
REPLACE "The identical `+` and `-` lines appear in" WITH "The same `+` and `-` lines appear in" because “same” expresses the comparison more simply.
REPLACE "The single-threaded test changes the globals mid-call to simulate another thread's update." WITH "It changes the globals mid-call to simulate another thread's update." because the preceding sentence already identifies the harness as single-threaded.
REPLACE "Check the file with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`." because the heading already explains the command's purpose.
