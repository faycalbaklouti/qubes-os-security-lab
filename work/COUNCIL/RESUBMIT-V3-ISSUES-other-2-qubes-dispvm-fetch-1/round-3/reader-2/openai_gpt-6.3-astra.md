1. A compromised disposable can send extra files into dom0 alongside a requested download. The tool verifies the requested file’s hash and reports success even though it also saved the extra files.

2. Users fetching a single file with `--file` can receive additional files they never requested, even with `--sha256`. The files stay in the new output directory with mode 0644. The tool doesn’t execute them.

3. Not stated. The report points to PR #2 but doesn’t describe its fix.

4. Not stated.

5. I’d check whether PR #2 rejects unexpected files regardless of their order in the archive, leaves no extra files behind on failure, and preserves legitimate multi-file downloads.

6. “Written with AI assistance: AI models found the bug, ran the test in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.”

7. There’s no “Testing and verification” section here. I’d open “Decisive lines” to see the successful hash check, exit status and directory listing from the same run.
