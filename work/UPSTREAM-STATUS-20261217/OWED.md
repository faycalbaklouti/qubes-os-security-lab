# Owed after the upstream check of 17 December 2026

Checked 2026-12-17 02:36 UTC against GitHub, the mailing lists, the audit's inbox and the projects' code. Private replies are named only as "answered privately".

## Replies and revisions owed to maintainers (priority: maintainer)

1. ben-grande on [QubesOS/qubes-core-admin#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029). His review of 16 December asks to describe the unplug-at-boot behaviour in the commit message, to add integration tests for a normal HVM and a Windows HVM ([review](https://github.com/QubesOS/qubes-core-admin/pull/1029#pullrequestreview-6373828057)), and asks about the order of checks in `pre-set`, `QubesVMNotStartedError` included ([review](https://github.com/QubesOS/qubes-core-admin/pull/1029#pullrequestreview-6374084739)). Our 16 December posts answer marmarek, not these points. The reply also has to say whether #1029 stays now that the proper fix is in [QubesOS/qubes-vmm-xen#231](https://github.com/QubesOS/qubes-vmm-xen/pull/231) and [QubesOS/qubes-vmm-xen-stubdom-linux#78](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78).
2. DemiMarie on [QubesOS/qubes-builder-gentoo#15](https://github.com/QubesOS/qubes-builder-gentoo/pull/15). On 17 December at 00:15 UTC she wrote "`sequoia-sqv` in the images is a good idea" ([comment](https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7790196239)). Our reply of 16 December said that `sqv` needs `sequoia-sqv` in the qubes-builderv2 executor images. The next step is that builder change, then the switch of #15 to `sqv`, with a short reply on #15 when the builder pull request exists.

## Waiting on maintainers (nothing owed now)

| Item | Waiting for |
|---|---|
| [QubesOS/qubes-core-agent-windows#21](https://github.com/QubesOS/qubes-core-agent-windows/pull/21) | omeg's choice between the two ways to store approved file handlers (our reply of 16 December) |
| [QubesOS/qubes-core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255) | marmarek's answer to our question of 15 December |
| [QubesOS/qubes-core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999) | marmarek's second look at the revision of 15 December |
| [QubesOS/qubes-manager#488](https://github.com/QubesOS/qubes-manager/pull/488) | marmarta's answer to our reopen request of 16 December |
| [QubesOS/qubes-core-admin#1013](https://github.com/QubesOS/qubes-core-admin/pull/1013) | marmarek's input on documenting paranoid mode, which ben-grande asked for on 15 December |
| [QubesOS/qubes-core-agent-windows#20](https://github.com/QubesOS/qubes-core-agent-windows/pull/20), [QubesOS/qubes-anaconda#43](https://github.com/QubesOS/qubes-anaconda/pull/43) | A merge: both are approved |

## Our issues to close because they are fixed

None. [QubesOS/qubes-issues#11391](https://github.com/QubesOS/qubes-issues/issues/11391), [#11404](https://github.com/QubesOS/qubes-issues/issues/11404) and [#11408](https://github.com/QubesOS/qubes-issues/issues/11408) were closed by maintainers. [mirage/qubes-mirage-firewall#238](https://github.com/mirage/qubes-mirage-firewall/issues/238), [#239](https://github.com/mirage/qubes-mirage-firewall/issues/239) and [linuxboot/heads#2280](https://github.com/linuxboot/heads/issues/2280) close when the maintainers' own fixes merge ([#243](https://github.com/mirage/qubes-mirage-firewall/pull/243), [#244](https://github.com/mirage/qubes-mirage-firewall/pull/244), [linuxboot/heads#2295](https://github.com/linuxboot/heads/pull/2295)). Our superseded pull requests (QubesOS/qubes-builderv2#273 and #274, QubesOS/qubes-anaconda#42, QubesOS/qubes-qubes-release#38) are already closed.

## Corrections

1. [linuxboot/heads#2280](https://github.com/linuxboot/heads/issues/2280): our issue body still offers only our two patches as the fix. Add one line that points to the maintainer's draft fix, linuxboot/heads#2295. The full rewrite of this body was declined by the writer model on 16 December; a one-line factual edit is enough.
2. Tracker README (owned by the docs lane): the rows for the USB keyboard choice (line 69), Wyng (line 148) and the ISO builder supply chain (line 166) predate the merges of 13 and 16 December. Update their fix status from [advisories/UPSTREAM-STATUS.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/UPSTREAM-STATUS.md).
3. The status-room post of 17 December 01:28 UTC: the orchestrator edits it in place with `/home/user/sec/ledger/matrix-unfixed-20261217.v2.md`.

## Contact notes from the replies

- The author of the Alpine `qports` template answered privately on 12 December and won't take reports from us: don't mail him again.
- Greg Kroah-Hartman declined the usbip RFC series on 12 and 13 December: don't resend them.
- Tu Dinh (Vates) repeated on 16 December that win-pv-devel takes no patches without a Signed-off-by, only bug reports with a short description and a reproducer. That is already how our Xen and Windows PV reports go out since 15 December.
