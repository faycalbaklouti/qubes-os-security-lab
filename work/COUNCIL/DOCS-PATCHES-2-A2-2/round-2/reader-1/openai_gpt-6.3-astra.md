1. The Windows GUI agent uses outdated screen dimensions after a resolution change. The patch makes it calculate the number of grant references from the same capture that allocated them.

2. Users of Qubes Windows Tools are affected. Lowering the resolution makes the agent read beyond its allocated array and report the wrong screen size. Raising it makes the agent send too few grant references.

3. `SendScreenGrants()` takes both the grant count and screen dimensions from `context->Resolution`. `StartFrameProcessing()` also updates the global dimensions to match the capture.

4. The capture owns the array and knows its actual dimensions. Reading those dimensions avoids relying on globals that can change independently. The existing `SetVideoMode()` check prevents repeated mode changes.

5. Was the maintainer’s requested change incorporated into this exact patch? I’d also want a live Windows build and tests resizing in both directions, including seamless mode. The Linux harness doesn’t exercise the real Windows worker threads.

6. I would have skimmed these sentences:
   - “The same `+` and `-` lines appear in `05-qubes-gui-agent-windows-screen-grants-size.diff`, sent as pull request qubes-gui-agent-windows#15.”
   - “The patch applies with `git am --whitespace=error` onto `QubesOS/qubes-gui-agent-windows` `origin/HEAD` (`e32cf3a072`, `v4.2.3`), as recorded in the manifest of upstream heads.”
   - “It also stacks in either order with `../../saturation/s7-windows-tools-pvdrivers/qubes-gui-agent-windows.patch`, and both orders give the same tree, `3b5fb5df58`.”
   - “Two model families reviewed the patch: both `PASS`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There’s no “Testing and verification” fold here. I would open one to check the before-and-after sanitizer results and whether the corrected grant counts were verified in both resize directions. I wouldn’t open “Review records” on a first pass.
