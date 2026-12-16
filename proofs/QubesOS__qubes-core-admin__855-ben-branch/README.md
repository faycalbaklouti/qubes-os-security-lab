# Six commits on top of ben-grande's #855 branch: tests of the exact tree

ben-grande asked on [QubesOS/qubes-core-admin#855](https://github.com/QubesOS/qubes-core-admin/pull/855) for
proposals that avoid caching the libvirt domain XML, with benchmarks and the method, and then to link the pull request
once it was done. That pull request goes into his branch `cache-devices-xml` and adds six commits on top of his four.
This page holds the tests of its exact tree. The benchmark method and the numbers are on the
[benchmark page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c76567eb4986aff96f151ad984fcc3742c46d50/proofs/QubesOS__qubes-core-admin__855-benchmarks/README.md),
measured with the same six commits on top of his commits rebased on `main`.

## The branch

His branch stays as it is: `cache-devices-xml` at `e9da89d7724c56df0c73d584d80e13abddd797c5`, four commits on
`main` 747cff1d of 14 September 2026. The six commits on top have the tree
`046b8a6630c1444e03b003fa4271c8e2be0a7a54` (`patches/`). Signing them for the push changes their ids, not the tree.

| commit | what it does |
|---|---|
| 0001 ext/block: drop the attachment caches and blockStats probe | puts the handlers and `find_unused_frontend` back as on his base |
| 0002 ext/pci: drop the lifetime device caches | removes the cached lists, their attach and detach handlers and the pvh check; keeps his node XML memo, as a string |
| 0003 tests: adapt block fixtures for online libvirt and any port | fixture only |
| 0004 ext/block: look attachments up once per device listing | one attachment map per listing, shared by its devices |
| 0005 tests: cover the attachment lookup of listed devices | unit tests |
| 0006 tests: check the frontend a listed block device reports | integration test assertions |

Against his branch the diff changes `qubes/ext/block.py` by +52 -86, `qubes/ext/pci.py` by +16 -61 and the tests by
+137 -5. Most of the removed lines are his caches. Against his base the two modules change by +40 -33 and +15 -18.

## Results

| check | his base 747cff1d | his head e9da89d7 | this branch |
|---|---|---|---|
| integration test, attach, detach, reattach | OK, 20.6 s | detach and reattach fail | OK, 20.1 s |
| unit suite in the CI container | not run | 1044 tests, 25 failures, 77 errors | 1046 tests, 19 failures, 77 errors |
| the two new unit tests | fail | fail | pass |
| black, pylint, mypy | not run | clean, 9.97/10, 3 errors | clean, 10.00/10, the same 3 errors |

On his head the detach raises `DeviceNotAssigned: 'block device loop0 not attached to test-inst-front'`. The
`device-list-attached:block` cache was filled before the attach and is never updated. The reattach then raises
`DeviceAlreadyAttached: 'Device test-inst-back:loop0::0 already attached to test-inst-front'`, because the attachment
map keeps the old frontend. The framework's cleanup checks fail after these errors
(`results/integration/integ-src-ben-head.log`).

Six unit tests fail on his head and pass here: `test_020`, `test_022`, `test_040`, `test_042`, `test_047` and
`test_048` of `qubes.tests.devices_block`. In all six, `find_unused_frontend()` returns `None`, or `xvdd` for a cdrom,
through the blockStats probe. Every other failure and error is the same on both heads. They are in `api_admin`, `app`,
`devices`, `storage_file` and `storage_reflink`, which need pools, loop devices and entry points the container lacks
(`results/unit/suite-full-*.log`). The device test modules pass at each of the six commits
(`results/unit/devices-per-commit.log`).

The new tests are the block test `test_014_devices_list_attachments` and the PCI test
`test_004_list_reads_node_xml_once_per_listing`. They fail on his base, on his head and on this branch with commits 0002 and 0004 reverted. They pass on this
branch. `test_014` also fails before commit 0004 (`results/unit/three-arms.log`).

## How the tests ran

Unit tests ran in the repository's CI container image (Fedora 45, Python 3.15.2, pytest 9.1.1, black 26.12.0,
pylint 4.2.0, mypy 2.4.1), with `method/unit-ben.sh`. His base predates the repository's pytest configuration, so the
whole suite runs the way its `run-tests` runs it, with `python3 -m qubes.tests.run`. That runner loads the integration
modules only in dom0. The device modules and the two new tests run with pytest on the test files.

The integration test ran on a bare-metal Qubes OS 4.3.2 host. Its dom0 has qubes-core-dom0 4.3.53-1, python3-libvirt
10.5.0-3, libvirt-daemon-driver-libxl 10.5.0-3 and xen-runtime 4.19.6-7, with KSM off. The boot_id was
`7824a2b8-eb42-41a8-83e8-a7c58072aefd`, the same boot as the benchmark page. Each arm stops qubesd and runs this
command with the source tree of the arm first on `PYTHONPATH`:

```
python3 -m qubes.tests.run -v qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach
```

Then each arm starts qubesd again and removes the test qubes. The installed package stays as it is. His base and the
4.3.53 source the host runs have the same `templates/` and `setup.py`. So the libvirt templates and extension entry
points the tree's code finds match the code. His base and his head get this branch's
`qubes/tests/integ/devices_block.py`, so all three arms run the same assertions. The test framework needs a default
net qube, which this host doesn't have. As on the benchmark page, the test-only `qubes-class-test.xml` names a
throwaway net qube for the run, which is removed afterwards (`method/integ-src-run.sh`, `method/integ-src.sh`). The
run left no test qubes, volumes or directories. `rpm -V qubes-core-dom0` shows only the `/var/run/qubes` mode it
showed before (`results/integration/`).

## Timings

The timings were not measured again on this branch. The code the six commits add is the same as on the benchmark
page's branch. Only the base is older. On his base the block listing takes the same path as on `main`. The PCI listing
still reads every node device through `listAllDevices()`, which `main` replaced with `listDevices("pci")` later. So
the benchmark page's PCI numbers are those of `main`, not of this branch.

## What differs from the benchmark page's branch

- Where his base still has the older loops that `main` rewrote, the commits restore them as they are on his base. After
  0001, `qubes/ext/block.py` equals his base. After 0002, `qubes/ext/pci.py` equals his base plus his node XML memo,
  with the same hunks as on `main`.
- The PCI test uses his base's mocks (`listAllDevices()` with `listCaps()`), since his base predates
  `listDevices("pci")`.
- The message of 0002 said that a listing reads each node device XML once instead of twice. That holds only on `main`.
  It now says that a listed device reads its node device XML once instead of twice, which holds on both.
- The message of 0001 no longer says that the next commit handles the repeated block XML reads, since commit 0004
  does. The final review of this tree found this.
- The test helpers use `.format()` instead of f-strings, as `qubes/tests/devices_block.py` does elsewhere.
- The subject of 0003 changed after the tests ran. It was "tests: block device fixtures with libvirt online and any
  port", which the run logs in `results/unit/` still show. Only the message changed. Every commit's tree is the same.
- Correction to the benchmark page: its lint line reads as if black passed on the whole branch. There, black passes on
  the two extension modules but wants to reformat `qubes/tests/devices_block.py`. Once the file has f-strings, black
  adds a trailing comma to a signature the commits don't touch. This branch passes black on all touched files.

## Files

- `results/integration/`: the log of each arm, the log of the run, and the host's lock log lines for it.
- `results/unit/`: the summaries and the full output of the suite on both heads, the device modules at each commit, the
  arms of the new tests, and lint.
- `patches/`: the six commits.
- `method/`: the scripts that ran the tests.
- `review/`: the final review of this tree, with its verdict and the answers to it.

Written with AI assistance: Claude Fable 5.1 (anthropic/claude-fable-5-1) wrote the six commits with their tests and messages, ran the measurements, wrote the benchmark page and wrote the pull request text, Claude Opus 5.5 (anthropic/claude-opus-5-5) moved the commits onto this branch, resolved the conflicts, made the test and message changes listed above, ran the unit and integration tests here, edited the pull request text and wrote this page, and GPT 6.3 Astra (openai/gpt-6.3-astra) critiqued the plan and the patch, reviewed both trees and cut the pull request text; no Gemini model took part and nothing was checked by hand.
