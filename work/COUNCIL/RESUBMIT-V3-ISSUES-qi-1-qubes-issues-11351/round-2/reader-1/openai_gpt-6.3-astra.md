1. A compromised qube can cover the trusted window decorations that tell users which qube a window belongs to. The GUI daemon allows this because it treats an unmapped window as safe to switch to override-redirect even when the window manager still has it framed.

2. Users on default Qubes OS 4.3.2 with Xfce, and those using i3, can lose the window title and three sides of the coloured frame. Only a thin strip of the qube's colour remains visible. A working fake title bar was not demonstrated.

3. QubesOS/qubes-gui-daemon#193 prevents framed windows from switching to override-redirect, preserving their title bars and managed state.

4. A window can be unmapped and still framed. Checking whether it is mapped therefore misses the condition that makes the transition unsafe.

5. I would check that legitimate override-redirect windows, such as menus and pop-ups, still work, and that ordinary windows can still be minimized and restored. I would also check whether the fix covers both reported cases under both window managers.

6. I would have skimmed these sentences:
   - “Find it and the dom0 scripts in the [proof kit](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/kit).”
   - “The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/README.md) contains the dom0 screenshots, logs and kit.”
   - “Written with AI assistance: the AI found the bug, ran the tests on a bare-metal Qubes OS system, checked the screenshots and wrote this text.”

7. There is no “Testing and verification” section in the rendered issue. I would open it on the linked PR to check the normal-use regression tests and the results for each window manager.
