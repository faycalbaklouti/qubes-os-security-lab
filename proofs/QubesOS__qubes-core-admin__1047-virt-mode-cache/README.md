# qubes-core-admin#1047: dom0's virt_mode keeps its first read

Ben Grande asked on [QubesOS/qubes-core-admin#1047](https://github.com/QubesOS/qubes-core-admin/pull/1047#discussion_r4985994086) to cache dom0's `virt_mode`. The previous head read `/sys/hypervisor/guest_type` on every access. This branch keeps the first successful read in dom0's `AdminVM` object, as `start_time` keeps its `/proc/uptime` value. qubesd has one such object, so it reads the file once per process. dom0's mode changes only with a reboot, which restarts qubesd. A failed read still gives an empty string and isn't kept.

Only the first two commits changed. The ten later commits have the same patches, authors, dates and messages as the PR head ([range-diff](results/unit/range-diff-vs-pr-head.txt)). Ben's "Cache libvirt device nodes" matches his fe4b39ea from #855 by author, date, message and patch-id ([series check](results/unit/series-check.txt)).

| | |
|---|---|
| Branch head | `9ee53b7c9acde42d6b01adeeb104965b6d7b642f` |
| Tree | `2cd6633452328da91302d525adca556e6f17c4a5` |
| Base | main `fb2b66d8a11b8d11ded97decce978ce9b18c6f28` |
| Diff against the PR head | [diff-vs-pr-head.diff](results/unit/diff-vs-pr-head.diff): `qubes/vm/adminvm.py` +5 -1, `qubes/tests/vm/adminvm.py` +14 -8 |
| Patches | [patches/](patches/) |

## Live check

The lab was a nested Qubes OS 4.4.1 (Rdevel) with Xen 4.22.0 and Linux 6.18.68 in a PV dom0. Both packages were built from the branch with the repository's spec ([build script](method/build-core-dom0-r44.sh)). They were installed in turn on one boot (`43e42b45`), and the stock package was restored after each arm ([SWAP.log](results/live/SWAP.log)). The scene had three loop devices in sys-net and one test qube with one of them attached ([scene.sh](method/scene.sh)). A kernel audit watch on `/sys/hypervisor/guest_type` counted qubesd's opens over seven reads ([arm.sh](method/arm.sh)).

| | PR head 93d29d8e | this branch |
|---|---|---|
| `qvm-prefs dom0 virt_mode`, 5 times | pv | pv |
| `admin.vm.property.Get dom0 virt_mode` | `0 default=True type=str pv` | `0 default=True type=str pv` |
| `qvm-prefs dom0 virt_mode pvh` | refused, rc=1 | refused, rc=1 |
| qubesd opens of the file over those 7 reads | 7 | 1 |
| `qvm-block ls`, median of 10 | 154-156 ms | 150-152 ms |
| `qvm-pci ls`, median of 10 | 749-753 ms | 744-745 ms |
| qubesd journal error lines | 0 | 0 |

The host had KSM off while these listing times were taken.

The block, PCI and USB listings, the PCI listing of sys-net, sys-usb and dom0, and the block attach, second attach, detach output were byte-identical between the two packages. Logs: [prhead/arm.log](results/live/prhead/arm.log), [rev/arm.log](results/live/rev/arm.log).

```
== opens of /sys/hypervisor/guest_type by qubesd (pid 5803) over those 7 reads: 7
== opens of /sys/hypervisor/guest_type by qubesd (pid 6590) over those 7 reads: 1
```

A PVH dom0 wasn't tested live. The [18 Dec proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f1b58ab6999c5dc76ea6d018e50a48a06216e18b/proofs/QubesOS__qubes-core-admin__1047-virt-mode/README.md) explains why the nested dom0 hangs in PVH mode. The unit test covers "pvh" with the file mocked.

## Unit tests

They ran in the CI container (Fedora, Python and tool versions in [info.txt](results/unit/info.txt)), with [unit-r2.sh](method/unit-r2.sh).

The new tests are `test_002_property_virt_mode` and `test_003_property_virt_mode_pvh`. Each arm took the code from one commit and the test file from this branch ([four-arms.log](results/unit/four-arms.log)):

| Code | Result |
|---|---|
| main | both fail (`AttributeError`) |
| PR head 93d29d8e (no cache) | test_002 fails: `Expected 'open' to be called once. Called 3 times.` |
| this branch | 2 passed |
| this branch with the property commit reverted | both fail |

The device and adminvm modules pass at every commit except "Cache PCI devices". That commit has the same four PCI failures as on the PR head, which the PR body discloses ([modules-per-commit.log](results/unit/modules-per-commit.log)). On the whole suite, this branch fails the same 139 test ids as the PR head's tree, and all of them also fail on main: 103 failed, 989 passed ([summary](results/unit/suite-rev.summary.txt), [failures](results/unit/suite-rev.fails)). The PR head had 988 passed. black is clean, pylint rates 10.00/10, and mypy reports the same 3 errors as before ([lint-rev.log](results/unit/lint-rev.log)).

Written with AI assistance: Claude Opus 5.5 wrote the cache, the tests, the commit messages, the lab scripts and this page, and ran the tests and the lab; GPT 6.3 Astra reviewed the plan, the patch (two rounds) and the final tree's shape. Claude Fable 5.1 drafted two sentences of the PR description and the review reply, Claude Opus 5.5 wrote the rest of the PR description, and GPT 6.3 Astra edited the PR description and the reply. Nothing was checked by hand.
