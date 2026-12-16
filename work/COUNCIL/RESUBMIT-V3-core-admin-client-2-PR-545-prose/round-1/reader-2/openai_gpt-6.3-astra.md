1. This fixes how backup restore reports extraction failures. A caller should be able to tell from the exit status that extraction failed.

2. The title implies that extraction can fail while the command reports success. Who encounters this and under what conditions are not stated.

3. Return a nonzero exit status when extraction fails.

4. Not stated.

5. Which extraction failures currently go unnoticed? Does the change still allow a partial restore where intended, and does a successful restore still exit zero?

6. None.

7. Yes. I'd want to see the exit status before and after a failed extraction and for a successful restore. The supplied text contains only the title.
