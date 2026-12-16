1. Qube Manager rejects dots in two places even though they're valid in qube names. This fixes editing suggested clone names and searching for qubes by their full names.

2. Users cloning a qube with a dot in its name can't edit the suggested name while keeping the dot. Users searching for such a qube can't enter its full name because the search box ignores dots.

3. It adds `.` to the allowed characters in both validators.

4. Both validators exclude a valid character. Qube Settings needs no change because its name field is disabled and the rename dialog has no validator.

5. I'd check that both fields accept dots, that editing the suggested clone name works without replacing it, and that searching treats dots literally. I'd also check that the validators still reject invalid characters.

6. I would have skimmed these two sentences:
   - “Replacing the preselected name works.”
   - “Written with AI assistance: a user reported the bug, and an AI model wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.”

7. Yes. I'd want to see that the tests exercised actual typing and editing in both widgets, since accepting a complete name alone wouldn't prove that the editing problem is fixed.
