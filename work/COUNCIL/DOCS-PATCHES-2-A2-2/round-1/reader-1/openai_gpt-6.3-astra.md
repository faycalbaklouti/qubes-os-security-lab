1. The Windows GUI agent uses stale screen dimensions when sharing a resized desktop with `qubes-guid`. The patch makes it use the dimensions of the capture that allocated the grant references.

2. Users of the optional Qubes Windows Tools are affected. Lowering the resolution makes the agent read past its allocated array and report the old dimensions. Raising it makes the agent send too few grants. The visible effect on the user's desktop is not stated.

3. `SendScreenGrants()` gets both the grant count and the dimensions from `context->Resolution`. `StartFrameProcessing()` updates the global dimensions to match the capture.

4. The capture owns the grant array, so its dimensions determine how many references are available. Using those dimensions avoids relying on globals that can change independently.

5. I'd ask whether the maintainer's requested change is included and whether the patch builds and works in a Windows HVM. I'd want to see both resize directions and seamless mode tested with the actual Windows worker threads. The Linux harness can't establish that seamless mode never loops.

6. I would have skimmed these sentences:

   > The sanitizer test uses the actual source.

   > The identical `+` and `-` lines appear in `05-qubes-gui-agent-windows-screen-grants-size.diff`, sent as pull request qubes-gui-agent-windows#15.

   > It also stacks in either order with `../../saturation/s7-windows-tools-pvdrivers/qubes-gui-agent-windows.patch`, and both orders give the same tree, `3b5fb5df58`.

   > Two model families reviewed the patch: both `PASS`.

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section. I'd read the visible “Applying and testing the patch” section to understand what the sanitizer test proves. I wouldn't open “Review records” to answer that question.
