# replace-ips edge cases behind Whonix/qubes-whonix#10

The tests ran the real qubes-whonix IP rewrite script as root against nine edge cases. They compare upstream `replace-ips` at `f4176a7` with a version of the fix (patch md5 `e9788c86`). On upstream, 4 of the 9 cases were safe. The script rewrote root-owned files through a symlink, a symlinked directory and a hard link, hung on a FIFO, and left a root-owned file that isn't valid UTF-8 empty. With the fix, all 9 were safe and an ordinary user file was still updated.

The runs used a container, not a Whonix VM. The live test on a Whonix-Workstation qube is in [Whonix__qubes-whonix__11](../Whonix__qubes-whonix__11/README.md), and the test of the current PR branch in [Whonix__qubes-whonix__11-v3](../Whonix__qubes-whonix__11-v3/README.md).

## Result

| Case | Upstream `f4176a7` | With the fix |
|---|---|---|
| Symlink to a root-owned file | root file rewritten | root file unchanged |
| Directory in the path is a symlink to a root-owned directory | root file rewritten | root file unchanged |
| FIFO | hung and was killed (`rc=-9`) | skipped, `rc=0` |
| Root-owned file that isn't valid UTF-8 | left empty (`len=0`), `UnicodeEncodeError`, `rc=3` | unchanged (`len=26`), `rc=0` |
| Hard link to a root-owned file | root file rewritten | root file unchanged |
| Ordinary user file | updated | updated |
| File descriptors after a success | no leak | no leak |
| File descriptors after a rejection | no leak | no leak |
| Missing path | skipped | skipped |
| Summary line | `4/9 safe`, `rc=1` | `9/9 safe`, `rc=0` |

The fixed script also skips config files that symlink to other files inside `/home`. The log calls this a behaviour change, not a security property.

## Files

- [`qubes-whonix-edges-prefix.txt`](qubes-whonix-edges-prefix.txt), 911 bytes: the run on upstream `f4176a7`.
- [`qubes-whonix-edges-a3patch.txt`](qubes-whonix-edges-a3patch.txt), 1034 bytes: the run with the fix.

Only host names, addresses and instance IDs would be replaced for publication.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
