# qrexec-fuzz environment

## Hosts

| Role | Host | boot_id | Notes |
|---|---|---|---|
| Build and fuzzing | `build-host-1` (build-host-1, Ubuntu 24.04.5, 16 vCPU) | `03c1f25f-f96a-42fc-a8fb-568056a3ad7b` | campaigns pinned to cores 8-15; builds and corpus replays on 0-7 |
| Lab host | `kvm-host-1` (<host>) | `b09c74d7-8e85-44e6-8f77-eae7f8c6831a` | private nested lab `u21`, KSM on at L0 (`mem-merge=on`), destroyed 01:10 UTC |
| Lab dom0 | Qubes release 4.3.2, Xen 4.19.6-7 | `b551c517-b761-4cf1-8749-ab80aa1e3ee8` | from `/srv/e2e/base/base-20261212.qcow2` |
| Shipped versions checked | `baremetal-host-1` dom0 (read-only queries) | | `qubes-core-qrexec{,-dom0,-libs}-4.3.15-1.fc41`, `qubes-db{,-dom0}-4.3.3-1.fc41`, `qubes-libvchan-xen-4.2.8-1.fc41`, `xen-libs-4.19.6-7.fc41`; template `fedora-44-xfce`: `qubes-core-qrexec-4.3.15-1.fc44`, `qubes-db-4.3.3-1.fc44`, `qubes-libvchan-xen-4.2.8-1.fc44`, `xen-libs-4.21.2-6.fc44` |

Toolchain: Ubuntu clang 18.1.3 and LLVM 18.1.3 (libFuzzer, ASan, UBSan, `llvm-cov`).

## Sources

| Source | Commit or hash |
|---|---|
| qubes-core-qrexec `main` | `af105736920a03d5ad1baa4c0406c67578404d20` (4.4.2) |
| qubes-core-qrexec `v4.3.15` | `205db68abd6d89dff1bc03bce8ce0c88749b7248` |
| qubes-core-qubesdb `main` (= `v4.3.4`) | `ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9` |
| qubes-core-qubesdb `v4.3.3` | `aeb3c8d8486673636964bc3beb4819d981dd3920` |
| qubes-core-vchan-xen `main` | `6a629c8bd9117281cfc1d2852f27bf42fa6a2e71` (`vchan/` identical to `v4.2.8`) |
| qubes-vmm-xen `v4.19.6-7` (patch 0602) | `9fa87a4d44458fb3a8d451078ed9579ad7f2d4ff` |
| xen-4.19.6.tar.gz | sha256 `c95ead2c654b848b684b0d9d66bfb244eaa57733a8b180510d42ad7680f116a9` |
| xen-4.21.2.tar.gz | sha256 `9c5c2ad0b4ab86ddd378f60ecc5b1ed53d36b436249ba27c86831003e1281fa3` (`XEN_VERSION 4`, `SUBVERSION 21`, `.2`) |
| Fedora 44 `xen-4.21.2-6.fc44.src.rpm` | 27 patches, none touches `tools/libs/vchan` |
| qubes-builderv2 (`generate-spec`) | `12fc331b832e7384ceeba902a2af6978464857cc` |

`tools/libs/vchan/io.c` and `init.c` are byte-identical between Xen 4.19.6 and 4.21.2 (`cmp`). The Qubes
dom0 build applies patch 0602 to `io.c` (`libxenvchan_close()` only); the harness used 4.19.6 with 0602.

## Fix commits (author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned)

| Fix | Branch | Commit |
|---|---|---|
| finding-01 on `main` | `u21/process-io-stdin-buf-main` | `b62851da9e8f1ef207e153ec7b99e4fdae7e32e1` |
| finding-01 on `v4.3.15` | `u21/process-io-stdin-buf-v4.3.15` | `9d50f597713d960531d87d00b45e4cfff2dae275` |
| finding-02 on `main` | `u21/fuzz-pending-hdr` | `cf426a7e822b3defc7d4b418a71b0e87d4e1d091` |

The branches lived in throwaway worktrees on `build-host-1` (deleted at the end of the lane); the patches are in
`finding-0N/patch/` and apply with `git am`.

## Lab RPMs

Stock: the signed `4.3.15-1.fc41` RPMs from `yum.qubes-os.org/r4.3/current/host/fc41`, `rpm -K` OK against
`RPM-GPG-KEY-qubes-4.3-primary` (F3FA 3F99 D628 1F7B 3A3E 5E87 1C3D 9B62 7F3F ADA4), sha256 in
`finding-01/poc/stock.sha256`. Patched: `4.3.15-1.fc41u21k1`, built from `9d50f597` with the spec files
(`rpm_spec/qubes-qrexec.spec`, `qubes-qrexec-dom0.spec`, rendered by builderv2's `generate-spec`) in a Fedora 41
container with build dependencies from the same Qubes repository (`harnesses/rpm/`), sha256 in
`finding-01/poc/rpms.sha256`.
