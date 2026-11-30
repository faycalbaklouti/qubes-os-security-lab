# Backports to the Qubes 4.3 release line

| Patch | Applies to | What it holds | Evidence |
|---|---|---|---|
| [`qubes-gui-daemon-v4.3.19.patch`](qubes-gui-daemon-v4.3.19.patch) | `qubes-gui-daemon` tag `v4.3.19` (`git am`) | The first two commits of [`../qubes-gui-daemon.patch`](../qubes-gui-daemon.patch): freeing discarded clipboard replies, and the clipboard request lifetime fix without the image clipboard parts (4.3 has no image clipboard). | Each commit's own test fails on the code before it and passes after it: [maintainer re-run](../../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/r4e-reverify.log) |

The main [`patches/`](../) folder holds patches for each repository's current upstream branch: the default branch, except the Xen packaging patch, which targets `release4.3`, the branch Qubes 4.3 ships.
