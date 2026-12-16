1. This reports a security issue in paranoid backup restore. A restored qube can retain the `backup-restore-mgmt` tag.

2. Users restoring backups in paranoid mode can end up with a restored qube that still has the management tag. The security consequences are not stated.

3. Not stated.

4. Not stated.

5. Under what conditions does the tag survive, what permissions does it grant, and does the proposed fix preserve normal restore behavior?

6. None.

7. Yes. I'd want to see the tag on the restored qube before the fix and confirm it's absent afterward. No testing section is visible here.
