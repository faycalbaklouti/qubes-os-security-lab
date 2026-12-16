# Kernels 7.3.9, 6.18.68 and 6.12.122: removing the XSA-544 and XSA-546 patches drops no fix (15 December 2026)

On 15 December 2026, Qubes OS removed its own copies of the XSA-544 and XSA-546 patches from the three kernel branches of qubes-linux-kernel, with the note "Already included upstream". The three branches now build upstream kernels 7.3.9, 6.18.68 and 6.12.122, which contain all four December Linux fixes, XSA-544 to XSA-547.

The removed XSA-544 patches came from our pull request [QubesOS/qubes-linux-kernel#1426][pr1426], merged on 10 December. None of the eight Xen advisories of 15 December has a Linux patch ([record of those advisories][xsa15]).

## What was shown

| Branch | Kernel | Reverts, merged in | Upstream tag |
|---|---|---|---|
| `main` | 7.3.9 | `18a5b15` (XSA-544) and `0e2a15b` (XSA-546), in `869282a` | `v7.3.9` at `d88db0afbbce` |
| `stable-6.18` | 6.18.68 | `3c5360d` and `ada3d61`, in `bca48be` | `v6.18.68` at `a3c82e3f4eda` |
| `stable-6.12` | 6.12.122 | `7a05b74` and `5d1d6b9`, in `5c1ab40` | `v6.12.122` at `d55bde465369` |

All five patches apply in reverse and fail forward on all three tags. Each tag's history contains every fix:

| Advisory | Fix | `v7.3.9` | `v6.18.68` | `v6.12.122` |
|---|---|---|---|---|
| XSA-544, patch 1 | xen/events: take xenbus device reference for events | `5c1bc78775` | `32f2d674c0` | `16c47eb5ad` |
| XSA-544, patch 2 | xen/blkback: avoid freeing xenbus-device before end of use | `17982623c0` | `2f5d0c6f88` | `fe8d74082f` |
| XSA-545 | xen/pciback: fix config space access validation | `6e96eea17a` | `9c77dbde5e` | `97fed5b967` |
| XSA-546 | xen-netback: serialise multicast filter list updates across queues | `5b8278bd00` | `9d9c2bcfca` | `74f80df37c` |
| XSA-547 | xen-netback: reset the hash configuration when the control ring goes away | `3aa9fd6ae6` | `b3ac1cb3df` | `a030d0a7f5` |

The first pass applied each patch in reverse on each tag ([log](logs/upstream-tags-check.txt)). The re-check repeated the patch checks and read the commits from each tag's history ([log 05, lines 238 onwards][log05], [log 10, lines 106 to 131][log10]). It also read the revert commits and their message ([log 04, lines 900 to 1090][log04]).

## How to check

```sh
git clone --depth 1 --branch v6.18.68 https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git
cd linux
curl -sO https://xenbits.xen.org/xsa/xsa546-linux.patch
git apply --check -R xsa546-linux.patch && echo "reverse-applies: the fix is in v6.18.68"
```

These commands ran as written on 16 December and printed the last line ([log][howto]). Find the other patches on [XSA-544][x544], [XSA-545][x545], [XSA-546][x546] and [XSA-547][x547].

## What was not tested

- The kernel packages built from these branches weren't downloaded, installed or booted. The check covers the upstream tags and the packaging branches.
- The check verified presence only, not run-time behavior.

## Files

- [logs/upstream-tags-check.txt](logs/upstream-tags-check.txt): the first pass on 15 December at 12:48 UTC, with the revert commits of the three branches and the results on each tag.
- The re-check logs are in the [record of the 15 December advisories][xsa15]. Their lines `error: unable to normalize alternate object path` come from a missing reference clone on the build host and don't change the results.

Only the lab hostname changed in the output, to `build-host`.

[pr1426]: https://github.com/QubesOS/qubes-linux-kernel/pull/1426
[xsa15]: ../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md
[log04]: ../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/04-inspect-details.txt#L900-L1090
[log05]: ../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/05-verify-remaining.txt#L238
[log10]: ../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/10-final-checks.txt#L106-L131
[x544]: https://xenbits.xen.org/xsa/advisory-544.html
[x545]: https://xenbits.xen.org/xsa/advisory-545.html
[x546]: https://xenbits.xen.org/xsa/advisory-546.html
[x547]: https://xenbits.xen.org/xsa/advisory-547.html
[howto]: ../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/how-to-check.log

Models used: first checks by GPT 6.3 Astra and Gemini 4 Neon, verification by Gemini 4 Neon and Gemini 4 Carbon, the 16 December check and this text by Claude Opus 5.5.
