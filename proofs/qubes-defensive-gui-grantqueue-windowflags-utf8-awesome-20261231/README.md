# Defensive fixes for the GUI daemon, the GUI agent and awesome

Thirteen small patches for three Qubes OS repositories. They fix reliability bugs in the GUI daemon, the GUI agent and the awesome integration. The worst two are a stack overflow in the GUI agent and a read past the end of two variables in the GUI daemon.

No security impact is claimed for any of them. They stay in this tracker and nothing was sent upstream.

## Patches

Each repository has its own folder under `patches/`. Apply the patches in numbered order on the base commit listed in `trees.json`. Fixes and tests are separate commits.

| Repository | Patch | What was wrong |
|---|---|---|
| qubes-gui-daemon | 0001 | `qubes-guid` read four bytes past the process ID and past the label color of every new window on 64-bit systems. |
| qubes-gui-daemon | 0002 | Tray icons stayed unmapped or at a stale position after the panel restarted. |
| qubes-gui-daemon | 0003 | A qube could not clear the attention hint of a mapped window. |
| qubes-gui-daemon | 0004 | A child window kept a transient-for property that names a destroyed window. |
| qubes-gui-daemon | 0005 | Windows entirely above the top screen edge were pulled back onto the screen. |
| qubes-gui-daemon | 0006 | Titles with characters from U+100000 to U+10FFFF showed underscores. |
| qubes-gui-agent-linux | 0001 | A stack overflow when a window has ten window state atoms and all three flags are set. |
| qubes-gui-agent-linux | 0002 | A rejected window dump stayed in the acknowledgement queue and shifted every later acknowledgement. |
| qubes-gui-agent-linux | 0003 | Valid clipboard text with characters from U+100000 to U+10FFFF was rejected. |
| qubes-gui-agent-linux | 0004 | `icon-sender` stopped on legacy icons with a mask that is not square, has eight bits or has another size than the icon. |
| qubes-gui-agent-linux | 0005 | Tests for 0003, run with `make check` in `gui-agent`. |
| qubes-desktop-linux-awesome | 0001 | A new window that was not focused got the focused border color. |
| qubes-desktop-linux-awesome | 0002 | A failing `xprop` labeled the window as dom0. |

## Verification

```
QUBES_REPOS_DIR=/path/to/checkouts sh verify.sh
```

The script applies the patches to clean clones and compares the tree hashes with `trees.json`. Then it runs each harness in `harnesses/` on the base tree and on the patched tree. A harness must fail on the base tree and pass on the patched tree. `verification.log` is the output of one run from a temporary copy of this folder.

The C harnesses build the real text of each changed function from the tree. They use `-Wall -Wextra -Werror -fsanitize=address,undefined`. Small stand-ins replace the Xlib calls, the Xorg types and the vchan header, so no Xen or Xorg development files are needed. The `icon-sender` harness imports the real script with a fake X connection. The awesome harness loads the real `qubes.lua.in` with stand-ins for the awesome modules. One more step runs the real `xprop` on a virtual X server. It confirms exit status 0 for a window without the property and 1 for a window that is gone.

Result of the logged run: `RESULT: 12 checks, every base tree failed and every patched tree passed as expected`.

I did not test built packages, a live Qubes OS system, a running `qubes-guid`, a real tray or a real awesome session. All results come from the harnesses.

## Left out on purpose

Other bundles already cover these problems:

- the stacking order of the screen locker window in `qubes-guid`
- the size limit for clipboard images
- the label property read by the i3 package
- the parser for command line properties in `qubes-guid`
- the `_XEMBED_INFO` handling in the GUI agent
- the cleared window flags after a failed property read in `qubes-guid`

The window icon receiver still has its own problems with reused window IDs and a shared icon cache. They are not part of this bundle.

## Limits

- Awesome patch 0002 raises an error when `xprop` fails. A window that disappears right after it is managed now leaves an error in the awesome log instead of a silent dom0 label.
- The agent keeps an entry in the acknowledgement queue when writing the answer fails after the checks passed. This is as before and is not part of agent patch 0002.
- `qubes-gui-daemon` has no C tests and `qubes-desktop-linux-awesome` has no tests, so only the harnesses in this folder cover their fixes.

## Review

Two reviewers from other model families read all patches without running anything. They asked to shrink two. The `icon-sender` patch now also skips an icon with a mask of another size, and a harness case covers it. The awesome error on a failing `xprop` stays, with the limit listed above.

Written with AI assistance: Gemini 4 Neon found the problems, Claude Sonnet 5.5 wrote it, GPT 6.3 Astra and Gemini 4 Carbon reviewed it.
