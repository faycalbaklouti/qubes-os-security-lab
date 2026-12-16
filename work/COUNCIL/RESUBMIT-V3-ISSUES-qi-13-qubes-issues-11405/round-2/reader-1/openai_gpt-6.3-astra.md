1. The Windows “Copy to other qube” command follows directory links when copying a folder. It can copy files the user didn't select or fail to finish when a link points back to a parent directory.

2. Users forwarding a folder received from a Linux qube can encounter either problem. In the reported test, the extra files came from the original sender's own incoming folder. The parent link left the sender running after 15 seconds without delivering anything.

3. A test build skips directory symlinks and junctions. It copies the remaining files without warning the user that it omitted the links.

4. Skipping links prevents the sender from traversing them. Why skip them rather than preserve them or refuse the copy is not stated. The issue explicitly asks maintainers to decide.

5. I'd ask whether silently omitting links is acceptable and whether Windows should match the Linux sender's behavior. I'd also check Windows-created symlinks and junctions, since the reported tests covered only links received from Linux.

6. I would have skimmed these sentences:
   - “It sends a `qubes.Filecopy` stream with the entries you give it.”
   - “The link case was never ported from the Linux sender, which left a "FIXME: symlink" comment and a disabled `S_ISLNK` block.”
   - “Written with AI assistance: AI models found this bug, ran the test on a Qubes OS 4.3.2 system with a Windows 11 qube and wrote this text, and nothing was checked by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines of the run: installed build and test build (patched)” to compare the received files and check how the test established that the sender was still running.
