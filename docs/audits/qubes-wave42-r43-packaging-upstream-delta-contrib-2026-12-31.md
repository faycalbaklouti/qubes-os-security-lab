# Wave 42: remaining packaging, upstream delta and contrib package fixes

This wave audited the last packaging repositories of Qubes OS 4.3, the upstream commits of 23 to 31 December and five contrib packages. It found no QSB-eligible security boundary break in a default Qubes OS 4.3.2 install and published 49 tracker-only defensive commits in three verified proof bundles.

The fixes cover a Salt date format and root-owned configuration, a lost TPM flush in Anti Evil Maid, and bounds checks in the Mesa and legacy stubdomain code. They also cover a `resize-rootfs` regression on `main` and host crashes in the virtio-gpu stack. The rest are filters, hooks and key checks in the bridge-device, tunnel, Split Git and keyring packages. We submitted nothing upstream.

## Scope

Three audit tracks read the code and checked each finding against the code, the tools it runs with and real data.

| Audit track | Findings | Repositories with commits |
|---|---|---|
| Remaining packaging and old repositories of the 114 official 4.3 components | 13 | `qubes-salt`, `qubes-antievilmaid`, `qubes-dummy-backlight`, `qubes-dummy-psu`, `qubes-mesa`, `qubes-vmm-xen-stubdom-legacy`, `qubes-lorax` |
| Upstream commits of 23 to 31 December in 25 active `QubesOS/*` repositories | 5 | `qubes-core-agent-linux`, `virglrenderer`, `qubes-virtgpu-host`, `qubes-wl-cross-domain-proxy`, `linux-next` |
| Contrib packages of the 4.3 contrib repository | 6 | `qubes-core-admin-addon-bridge-device`, `qubes-core-agent-linux-addon-bridge-device`, `qubes-tunnel`, `qubes-app-split-git`, `securedrop-workstation-keyring` |

With the first track, every one of the 114 official 4.3 component repositories has now been audited.

Most of this code is not in a default install. `salt-master` is optional, and the legacy stubdomain, `lorax` and Mesa are not part of 4.3.2. The virtio-gpu host stack and `linux-next` are for the next release. The five contrib packages are opt-in, and the bridge-device fixes apply to open rewrites, not to `master`. The one regression, from [QubesOS/qubes-core-agent-linux#694](https://github.com/QubesOS/qubes-core-agent-linux/pull/694), is on `main` and not on `release4.3`.

A repository without a commit is not proven clean. It only means the audit found nothing that this wave could fix with a test.

## Bundle 1: Salt, Anti Evil Maid, dummy packages, Mesa, legacy stubdomain and lorax

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-salt` | 5 | The UTC patch gives a date that `datetime.fromisoformat()` accepts. `/etc/salt/master` and `master.d` belong to `root:salt`, so the `salt` account cannot change what the root service reads. The Debian `chown` no longer splits file names into options. `%preun` uses the matching unit, and the `2>&1` redirect is right. |
| `qubes-antievilmaid` | 1 | On TPM 2.0 the TPM flush is no longer lost when the script replaces its `EXIT` trap. |
| `qubes-dummy-backlight`, `qubes-dummy-psu` | 2 | `%preun` runs `%systemd_preun`, so removing the package stops the services. |
| `qubes-mesa` | 1 | The vdrm patch stops waiting after five seconds, checks the response offset, the blob alignment and the buffer size, and refuses a size that wraps to zero. |
| `qubes-vmm-xen-stubdom-legacy` | 3 | The DHCP server keeps every option inside its field. `lwip_receive()` drops frames shorter than an Ethernet header. The `gntalloc` patch limits the page count and the notify offset. |
| `qubes-lorax` | 1 | A repository URL with brackets no longer raises an exception. |

Proof bundle: [qubes-defensive-salt-aem-mesa-stubdom-lorax-20261231](../../proofs/qubes-defensive-salt-aem-mesa-stubdom-lorax-20261231/README.md), also as a [folder at commit 98bd3cf](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/98bd3cfbb4b383f59c6ca2bc13c989ac1b8d6d09/proofs/qubes-defensive-salt-aem-mesa-stubdom-lorax-20261231). It holds 13 commits in 7 repositories, the patches, the harnesses and the verification log. `trees.json` lists 8 repositories, and the two `qubes-rpm` branches in it have no commit.

## Bundle 2: resize-rootfs, virtio-gpu host, Wayland proxy and kernel

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-core-agent-linux` | 1 | `resize-rootfs` uses `/dev/xvda` in an AppVM or DispVM, reads the sizes from sysfs and `sfdisk -d`, and gives up after 60 seconds instead of waiting for ever. |
| `virglrenderer` | 1 | A dmabuf smaller than the shmem mapping is no longer mapped, descriptor 0 is accepted, and a failed `mmap()` leaves no `MAP_FAILED` behind. |
| `qubes-virtgpu-host` | 2 | Monitor privacy mode sends scale events only to the outputs that saw another scale. One commit adds tests. |
| `qubes-wl-cross-domain-proxy` | 6 | The login profile uses `id -u` and sets `XDG_RUNTIME_DIR`. A blob of size 0 or a failed read no longer leaks a GEM handle. The memfd of a copied blob is sealed. A malformed message closes the channel. Two commits add tests. |
| `linux-next` | 3 | A command that the virtqueue rejects is freed and returns its error. A linear DMA allocation of size 0 fails. `virtio_mmio_xen_disconnect()` stops the device in every state. |

Proof bundle: [qubes-defensive-resize-rootfs-virtgpu-wlproxy-linuxnext-20261231](../../proofs/qubes-defensive-resize-rootfs-virtgpu-wlproxy-linuxnext-20261231/README.md), also as a [folder at commit 504960a](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/504960aa6944cbf2249227708e64f6389f5a1d22/proofs/qubes-defensive-resize-rootfs-virtgpu-wlproxy-linuxnext-20261231). It holds 13 commits (10 fixes and 3 test commits), the patches, the harnesses and the verification log.

## Bundle 3: bridge-device, tunnel, Split Git and keyring

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-core-admin-addon-bridge-device` | 6 | A bridge in `ask-to-attach` mode asks first, and only bridges that the backend publishes are attached. The `required` mode is allowed. IP, netmask and MAC options are checked before they reach QubesDB. A bridge of dom0 shows as attached, and a bridge no longer has the interface of a block device. |
| `qubes-core-agent-linux-addon-bridge-device` | 7 | `harden-bridge` stops on the first failed step, and `publish-bridge` does not publish an unhardened bridge. ICMPv6 router messages are matched through extension headers, VLAN tagged frames are dropped, and the forward rule covers every hardened bridge. A `pre-up.d` hook runs before NetworkManager brings the bridge up. |
| `qubes-tunnel` | 4 | The WireGuard drop-in filters the four hook options, `SaveConfig` and `Table` without regard to case. The firewall drops input from the `qtunnel` interface. All DNS servers reach `qtunnel-connect`. The RPM keeps the service enabled on upgrade. |
| `qubes-app-split-git` | 3 | `verify_tag()` rejects data after the signature block. `git.Fetch` takes only an object id. A tag must be a tag object. |
| `securedrop-workstation-keyring` | 3 | The purge and the import of the key run in one timer. `make prepare` replaces the downloaded file. The key checks read each key with the machine-readable output of gpg and look at revocation and subkeys. |

Proof bundle: [qubes-defensive-contrib-bridgedevice-tunnel-splitgit-keyring-20261231](../../proofs/qubes-defensive-contrib-bridgedevice-tunnel-splitgit-keyring-20261231/README.md), also as a [folder at commit 3f30919](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/3f309194f379193928ef2177762a2c41191f0d92/proofs/qubes-defensive-contrib-bridgedevice-tunnel-splitgit-keyring-20261231). It holds 23 commits, the patches, the harnesses and the verification log.

## Verification

Each bundle has a `verify.sh` that applies the series to clean clones, compares every tree with `trees.json` and checks that the new checks fail without the fixes and pass with them.

| Bundle | Check | Result |
|---|---|---|
| 1 | Shell, Python and `rpmspec` harnesses for Salt, Anti Evil Maid, the dummy packages and lorax, and C harnesses for Mesa and the legacy stubdomain, built with AddressSanitizer and UBSan against stand-ins and the real upstream sources. Mesa and the stubdomain test drivers use `-Werror`. The DHCP server builds without `-Werror` and without the alignment check, and `gntalloc.c` builds without `-Werror`. | Each harness fails on the audited commit and passes with the fixes. `verify.sh` ends with `ALL CHECKS PASSED`. |
| 2 | Shell harnesses, C programs that link virglrenderer or compile the kernel functions with both sanitizers, and the Rust tests, run on the base tree and on the patched tree | Exactly the checks in `expected-base-failures.txt` fail on the base tree, and all of them pass with the fixes. The Rust tests also run with the fixes reverted. |
| 3 | Harnesses for the five packages, run with the real `nft`, `gpg`, `gpgv`, `rpmbuild`, `dpkg-buildpackage` and systemd | 73 of 114 cases fail on the base commits, and all 114 pass with the fixes. |

Nothing ran on a Qubes OS system, and no package was installed in a dom0 or a template. No harness used a GPU, Xen, a TPM or a virtio-gpu device. Each harness runs the real functions or scripts against stand-ins for what they call. No commit has a `Signed-off-by` line.

## Observations without a patch

| Observation | Why there is no patch | Evidence |
|---|---|---|
| `%py3_shebang_flags` in `qubes-salt` strips the `-s` flag. | The spec removes it on purpose, because `-s` breaks `pip install` into the user site. | The comment in `salt.spec.in`. |
| `qubes-rpm` `release4.0` masks a failing test suite and keeps a conflicting patch, and `release4.1` filters the build root with `startswith` in `brp-python-bytecompile`. | Both branches are end of life, and 4.3 uses Fedora's `rpm` with `qubes-rpm-oxide`. | Read from the sources. No run. |
| `resize-rootfs` runs the filesystem resize tool on every boot. | [QubesOS/qubes-core-agent-linux#694](https://github.com/QubesOS/qubes-core-agent-linux/pull/694) chose this on purpose, and the tools do nothing when the filesystem has full size. | The PR text and the script. |
| The virtio-gpu driver frees its command pool while the backend may still map the grants. | The backend has to unmap them first, and that cannot be tested without Xen. | Read from the code. No run. |
| The `linux-next` patch does not unwind the fence and `from_host_pending` after a rejected command. | A larger change that needs a virtio-gpu device to test. | Read from the code. No run. |
| `virglrenderer` still treats the first large dmabuf of a context as the shmem. | The Mesa patch of this work in progress relies on that. | The bundle README. |
| The admin extension of the bridge device has no `device-pre-assign` check. | `qubes-core-admin` adds the assignment before it fires that event. | Read from the code. No run. |
| The key script of the SecureDrop keyring already fails on the shipped key, and two primary keys of `sd-qubes-builder` are expired. | The shipped key expires inside the 180 days the script requires. Both the 180-day window and the two expired keys are key rotations, not code bugs. | The Scope section of the bundle README. |
| wg-quick matches option names without regard to case. | The filter follows that, and the source was read, not run. | The wg-quick source. |

The bundle READMEs list further smaller items.

## Result

No exploit was run and no security impact is claimed. The three tracks found no QSB break for a default Qubes OS 4.3.2 install, and each commit is a functional or hardening fix.

Some findings touch a trust boundary in code that is optional or not shipped. A `salt` account can edit configuration that a root service reads. A guest can send the host a one-page dmabuf that makes the virtio-gpu host process crash. A VPN provider's WireGuard file can run `PostUp` commands as root. A bridge in `ask-to-attach` mode was attached without a question. Each of these needs a package that a default install does not have, or code that is not released, and none was run on a Qubes OS system.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in the remaining packaging repositories and the contrib packages | Gemini 4 Neon |
| Bug finding in the upstream commit delta | Gemini 4 Carbon |
| Patches, tests, harnesses, bundle texts and this report | Claude Sonnet 5.5 |
| Review of Bundle 2 while it was written, two rounds | Gemini 4 Neon, Gemini 4 Carbon |
| Review of Bundles 1 and 3, three rounds each | Gemini 4 Neon |
| Review of Bundle 2, two rounds | Gemini 4 Neon |
| Review of this report, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and this report, and both Gemini models reviewed the work, without hand checks.
