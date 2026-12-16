1. A compromised qube can send a file to a Windows qube for viewing and have Windows execute it instead. The report also describes a separate bug where the receiving service saves files outside their intended temporary directory.

2. Users of Qubes Windows Tools who approve an OpenInVM request can unknowingly run commands from the sending qube. The approval prompt doesn't show the filename. No prompt is needed if the sender uses `@dispvm` and its default disposable template is a Windows qube.

3. QubesOS/qubes-core-agent-windows#21 corrects the temporary file path and prevents received programs and scripts from running. How to preserve the usual application associations for documents remains under review.

4. Windows uses the `open` action to execute programs and scripts as well as open documents. The rationale for the particular fix in #21 is not stated.

5. I'd check which file types the fix accepts, whether ordinary documents still open in their usual applications, and whether every accepted file stays inside its temporary directory. I'd also ask whether the promptless Windows disposable case was tested.

6. I would have skimmed these sentences:

   - “The same `vm-file-editor.c` is on `main` and in `v4.2.2`.”
   - “On Linux qubes with Xfce templates, `*.desktop` files sent this way run too (QubesOS/qubes-core-agent-linux#715).”
   - “Written with AI assistance: AI models found the bug, ran the tests in a Windows 11 qube on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open the stock Windows 11 results to confirm the observed execution, then follow the proof link for the patched run and ordinary document tests.
