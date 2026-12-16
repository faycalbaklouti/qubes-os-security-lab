1. A compromised disposable can send extra files to dom0 alongside a requested download, even when the checksum passes. The fix rejects the entire transfer if any filename differs from the one requested.

2. Users downloading with `--file` can find unrequested files in their output directory. `--sha256` verifies only the requested file. The extra files stay in that directory and the tool never executes them.

3. `receive()` checks every entry name against the requested filename and deletes the staging directory on rejection, including any files already received.

4. Counting files would miss a single file with the wrong name. Checking each name catches that case too.

5. I'd check how duplicate entries with the requested name are handled, whether rejection leaves the output directory clean, and whether ordinary downloads still work with and without `--sha256`.

6. I would have skimmed the disclosure: “Written with AI assistance: AI models found the bug, wrote the patch, the tests and this text, and ran the tests on Qubes OS 4.3.2, without a manual re-run.”

7. Yes. I'd want to see the before and after results, particularly whether a rejected transfer leaves any earlier entries on disk and whether a valid download still succeeds.
