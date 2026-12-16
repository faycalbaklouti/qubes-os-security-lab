1. The Windows installer can run an executable from its own folder as Administrator instead of the intended program. Depending on the filename, installation either fails or reports success without installing VirtualBox.

2. This affects Windows users who launch the installer from a folder containing a stray or malicious `VBoxManage.exe` or `cmd.exe`. A browser download could put one there. The report demonstrates this on Windows 11 with UAC off and VirtualBox absent. It doesn't establish a cross-user privilege escalation under default settings.

3. PR #5 restricts executable lookup to fixed installation paths.

4. The existing lookup can select executables from the current directory or the installer's own folder. Fixed paths prevent those files from taking precedence.

5. Does this reproduce with UAC enabled? Does the fix handle supported non-default VirtualBox installation paths? I'd also check that a normal installation succeeds, an existing VirtualBox installation is detected correctly, and the `msiexec.exe` lookup is covered.

6. I skimmed the repeated results under Actual and the disclosure:
   - “The stand-in runs as Administrator.”
   - “With `VBoxManage.exe` the wizard still reports success.”
   - “With only `cmd.exe` the install fails.”
   - “Written with AI assistance: the AI found the bug, tested it on Windows 11 and wrote this text, with no manual rerun.”

7. There is no “Testing and verification” section in this issue. I'd open “Stand-in logs (two runs, UAC off)” to check the evidence for elevated execution, then look at #5 for the before-and-after results.
