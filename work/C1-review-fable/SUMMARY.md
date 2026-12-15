# Lane C1: second review of nine submitted pull requests

Reviewer: `anthropic/claude-fable-5-2`, 12 Dec 2026. Nothing was posted, pushed or mailed. GitHub was only read.

Three pull requests should be changed before a maintainer spends time on them. The other six are sound and have only small remarks.

| # | Pull request | Head reviewed | Verdict | Strongest evidence |
|---|---|---|---|---|
| 1 | QubesOS/qubes-antievilmaid#49 | `934af7ec` | **FAIL** (incomplete) | harness with real script code and real ext4 labels; live dom0 initramfs read |
| 2 | QubesOS/qubes-builderv2#272 | `55773257` | PASS_WITH_NITS | harness, real script, real gpg |
| 3 | QubesOS/qubes-builderv2#273 | `988b6b6a` | PASS_WITH_NITS | container, real Makefile target, real Qubes keys |
| 4 | QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 | `400dd3cb` | PASS_WITH_NITS | live Salt render in the lab dom0 |
| 5 | freedomofpress/securedrop-workstation#2071 | `9f772685` | PASS_WITH_NITS | harness, real function and shell; upstream CI |
| 6 | QubesOS/qubes-core-admin#1016 | `09163b4f` | **FAIL** | harness with real processes; live latency measurement |
| 7 | QubesOS/qubes-core-admin-linux#253 | `6b501059` | PASS_WITH_NITS | real kmod, live dom0 facts |
| 8 | mirage/qubes-mirage-firewall#241 | `143f3e05` | PASS_WITH_NITS | reproducible build, hash match |
| 9 | mirage/qubes-mirage-firewall#242 | `84ea88fa` | **FAIL** | reproducible build, source and history reading |

Full head and base hashes, test lists and log paths are in `verdicts.json`.

## The three that need work

### 1. antievilmaid#49: correct, but one more place uses the label, and `find` is not shipped

The label check and the mount options do what the description says. An ext4 label such as `aem/../../../lib` comes back from `lsblk` unchanged, the old prefix test accepts it, and the base seal code then mounts the stick on `<root>/lib`. The new `validlabel` rejects it and accepts everything the installer can create.

Two things are missing.

`anti-evil-maid-install` reads the old label from the device and runs `mv "$AEM_DIR/$OLD_LABEL" "$AEM_DIR/$LABEL"` without checking it. With a stick labelled `../../../etc`, a first install (or an install with a new suffix) moves `/etc` into `/var/lib/anti-evil-maid/`. `logs/aem-49-harness-3-install.log` shows it with the real lines of the script in a fake root, and shows the one-line fix keeping `/etc` in place while a normal rename still works.

The new symlink check in `anti-evil-maid-unseal` calls `find`, which `module-setup.sh` does not install into the initramfs. On the 4.3 dom0 `find` happens to be there, because `fips-crypto-policies` pulls in dracut's `fips` module. A Fedora 37 dracut image does not have it. Without `find` the check prints an error and lets the copy go ahead.

Both fixes together are two lines: `suggested/antievilmaid-49-followup-on-top-of-pr-head.diff`. The project's shellcheck job passes with them.

### 6. core-admin#1016: healthy callers now time out, and the patch is far larger than the change

The pile-up is real and the PR stops it. With a clock qube that never answers, 40 callers leave 40 stalled `qrexec-client` processes at the base commit and one at the PR head.

The problem is the single 10 second budget. It covers the wait for the lock as well as the call to the clock qube, and callers are served one at a time. So with a healthy clock qube, later callers fail once the queue is longer than 10 seconds:

| Callers at once | One call takes | Base: got the time | PR: got the time |
|---|---|---|---|
| 30 | 0.3 s | 30 | 28 |
| 60 | 0.3 s | 60 | 27 |
| 30 | 0.6 s | 30 | 14 |

This matters because every running qube asks for the time at the same moment after resume from suspend (`suspend-post.d/qvm-sync-clock.sh` in the agent). A qube that loses keeps its pre-suspend clock until the 6 hour timer. In the lab dom0, which is nested and busy, one dom0 to `sys-net` call took 1.1 to 1.5 seconds, and whole `qubes.GetDate` runs took between 1.3 and 20.7 seconds. Bare metal is faster, but the margin is thin.

`suggested/core-admin-1016-on-top-of-pr-head.diff` gives the lock its own 60 second budget and keeps 10 seconds for the call (+8/-4). With it all callers succeed in every case above, the PR's ten tests still pass, and a stalled clock qube still holds only one `qrexec-client`.

The second objection is size: +596/-58 for a lock and a timeout. About 130 lines in `qvm-sync-clock` only change quote style, and 343 lines of tests are appended to `rpc_import.py` with a second import block halfway down. `suggested/core-admin-1016-minimal-alternative-against-base.diff` gets the same results in the harness with +34/-4. It has no unit test, so it is an illustration of the size, not a replacement.

Smaller points: the description says 9 tests, there are 10, and `codecov/project` is red on the PR. The exhaustion itself has still never been run anywhere; the description should not read as if it had.

### 9. mirage-firewall#242: eight changes in one PR, one of them undoes an upstream decision

The PR head builds reproducibly to the hash it commits (`78935fec...`), and it is byte-for-byte the tracker's patch 07.

It cannot be reviewed as it stands. The title names two fixes. The diff (+558/-185, 8 files) also adds a NAT owner table of about 200 lines, changes how vifs are added and removed, rewrites `Dao.read_rules` (new `policy=accept` support, deny-all on any unknown key), changes DNS request matching, and rewrites the Salt install script. The repository has no tests, so all of it has to be checked by reading. I did not verify the NAT owner table line by line.

One change is a policy reversal. `Rules.from_client` now drops every packet from one client to another. Upstream removed exactly that hard-coded drop in 2020 (commit `87df5bd`) so that the sender's Qubes firewall rules decide. Nobody from the project has answered on issue #238 whether they want it back.

The description also quotes the OpenBSD 7.6 bare-metal run as a test of this PR. That run booted `53d154ce...`, which is this patch plus the `shared-memory-ring` patch. No live trace exists for the PR-head binary.

Suggested first piece of a split: `suggested/mirage-242-split-1-specialtarget-dns-proto-only.diff`, the `specialtarget=dns` with `proto=` fix alone (+32/-27 in `rules.ml`, plus the hash file). It builds with the project image to `29154ad1...`, which the diff records in `qubes-firewall.sha256`. It was only built, not booted.

## The six that are sound

**builderv2#272.** The path and symlink leak is real (hash and size of any readable file end up in the signed buildinfo) and the check stops it. Output for a normal buildinfo is identical under dash and bash, and re-signing works. One change is not in the description: a listed file that was not copied out is now a hard error, where the base wrote a truncated list and exited 0.

**builderv2#273.** The description's table reproduces exactly on rpm 4.20.1 and rpm 6.0.2: unsigned, wrong-key, Fedora-key and tampered template packages are accepted at the base commit and rejected at the head, and a correctly signed one passes. The real Qubes 4.3 release key and community templates key work with the exact command. Not mentioned: private ISO builds with an unsigned template repository now fail, and any imported key is accepted for any template.

**mgmt-salt-dom0-virtual-machines#101.** Real Salt in the lab dom0 fails to render the base pillar for `!!`, `!<hash>` and `*`, and renders all of them at the head. The trade-off (an empty dom0 password now means a locked account in the GUI qube) is stated in the description.

**securedrop-workstation#2071.** Labels with a space, an apostrophe or shell characters are refused at the base and exported correctly at the head; a path outside `/media` is still refused. The diff also switches the decode from ASCII to UTF-8, which fixes non-ASCII labels but is not in the description. The description mentions `sudo`, which the diff does not touch. No test was added.

**core-admin-linux#253.** The modprobe ordering claim holds with real kmod. The live dom0 shows why the udev rule exists: `xen-gntalloc` is loaded inside the initramfs, which will not contain the new file until it is rebuilt. That rule has never been run by anyone; only its syntax was checked. The test file sits in `vmupdate/tests` and makes up 130 of the 150 added lines.

**mirage-firewall#241.** Small and in the style of `my_dns.ml`. Rebuilt to the committed hash. The generated `main.ml` seeds the generator before `Unikernel.start`, so the new call at start-up is safe. The description still says it was not built, and it conflicts with #242 in `qubes-firewall.sha256`.

## What I could not test

- No real Anti Evil Maid boot with a TPM, and no end-to-end `anti-evil-maid-install`.
- No `qb` run with a build executor: not the sign stage (#272), not `installer init-cache` in the builder image (#273), no ISO build.
- Only the first 4 MiB of two real template packages were fetched, so their header signatures were checked but not their payload digests.
- The Salt states were rendered, not applied; no GUI qube was created.
- No real vault qube, USB drive or `udisksctl` for #2071, and the project's own pytest suite was not run locally (upstream CI ran it).
- No grant-page exhaustion and no real suspend and resume for #1016.
- The udev rule and the `%post` scriptlet of #253 were not run on a dom0; the package was not built.
- Neither Mirage unikernel was booted. No packet-level check of #242.
- The lab dom0 was only read. It is nested and its host was loaded (about 20), so the timings from it are pessimistic.

## Files

Everything is under `/srv/qubes-lab/runs/completion-20261212/C1-review-fable/` on AWS.

- `verdicts.json`: one record per pull request with hashes, defects, nits, tests and log names
- `logs/`: output of every test
- `suggested/`: four diffs (follow-up for #49, two for #1016, first split piece for #242)
- `*.sh`, `*.py`, `*.cmd`: the test scripts as run
- `src/`: clones with the PR heads as branches `pr-<N>` and the suggestions as branches `c1-*`
