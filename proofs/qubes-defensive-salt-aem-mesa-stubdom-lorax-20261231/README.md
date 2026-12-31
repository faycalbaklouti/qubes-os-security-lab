# Defensive fixes for Salt, Anti Evil Maid, dummy backlight and PSU, Mesa, legacy stubdomain, lorax

This bundle fixes 11 of 13 audit findings in seven QubesOS repositories. The other two are documented below and left unpatched. Every fix is a small commit on `fix/security-hardening`, and every fix has a harness that fails on the base commit and passes on the head. Nothing was pushed or posted.

## Repositories

The base is the audited commit. The head and its tree are what `git am` makes of the patch files in `patches/`, and they match `trees.json`.

| Repository | base | head | head_tree | Commits |
|---|---|---|---|---|
| `qubes-salt` | `122ad678634bd63d54a0ef05f2a6d9ed0cdb8d9b` | `1e79816430d835cbb3bb15bd74db25a72dec6c11` | `0a40c823653d1f445c1eab5412b68f34230e32c4` | 5 |
| `qubes-antievilmaid` | `c085d776c499618cffbb4de062a43c39dd85920d` | `1f8d8c4f10d75dc3de36828fd0b5ee0345519381` | `68bda3908da3900aeb05c56933f8a01d109952e2` | 1 |
| `qubes-dummy-backlight` | `25761cb632285fb5fc73d55282ae7f5ebafa26f6` | `21ad7777c1f7f28400ea08bac101807504285ff1` | `e4963c3215b66635d62b39182966bdae05529355` | 1 |
| `qubes-dummy-psu` | `4602afb3f9aeab068dd9c7ef8834efd9be7458f8` | `f2c03e17915f17d4c210f51c9cd7530e5fd4ea7a` | `0729f00681f7d764b9834b2750cf72dd627de8b5` | 1 |
| `qubes-mesa` | `b92bb9ab35ce44b53596a3aaa42c4f5ef60f9cb0` | `64502593ad7a862b1b61a6768f2a271ffbf473c9` | `db5fcd524feb9575cbbcb0302647ea6f75b242ee` | 1 |
| `qubes-vmm-xen-stubdom-legacy` | `63ae2dadc418c53239ad7e1bb928a25f92866846` | `135532b1704543112a7e43cf44bb04d24d9a92fa` | `f34bd2208e3f448e340e6f0c5f3bc2dcbb27b778` | 3 |
| `qubes-lorax` | `9960cef2165ffea6429c7e748c66c794a7ce3ae6` | `b33720555d9d5098ac757c9d44d726a55a30e884` | `3e51858fb003c1d0ce8bad75bb098dbd86512951` | 1 |
| `qubes-rpm` (`release4.0`) | `9b89ed4c5a54100cc0d24eb2c8d80d864f5f291e` | `9b89ed4c5a54100cc0d24eb2c8d80d864f5f291e` | `7c312c22d8b99901e98ecc2c57af58226f96f623` | 0 |
| `qubes-rpm` (`release4.1`) | `c449a12e90eb8d0333c70665baf457c81e9c83f6` | `c449a12e90eb8d0333c70665baf457c81e9c83f6` | `319e57b5a85768f6ed2ee485001854c323ad760c` | 0 |

## Fixes

| Repository | What was wrong | Fix | Ships in Qubes OS 4.3 |
|---|---|---|---|
| `qubes-salt` | The UTC patch built `install_date` as `2023-11-14T22:13:20+00:00Z`, which `datetime.fromisoformat()` rejects. | Format it as `2023-11-14T22:13:20Z`, in both copies of the patch. | Yes |
| `qubes-salt` | `/etc/salt/master` and `master.d` belong to `salt`, but `salt-master` reads them as root before it drops privileges. A compromised `salt` account could set `user: root`. `%post` also ran `chown -R` as root over the `salt`-owned `gpgkeys`. | Own both by `root:salt`, read-only for the group, and `%post` fixes the owner on upgrade. The recursive `chown` is gone, because `%attr` already sets the directory. | Yes (`salt-master` is optional, not in the default dom0 or templates) |
| `qubes-salt` | `salt-master.postinst` put an unquoted `$(find ...)` on a root `chown` line, and `/var/log/salt` belongs to `salt`. A file name with spaces and an option split into several arguments. | Let `find` run `chown`, end the options before the names, and do not follow symlinks. | Yes (Debian `salt-master`) |
| `qubes-salt` | `%preun master` handled `salt-syndic.service`, and `syndic` had no `%preun`. `salt-master.init` had `2&1>` for `2>&1`, so `kill` got a stray `2` and its output was not redirected. | Use the matching unit in each `%preun`. Fix the redirect. | Yes |
| `qubes-antievilmaid` | On TPM 2.0, `validatetpm` sources `anti-evil-maid-lib-tpm2`, whose `EXIT` trap flushes the TPM. That replaced the `umount` trap of `anti-evil-maid-unseal`, and the later `trap - EXIT` dropped the flush. | `tpmcleanup()` holds the flush (a no-op on TPM 1.2), and the script runs it together with `umount`. The flush also runs when `umount` fails, and the script still exits with an error. | Yes |
| `qubes-dummy-backlight`, `qubes-dummy-psu` | `%preun` ran `%systemd_postun`, so removing the package left the services enabled. | `%systemd_preun` in `%preun`, `%systemd_postun` in `%postun`. | Yes |
| `qubes-mesa` | The vdrm patch waited for `rsp_mem_offset` without a limit, used it without a range check, took the blob alignment unchecked, left the shmem buffer unaligned, and let a huge size wrap to zero when aligned. | Wait five seconds at most. Fail the connection on an offset that leaves no room for a response in the buffer, or an alignment that is not a power of two. Align the shmem buffer and unmap the same size on close. Refuse a size that wraps. | No (`qubes-dev` only) |
| `qubes-vmm-xen-stubdom-legacy` | The stubdomain DHCP server read option bytes past the options field, echoed stack bytes in `ciaddr` for a short requested-address option, ignored the server ID when a requested address followed, and treated pad options as options with a length. | Keep every option inside its field, read addresses only from options of four bytes or more, skip pad, and require server ID and address to match. | No (`qubes-vmm-xen-stubdom-legacy` is not in 4.3) |
| `qubes-vmm-xen-stubdom-legacy` | `lwip_receive()` read the Ethernet type of a frame shorter than the header. | Drop frames shorter than an Ethernet header. | No |
| `qubes-vmm-xen-stubdom-legacy` | The Mini-OS `gntalloc` patch did not limit the page count or the notify offset, and a retried unmap passed `-1` to `gnttab_end_access()`. | Reject a zero or oversized count and an offset outside the pages, and skip grants that are already ended. | No |
| `qubes-lorax` | The `(key)` syntax raised `AssertionError` or `ValueError` for a repository URL with brackets in it. | Take the key from the last brackets only, and leave other URLs alone. | No (`qubes-lorax` is 4.2 only) |

In `qubes-vmm-xen-stubdom-legacy` the first commit changes 66 lines. Both option loops need the same bounds, so a smaller change would leave one of them open.

## Not patched

`qubes-salt`, `%py3_shebang_flags`. `salt.spec.in` strips the `-s` flag on purpose. Its comment says `-s` causes problems with `pip install`, and Salt's pip module installs into the user site. Putting `-s` back would break that, so the spec stays as it is.

`qubes-rpm`. Both branches are end of life, and Qubes OS 4.3 uses Fedora's `rpm` with `qubes-rpm-oxide`. The sources confirm the finding, and no patch was written:

- `release4.0/rpm.spec:484` has `make check || cat tests/rpmtests.log`, so a failing test suite still builds.
- The leftover `0014-RPM_NULL_TYPE-is-not-a-valid-type.patch` is not listed in `rpm.spec`. It conflicts with the applied `Patch923`.
- `release4.1` is Debian's `rpm_4.18.2+dfsg-1` import. Its byte-compile script writes the build root into Python source and filters paths with `startswith`, which also matches `/tmp/buildroot-evil` for `/tmp/buildroot`.

## What was and was not tested

`out/verify.sh` ran on a plain Ubuntu 24.04 host with gcc 13.3, `shellcheck`, `rpmspec` and Python 3.12. That host is not a Qubes OS 4.3 dom0, and no package was built with `qubes-builderv2` or installed.

- Salt, dummy backlight and dummy PSU: the real spec files go through `rpmspec -P`. The real maintainer scripts run with stand-ins for `chown`, `pidof` and `kill`. The datetime patch goes onto the real Salt 3007.15 sources, and the harness calls the changed function. No RPM scriptlet ran on a live system.
- Anti Evil Maid: the real mount, TPM and unmount part of the unseal script runs with stand-ins for `mount`, `umount` and the TPM tools. No TPM hardware or TXT boot was involved, although the repository guide asks for one.
- Mesa: the patch goes onto the real Mesa 26.3.3 sources. The harness builds the real `vdrm_virtgpu.c` with `-Wall -Wextra -Werror` and the sanitizers, once with asserts and once with `NDEBUG`. It runs against a fake virtio-gpu kernel interface. `-Wno-unused-parameter` is the only exception, as in Mesa's own build. No GPU domain was used. The maintainers should confirm the five-second wait.
- Legacy stubdomain: the real DHCP server, the real receive function and the new `gntalloc.c` run under the sanitizers. They sit on lwIP 1.3.0 with a checked signature, a minimal configuration and Mini-OS stand-ins. Xen's own lwIP configuration and a real HVM guest were not used. The DHCP server keeps five older compiler warnings and its unaligned option stores, so it builds without `-Werror` and without the alignment check. The `gntalloc` check uses a 32-bit `PAGE_SIZE`, as on an i386 Mini-OS.
- lorax: the four patches apply to the real `lorax-37.8` sources, and the real `dnfbase.py` runs with a fake `dnf` module. DNF itself did not run.

Left out on purpose:

- `lwip_receive()` also ignored the return value of `pbuf_header()`. After the length check that call cannot fail, so no extra branch was added.
- A URL that ends in `)` without a key cannot be told from a key, because the syntax has no marker. This is unchanged.
- Without brackets `gpgcheck` keeps the repository default. That is how the syntax was designed, so it is unchanged.
- `salt-master.service` still starts as root. `salt-master` reads its configuration as root and drops to `user:` itself, so only the ownership changed.
- `anti-evil-maid-seal` sets an `EXIT` trap before `validatetpm`, so it clashes the same way on TPM 2.0. That is outside the finding and left for a follow-up.

## Verify

```
out/verify.sh > out/verification.log 2>&1
```

The script rebuilds every branch from its base with `git am` and compares each commit and tree with `trees.json`. Each harness must fail on the base and pass on the head. The script also compares compiler and `shellcheck` warnings, and it ends with `ALL CHECKS PASSED`. `verification.log` is the saved run. The Salt, Mesa, lwIP and lorax tarballs need network access, and the script checks them against the checksums or signatures in the repositories.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Audit and findings | Gemini 4 Neon |
| Patches, harnesses, `verify.sh` and this README | Claude Sonnet 5.5 |
| Independent review of the finished bundle | Gemini 4 Neon, three rounds (separate sessions, after this README was written); Claude Sonnet 5.5 fixed what the first two rounds found |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, harnesses and this README from Gemini 4 Neon's findings, Gemini 4 Neon reviewed the finished bundle in three rounds, and nothing was checked by hand.
