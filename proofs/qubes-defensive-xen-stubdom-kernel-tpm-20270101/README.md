# Six small fixes for Xen, the stubdomain, the kernel build and the TPM migration

Six bugs in four Qubes OS repositories, each fixed with a small patch. None of them is a security issue. No security impact is demonstrated, so all six are plain bugs.

## What breaks

| Repository | What breaks | Patch |
|---|---|---|
| `qubes-vmm-xen` | On an AMD CPU, or an Intel CPU without HWP, Xen starts with no cpufreq driver at all. | Count both driver entries, so the `xen` driver is tried after HWP. |
| `qubes-vmm-xen-stubdom-linux` | A `LD_LIBRARY_PATH` that ends in a colon makes `rootfs/gen` delete the whole staged rootfs. | Skip empty entries. |
| `qubes-vmm-xen-stubdom-linux` | `rootfs/init` waits for PulseAudio forever when it is missing or exits early, so QEMU never starts. | Give up after 6000 tries and end init with an error. |
| `qubes-vmm-xen-stubdom-linux` | A failed host ROM read drops a reference nobody took on the passed-through device. | Call `object_unparent()` on the ROM region. |
| `qubes-linux-kernel` | When the newest Fedora release ends in 0, such as 50, both scripts still pick 49. | Match `f[1-9][0-9]`. |
| `qubes-trousers-changer` | A migration that stops after the identify step leaves the TPM state in `/var/lib/tpm.migrating`, and `tcsd` starts empty. | Resume the move when the leftover directory exists. |

Each commit message in the patches gives the mechanism in full.

## Patches and trees

The patches are in `patches/`, one directory per repository. Every patch applies to the base commit below and gives the listed tree.

| Repository | Base commit | Result commit | Tree |
|---|---|---|---|
| `QubesOS/qubes-vmm-xen` | `2b5ce0da24613a60fce335a47cbf0f646e306769` | `f7273c2e0195a33c83c70e6dc15636bb4e1d0b79` | `cd7fc4c74f0afa51271ba222624743aea88b719d` |
| `QubesOS/qubes-vmm-xen-stubdom-linux` | `33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8` | `eb9b4d6c231b3c81ec75e7ba097953fdac815a46` | `4fd38b134b4ed2cc442cff12bac8cfc56c312e22` |
| `QubesOS/qubes-linux-kernel` | `869282ab7274c7b4f04c313398fea806e10ec51a` | `e84ad99bb2e882c97fce7e61461e38792a861762` | `883c10a6e6c361f857ad3284a6d5bde0ffc10d05` |
| `QubesOS/qubes-trousers-changer` | `5983773eb3624da0b7d591947d6e23dd748e61bd` | `bf78f9c5e1327bac63f89ba6eab3c1ea1cfb2777` | `645ef58413ee9e815b4fcd075a52148489e29555` |

`trees.json` lists every patch with its SHA-256 and every commit with its subject.

## How to check

Run `verify.sh`. It rebuilds each commit from its base and compares the tree, the checksums and the `git format-patch` output. Then it runs the scenario scripts in `harnesses/`.

The full output is in `verification.log` and ends with `ALL CHECKS PASSED`. The decisive lines, for the cpufreq fix:

```
PASS: qubes-vmm-xen: 'Fall back to the xen cpufreq driver without HWP' (cpufreq): the red scenarios fail on the base, the others pass
PASS: qubes-vmm-xen: 'Fall back to the xen cpufreq driver without HWP' (cpufreq): the red scenarios fail with the fix reverted
PASS: qubes-vmm-xen: the whole patch queue applies to Xen 4.22.1 without fuzz
```

The checks cover:

- Every scenario passes with the fix, and the red scenarios fail on the base and with the fix reverted.
- The changed Xen patch applies to Xen 4.22.1, and the changed QEMU patch applies to QEMU 11.1.3, both without fuzz.
- The changed scripts pass `bash -n` or `sh -n`, and ShellCheck reports no new message.
- Author and committer are the same on every commit, with equal dates, and no commit has a `Signed-off-by` or `Co-authored-by` trailer.

## What was not tested

Nothing ran on a live Qubes OS system. The scripts ran in scenario harnesses. The harness only applies the Xen and QEMU patches to the release tarballs. It does not build or boot them. The cpufreq, PulseAudio and ROM fixes therefore have no hardware run behind them.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Hunting for the bugs | Gemini 4 Neon |
| Review of the findings and the patches | Gemini 4 Neon |
| Writing the fixes | Claude Sonnet 5.5 |
| Writing this README and the chat note | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Gemini 4 Neon hunted for the bugs and reviewed them, and Claude Sonnet 5.5 wrote the fixes and the texts, with no check by hand.
