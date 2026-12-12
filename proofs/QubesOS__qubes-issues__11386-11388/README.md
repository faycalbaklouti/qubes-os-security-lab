# Gentoo builder, qubes-gentoo eclass and Wayland agent harness runs behind qubes-issues#11386, #11387 and #11388

Container harnesses around the real scripts and C sources (qubes-builder-gentoo with real Gentoo-signed files fetched on 2026-12-11, qubes.eclass with real Qubes-signed tags, qubes_clipboard.c under ASan/UBSan). Not a Qubes OS run.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`a2-rerun.log`](a2-rerun.log) | 5046 |
| [`a2-builder-gentoo-forged-digests.log`](a2-builder-gentoo-forged-digests.log) | 456 |
| [`a2-builder-gentoo-real-digests.log`](a2-builder-gentoo-real-digests.log) | 843 |
