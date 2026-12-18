# dom0's `virt_mode` follows the kernel (QubesOS/qubes-core-admin#1047)

Ben Grande's review of 18 Dec 2026 asked that dom0's `virt_mode` be queried at run time instead of fixed to "pv", and that the docstring name no mode. The first commit of the branch now reads the mode the kernel reports in `/sys/hypervisor/guest_type`, and a new tests commit covers it. This page holds the runs behind that revision.

| | |
|---|---|
| Pull request | [QubesOS/qubes-core-admin#1047](https://github.com/QubesOS/qubes-core-admin/pull/1047), base `main` fb2b66d8 |
| Review | [review 6408810711](https://github.com/QubesOS/qubes-core-admin/pull/1047#pullrequestreview-6408810711): [r4976157355](https://github.com/QubesOS/qubes-core-admin/pull/1047#discussion_r4976157355) (query dynamically), [r4976159298](https://github.com/QubesOS/qubes-core-admin/pull/1047#discussion_r4976159298) (no "pv" in the docstring) |
| Branch tested | 12 commits, tree `6dc3a3e59e5db40359c9ea552dc7cf385ed6e2a0` (the commits are re-signed when pushed, so their ids change; the tree doesn't) |
| Earlier proof (benchmarks of the same listing code) | [QubesOS__qubes-core-admin__855-r44](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/49dfa04c9d396b0af83c1cc31f9ec9e19789b85c/proofs/QubesOS__qubes-core-admin__855-r44/README.md) |

## The change

```python
    @qubes.stateless_property
    def virt_mode(self) -> str:
        """Virtualisation mode of dom0, as reported by the kernel in
        ``/sys/hypervisor/guest_type``, or empty if it can't be read."""
        try:
            with open("/sys/hypervisor/guest_type", encoding="ascii") as file:
                return file.read().strip().lower()
        except OSError:
            return ""
```

The property stays read-only and is never saved: `qubes.stateless_property` gives it a forbidden setter, like dom0's `start_time`, which reads `/proc/uptime` the same way. It is read on every access, so nothing has to be kept in step. Linux writes "PV", "PVH" or "HVM" there ([`guest_type_show()`](https://github.com/torvalds/linux/blob/master/drivers/xen/sys-hypervisor.c), documented in `Documentation/ABI/testing/sysfs-hypervisor-xen` since 4.13), so the lowercased value matches the values `QubesVM.virt_mode` uses.

When the file can't be read, as in the unit-test container that doesn't run on Xen, the value is an empty string. The Admin API then answers `default=True type=str ` and `qvm-prefs` prints a blank line. An empty string instead of an error keeps code working that reads `virt_mode` of every qube, which is why the property was added to dom0 in the first place.

Patches: [patches/](patches/) (all 12; `0001` and `0002` are the new ones). The other ten have the same patch, author, date and message as on the PR head, and Ben's carried "Cache libvirt device nodes" still equals his `fe4b39ea` on #855: [results/unit/series-check.txt](results/unit/series-check.txt), [results/unit/range-diff-vs-pr-head.txt](results/unit/range-diff-vs-pr-head.txt).

## Why this source

| Source | What it reports for dom0 | Used |
|---|---|---|
| `/sys/hypervisor/guest_type` (Linux) | "PV" on a PV dom0, "PVH" on a PVH dom0 | yes |
| libvirt `virsh dumpxml 0` | `<type>linux</type>`: libvirt's libxl driver sets the OS type of Domain-0 unconditionally ([`libxlAddDom0()`](https://github.com/libvirt/libvirt/blob/master/src/libxl/libxl_driver.c)) | no |
| Xen domain info, `xen.lowlevel.xc` `domain_getinfo()` | `hvm` flag only (`XEN_DOMINF_hvm_guest`), set for HVM and PVH alike; needs the VMM connection | no |
| `xl list -l 0` | a subprocess; libxl tells PVH from HVM by a xenstore key dom0 doesn't have | no |


## Live checks on R4.4

Qubes OS 4.4.1 (Rdevel) in a nested KVM machine on an Intel Xeon 6975P-C host, Xen 4.22.0, dom0 kernel 6.18.68, qubes-core-dom0 4.4.1 builds made with the repository's spec (`method/build-core-dom0-r44.sh`). KSM was off on the host (`ksm_run=0`). The machine is a throwaway copy-on-write overlay of the image the earlier proof installed. dom0 boot_ids: `e417d7d5-7413-4e8d-bb87-8aadcd51e8a1` for the property checks and runs 1-2, `5f18e76c-aafa-4b88-8bdf-4d2a44ec6024` for runs 3-4.

| Package | `qvm-prefs dom0 virt_mode` | `admin.vm.property.Get dom0 virt_mode` | `GetAll` | `qvm-prefs dom0 virt_mode pvh` |
|---|---|---|---|---|
| stock 4.4.1-1.99 (no property) | `no such property: 'virt_mode'` | `QubesNoSuchPropertyError` | 13 properties | refused |
| PR head (fixed "pv") | `pv` | `default=True type=str pv` | 14 properties | refused |
| this branch | `pv` | `default=True type=str pv` | 14 properties | refused |

A PVH dom0 couldn't be checked live. With `dom0=pvh` on the Xen command line, Xen built a PVH dom0 ("*** Building a PVH Dom0 ***") and Linux started ("Booting kernel on Xen PVH"), but early init hung probing QEMU's virtio serial device, before the disk unlock. That happened in both attempts: with the lab hardware as it was, and with the virtio devices behind the emulated VT-d, where Xen also logged DMA faults for that device ([results/live/pvh-attempts.txt](results/live/pvh-attempts.txt)). The GRUB entries were restored to PV afterwards. So PVH is covered only by the unit test, which mocks the kernel file.

Logs: [results/live/](results/live/) (`vmcheck-*.log`, `SWAP.log`).

### Listings stay the same

The `virt_mode` change doesn't touch the listing code. Sessions with this branch's package and the PR head's package alternated on the same boot, with 50 USB storage devices on sys-usb and 23 PCI devices in dom0 (`method/runrev2-44.sh`, `runrev3-44.sh`, `run4-44.sh`, around the earlier proof's `session44.sh`, `setup44.sh`, `bench44.py` and `checks44.sh`). Each session timed 20 runs of each listing command.

| Run | Session | Package | Before the session | `qvm-block ls` | `qvm-pci ls` | `block.Available` |
|---|---|---|---|---|---|---|
| 1 | rev-a | intermediate build | the 50 USB devices hot-plugged just before | 889 ms | 840 ms | 176.6 ms |
| 1 | prhead-a | PR head | quiet | 302 ms | 772 ms | 40.4 ms |
| 1 | rev-b | intermediate build | test qube crashed in the session before and was restarted | 1190 ms | 898 ms | 211.5 ms |
| 1 | prhead-b | PR head | quiet | 374 ms | 771 ms | 44.2 ms |
| 2 | rev2-a | this branch | quiet | 317 ms | 811 ms | 44.8 ms |
| 2 | prhead-c | PR head | quiet | 311 ms | 753 ms | 44.3 ms |
| 2 | rev2-b | this branch | quiet | 313 ms | 753 ms | 43.1 ms |
| 3 | rev2-c | this branch | fresh boot, USB devices re-added just before | 940 ms | 870 ms | 198.8 ms |
| 3 | prhead-e | PR head | quiet | 314 ms | 851 ms | 43.7 ms |
| 3 | rev2-d | this branch | test qube crashed in the session before and was restarted | 902 ms | 883 ms | 188.0 ms |
| 3 | prhead-f | PR head | quiet | 331 ms | 750 ms | 44.2 ms |
| 4 | prhead-g | PR head | quiet | 304 ms | 757 ms | 42.1 ms |
| 4 | rev2-e | this branch | quiet | 310 ms | 765 ms | 38.1 ms |
| 4 | prhead-h | PR head | quiet | 311 ms | 753 ms | 43.3 ms |
| 4 | rev2-f | this branch | quiet | 306 ms | 740 ms | 41.5 ms |
| 4 | prhead-probe | PR head | test qube killed and restarted just before (probe) | 1003 ms | 879 ms | 207.6 ms |

| Quiet sessions pooled, median (min-max) | `qvm-block ls` | `qvm-pci ls` | `qvm-usb ls` |
|---|---|---|---|
| this branch | 312 ms (289-335, n=60) | 760 ms (716-860, n=60) | 162 ms (148-202, n=60) |
| PR head | 315 ms (291-523, n=100) | 756 ms (713-822, n=100) | 159 ms (148-181, n=100) |

On a quiet scene both packages list in the same time. Every slow session came right after a disturbance: the 50 USB devices being hot-plugged, or a test qube restarting after a crash. The order of the sessions had put a session of this branch after each of them. Run 4 reversed the order on a quiet scene, and then killed a test qube and ran a PR head session right after its restart (`prhead-probe`): that session was just as slow, so the slowdown follows the restart, not the package. The first run used a build of an intermediate version of the property, which raised `AttributeError` instead of returning ""; its sessions behave the same way.

`qvm-block ls`, `qvm-pci ls` and `qvm-usb ls` printed byte-identical output in every session, and the block attach, refused second attach, detach and reattach check printed the same output in every session where the test qube stayed up ([results/live/sessions-table.md](results/live/sessions-table.md); session logs, JSON results and check outputs per run in [results/live/](results/live/)).

Two other things went wrong in this lab, and both are in the raw logs. The test qube's Fedora 44 kernel crashed three times during the attach and detach loop of `bench44.py`, a `BUG` in `xen_blkfront` (`negotiate_mq()`, called from `blkback_changed()`), with both packages. Those sessions keep their listing times only, and run 4 skipped that loop (`method/session44q.sh`). Separately, a property check started before session `prhead-d` had finished, so that session's checks after 11:22:35 UTC are void (`SWAP.log`); the check was repeated on its own.

## R4.3 bare metal

On R4.3 the property doesn't exist: qubes-core-dom0 4.3.53 has no `virt_mode` on AdminVM, and this PR targets `main`. A read-only check on three bare-metal Qubes OS 4.3.2 machines (two Intel, one AMD Zen 5; Xen 4.19.6, Linux 6.18.66; KSM off) shows the source there: `/sys/hypervisor/guest_type` reads `PV`, and `xl list -l 0` says `"type": "pv"`. No package was installed and nothing was restarted ([results/live/r43-bare-metal.txt](results/live/r43-bare-metal.txt)).

## Unit tests

In the CI container (Fedora 45, Python 3.15.2, pytest 9.1.1; `method/unit-rev.sh`):

| Code under test | `test_002_property_virt_mode` |
|---|---|
| `main` (no property) | fails (5 failed) |
| PR head's first commit (fixed "pv") | fails (4 failed, 1 passed) |
| this branch | passes (4 subtests) |
| this branch with its first commit reverted | fails (5 failed) |

The device and adminvm test modules pass at every commit except "Cache PCI devices", where the same four PCI tests fail as on the PR head until the next commit ([results/unit/modules-per-commit.log](results/unit/modules-per-commit.log)). The whole unit suite has the same 103 failures on the PR head and on this branch, which come from the container (entry points and loop devices); 987 and 988 tests pass ([results/unit/](results/unit/)). black is clean on `qubes/`, pylint rates both files 10.00/10, and mypy reports the same three errors as on the PR head.

A scratch check, not committed, called `admin.vm.property.GetAll dom0` through the Admin API test fixture with the file missing and with a read error: both list all 14 properties, `virt_mode` as `default=True type=str ` ([results/unit/scratch-getall.log](results/unit/scratch-getall.log), `method/scratch_getall.py`).

## Not tested

A live PVH dom0 (see above). Code running offline (no qubesd), for example inside another qube, would read that qube's kernel. No offline code reads dom0's `virt_mode`.

## Reviews

The plan, the patch and the final tree were reviewed by a model of another family than the one that wrote the code, in the councils listed in [review/](review/), each point answered in its `RESPONSES.md`. One finding changed the code: the first version raised `AttributeError` when the file can't be read, which made one more subtest fail at the intermediate "Cache PCI devices" commit. Returning "" restored that commit to its four failures.

## Files

- `patches/`: the 12 commits of the branch, `git format-patch`.
- `results/unit/`: per-commit modules, the four arms, lint, whole-suite summaries and failure lists, the series check.
- `results/live/`: property checks, session logs and JSON results, `SWAP.log`, R4.3 reads, host load, RPM hashes.
- `method/`: the scripts as run.
- `review/`: council rounds with their answers.

Written with AI assistance: Claude Opus 5.5 (anthropic/claude-opus-5-5) chose the source, wrote the two new commits and their tests, ran the unit tests, the package builds and the lab and bare-metal checks, and wrote this page and, through a clean-context writer, the PR text changes and the two replies, while GPT 6.3 Astra (openai/gpt-6.3-astra) reviewed the plan, the patch in three rounds and the final tree's shape and cut the texts, no Gemini model took part, the ten later commits are those of the PR head with their models on the [earlier proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/49dfa04c9d396b0af83c1cc31f9ec9e19789b85c/proofs/QubesOS__qubes-core-admin__855-r44/README.md), and nothing was checked by hand.
