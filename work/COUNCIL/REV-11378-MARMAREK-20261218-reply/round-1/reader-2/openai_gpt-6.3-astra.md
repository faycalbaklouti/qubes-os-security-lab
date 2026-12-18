1. This is a low-priority qrexec bug. Registering an argument for a service whose name contains `+` causes qrexec to refuse subsequent calls.

2. qrexec refuses calls after that registration. Which calls fail and who is affected are not stated.

3. Not stated.

4. Not stated.

5. Does the failure affect only that service or all qrexec calls? How long does it last? I’d check the reproducer and whether the fix preserves existing service argument handling.

6. None.

7. Yes. I’d want to see which calls fail before the fix and succeed afterward. No testing section is visible in the supplied text.
