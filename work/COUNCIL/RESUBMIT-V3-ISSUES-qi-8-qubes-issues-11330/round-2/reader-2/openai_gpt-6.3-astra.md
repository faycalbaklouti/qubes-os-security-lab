1. `qubes-guid` aborts when given a cardinal list through `-p` that contains an empty element. A long list can also trigger the abort.

2. `qubes-guid` aborts for users passing either kind of list. Which real-world configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. What length triggers the abort? How should empty elements and oversized lists be handled? Do valid lists still work?

6. None.

7. Yes, if available. I’d want to see both failures reproduced and the behavior after the fix. No testing section is visible in the supplied text.
