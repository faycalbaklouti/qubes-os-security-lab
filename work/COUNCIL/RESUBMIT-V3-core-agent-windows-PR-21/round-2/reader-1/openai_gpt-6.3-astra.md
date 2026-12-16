1. The author tried saving a list of file handlers the first time `vm-file-editor` runs, but Windows denied the write with UAC enabled. They're asking whether QWT setup should create a machine-wide list or each user should get their own list on first use.

2. In the prototype, users with UAC enabled can't save the handler list. A PDF sent with `qvm-open-in-vm` opened in Notepad. The problem the original PR addresses is not stated.

3. The prototype tries to store the handler list under `HKLM` on first use. Neither proposed replacement has been tested.

4. QWT setup runs elevated, so it can write the machine-wide configuration. A per-user list under `HKCU` avoids that permission problem but sits outside the existing Qubes configuration.

5. How would elevated setup determine whose file associations to use, especially on a shared machine? How would users update the list when they change their default applications? I'd want to see both the initial setup and subsequent file opens tested with UAC enabled.

6. “With UAC on, vm-file-editor runs as the logged-on user with a Medium-integrity token.”

   “Written with AI assistance (prototype, tests and reply by Claude Opus 5.5, reply cut by GPT 6.3 Astra).”

7. No such section is visible. I wouldn't need one to answer the design question, but I'd open it before merging the eventual implementation.
