# QubesOS/qubes-core-agent-linux#709: no systemd reload from qubes-mount-dirs (live test)

**Result: the PR does what it says on a live Qubes OS 4.3.2 system (bare metal), installed from the built RPMs.**
With the stock agent, every qube boot had one `Reload requested from client ... ('systemctl') (unit
qubes-mount-dirs.service)` in PID 1's journal. With the PR there was none, and the unit states, mounts,
custom-persist flags and `/home` were the same.

| Boot of a throwaway AppVM | Stock 4.3.48 | With #709 |
|---|---|---|
| A: normal boot, reloads requested during boot | 1 (`qubes-mount-dirs.service`) | 0 |
| B: custom-persist on, only `/usr/local` persistent: reloads | 1 | 0 |
| `qubes-mount-dirs` result | active, success, exit 0 | active, success, exit 0 |
| Unit states (`systemctl list-units --all`, `dev-disk-by*` left out) | - | identical to stock in A and B (`logs/s709-unit-diff.txt`) |
| Mounts A / B | `/rw`, `/home`, `/usr/local` from `/dev/xvdb` / `/home` not mounted (as configured) | same |
| Writing to `~/` as user | works | works |

## What was tested
- PR head tested: `594b7e6f0f964319c77fb28802acf3287ff936c4`, cherry-picked onto `v4.3.48` (clean; the 4.3
  `mount-dirs.sh` has the same `daemon-reload` line at the end, replaced by `exit 0` as in the PR) and built as
  `qubes-core-agent*-4.3.48-1.l4pr709.fc44` RPMs, installed with `dnf upgrade` into a template clone
  (`logs/template-install.txt`). `vm-systemd/mount-dirs.sh` therefore differs from the PR head file only by the
  lines that already differ between `main` and `release4.3` (`backport-equivalence.txt`).
- Script: `logs/s709.sh` (boot A, then custom-persist with `custom-persist.usrlocal=/usr/local`, boot B).
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, VM kernel 6.18.66-2, KSM off, dom0 boot_id `ef0697c8`.

## Not covered
- Debian templates (only Fedora 44 here) and the template drop-in linked into `/rw` case the PR describes.
- Boot time: one boot each, 4.93 s vs 5.03 s (A) and 5.27 s vs 4.81 s (B) from `systemd-analyze`; not a
  benchmark, and not a claim of this PR.
