1. This PR changes how `zpool import` handles qube volumes. The title labels it a medium-priority security fix.

2. Not stated.

3. It skips qube volumes during `zpool import`.

4. Not stated.

5. Which volumes does this exclude, how are they identified, and could the exclusion prevent legitimate pools from being imported? What security impact was demonstrated?

6. None.

7. Yes. I’d want to see the original failure and confirmation that legitimate pools still import. No testing section is visible in the supplied text.
