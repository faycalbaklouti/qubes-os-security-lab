# How the L3 test packages were built

All packages were built as RPMs on the AWS build host, in Fedora containers that match the Qubes R4.3 build roots: Fedora 41 for dom0 packages and Fedora 44 for qube packages. Build dependencies came from Fedora and from the signed Qubes R4.3 `current` repository (`yum.qubes-os.org/r4.3/current/{dom0/fc41,vm/fc44}`, key `F3FA3F99D6281F7B3A3E5E871C3D9B627F3FADA4`).

Each spec was rendered from its `.spec.in` with qubes-builderv2's own `generate-spec` script (`qubesbuilder/plugins/source_rpm/scripts/generate-spec`), the source tarball was `git archive` of the tested commit, and `rpmbuild -ba` built it. The scripts are `build/build.sh` and `build/in-container.sh` in this directory. The dist tag of every test build names the PR (for example `4.3.15-1.fc44.l3pr259`), so `rpm -q` in the logs shows which build is installed.

## What "stock" and "PR" mean per component

| Component | Stock (before) | PR (after) | Why |
|---|---|---|---|
| qubes-core-qrexec | the official signed `4.3.15-1` RPMs that bare-metal host and the `fedora-44-xfce` template already had | tag `v4.3.15` (= `release4.3`, the installed version) plus the PR commit, cherry-picked without conflicts | `main` is the R4.4 branch (version 4.4.2). The changed `+`/`-` lines of #256, #257, #259 and #261 are identical to the PR heads (`git patch-id --stable` matches for #256, #257, #261; #259 differs only in context lines). For #262 the PR head's `qubes-rpc-dom0/policy.RegisterArgument` was taken byte for byte. |
| qubes-core-qubesdb | a build of `main` `ec6e8299` (tag `v4.3.4`, same as `release4.3`) | the PR head itself | the PRs are based on `ec6e8299` |
| qubes-core-vchan-xen | the official `4.2.8-1` RPM in the template | the PR head `50573168` | `main` differs from `v4.2.8` only in README and Windows build files |
| qubes-linux-utils | the official `4.3.19-1` RPMs | tag `v4.3.19` plus the two PR commits | `main` is 4.4.0; `qrexec-lib/` is the same on `release4.3` |
| qubes-app-linux-split-gpg2 | a build of `main` `c72f19ce` | the PR head `e1983c03` | |
| xen (qubes-vmm-xen) | the official `xen-libs-4.19.6-7.fc41` RPM | the official `xen-4.19.6-7.fc41` source RPM plus the PR's patch as `Patch0640` | `main` is Xen 4.22; dom0 runs 4.19.6-7. In the 4.19 branch the number 0630 is taken, so the patch file (byte-identical to the PR's `0630-...patch`) was added as 0640, after 0602. |

## Installing

Qube packages were installed with `rpm -Uvh` into throwaway template clones (`e2e-l3-t*`, cloned from `fedora-44-xfce`); AppVMs based on them were started normally.

dom0 packages were installed on bare-metal host only inside `flock /root/e2e/LOCK`, with `rpm -Uvh --oldpackage --noscripts --notriggers`, and the official signed RPMs were reinstalled right after (`swap-start.sh`, logs in `swaplog/`). The scriptlets were skipped because their only job is to restart dom0's own `qubes-qrexec-policy-daemon` / `qubes-db-dom0` service, which must not be restarted on this shared host. The code under test does not need them: `qrexec-daemon` and `qubesdb-daemon` run one process per qube, started by qubesd when the qube starts, so a throwaway qube started while the PR package was installed runs the PR binary for its whole life. Each log prints the SHA-256 of `/proc/<pid>/exe` of that daemon next to the hash of the binary inside the PR RPM. After each session `rpm -V` of the restored packages was clean.
