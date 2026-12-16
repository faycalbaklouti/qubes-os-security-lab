1. `qubes-dispvm-fetch` lets a disposable send additional files into dom0 when the user requests SHA-256 verification. The title flags this as a low-priority security issue.

2. Users fetching a file into dom0 with `--sha256` can receive files they didn't request.

3. Not stated.

4. Not stated.

5. Can a compromised disposable choose the extra filenames and contents? Does the fix reject unexpected files before writing them to dom0, while still accepting the requested file when its checksum matches?

6. None.

7. Yes. I'd want to see which files reached dom0 before and after the fix, and whether a normal verified download still works. No testing section is visible in the supplied title.
