1. A compromised qube can write files outside the folder a user asks to fetch, including files that control what Salt runs as root in dom0. The issue describes three causes and points to PR #2 for the fix.

2. Anyone fetching a folder or copying a Salt formula from a compromised qube can have files in their dom0 home directory overwritten or unwanted files installed in `/srv/salt`. The latter can lead to code running as root at the next highstate.

3. PR #2 restricts extraction to the requested name, accepts only regular files and directories, and validates formula names.

4. The qube controls both the archive and the formula list. The existing checks neither enforce the requested extraction scope nor reliably reject unsafe archive entries.

5. I’d check that PR #2 rejects malformed archives and invalid formula names, leaves unrelated files untouched, and still handles ordinary folder transfers and legitimate formulas. I’d also want to know whether the test demonstrated root execution during highstate or only the installation of a Salt module.

6. I would have skimmed:
   - “No releases are tagged.”
   - “top.sls decides which states a highstate applies.”
   - “Written with AI assistance: the AI found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text.”
   - “No person re-ran the steps by hand.”

7. There’s no “Testing and verification” section in the rendered issue. I’d open “Decisive lines” to check the evidence for the Salt write, since the visible reproduction covers only the `.bashrc` overwrite.
