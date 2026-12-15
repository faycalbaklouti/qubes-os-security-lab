Checks `.startswith('/media/')` before calling `shlex.quote()` so USB drive labels containing spaces are accepted, preserves `sudo` for root-owned USB filesystems, and fixes the unmount error log on success (functional fix; passes `ruff` and unit tests).

Fixes #2070

Written with AI assistance.
