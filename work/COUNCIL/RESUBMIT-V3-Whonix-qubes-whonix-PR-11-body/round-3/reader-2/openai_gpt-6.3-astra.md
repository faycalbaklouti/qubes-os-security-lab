1. This is a low-priority bug fix in `replace-ips`. It changes how the program opens configuration files under `/home`.

2. Not stated.

3. It adds `O_NOFOLLOW` when opening configuration paths under `/home`, so the open fails if the final path component is a symbolic link.

4. Not stated.

5. Which configuration files are affected? Are symlinks currently supported for any of them? What happens when `open()` fails?

6. None. The title is the only text shown.

7. Yes. I'd want to see the original failure and confirm that ordinary configuration files still work. No “Testing and verification” section is visible.
