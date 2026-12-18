# qubes-issues#11389 and #11390: sys-gui pillar render and qubes-builderv2 signing checks

Two container checks, neither on Qubes OS:

- [QubesOS/qubes-issues#11389](https://github.com/QubesOS/qubes-issues/issues/11389): qubesctl can't render the sys-gui pillar when the dom0 user's password is locked. PyYAML rendered the real pillar templates with three kinds of password field.
- [QubesOS/qubes-issues#11390](https://github.com/QubesOS/qubes-issues/issues/11390): qubes-builderv2 signs checksums of files outside the build directory. Its unit tests ran, and a traversal check gave the signing script a buildinfo that names a file outside it.

Each check compares upstream with two versions of the fix, v1 and v2.

## #11389: the pillar render

| Field | Upstream | v1 | v2 |
|---|---|---|---|
| empty | `123456` hash | `None` | `'!'` |
| locked | YAML error | `None` | `'!!'` |
| normal | the hash | the hash | the hash |

`passwd -d user` leaves an empty field. A kickstart install without a password leaves `!!`. The Anaconda GUI sets a normal `$6$` hash. The sys-gui-gpu and sys-gui-vnc pillars gave the same results. Upstream:

```text
=== src/qubes-mgmt-salt-dom0-virtual-machines
  sys-gui-gpu  empty (passwd -d user)           -> '$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11'
  sys-gui-gpu  locked (!!, kickstart w/o pw)    -> YAML ERROR: while parsing a tag | line: password-hash: !!
  sys-gui-gpu  normal ($6$, Anaconda GUI)       -> '$6$abc$hash'
```

As of 18 December 2026 the issue and its fix, [QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101), are open. The revision of #101 of 16 December quotes the hash and keeps the upstream result for an empty field ([record](../QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101-quote-hash/README.md)). The issue's steps were run as written on 14 December 2026 ([record](../QubesOS__qubes-issues__11389-steps/README.md)).

## #11390: the signing checks

All three sign an RPM buildinfo the first time (rc=0). Then:

| Version | Signing it again | A file name outside the build directory |
|---|---|---|
| Upstream | rc=0 | signed |
| v1 | rc=1 | refused |
| v2 | rc=0 | refused |

The traversal check names `../outside_secret.txt` in the buildinfo, and upstream signs the hash and size of that file:

```text
  signed output contains hash+size of ../outside_secret.txt:  0f6254399c595c11ac8dda2181192977cb377d4239f2d20ac8d66e91d8b79755 23 ../outside_secret.txt
```

v1 also checked Debian `.changes` files, and it broke the re-run of the sign stage on an already signed buildinfo. v2 refuses the traversal and leaves the Debian signing as upstream has it. The unit tests give the same result on upstream and on v1: `1 failed, 116 passed`, with the same failing test, `test_template_upload_pushes_a_repository_with_nothing_published`.

As of 18 December 2026 the issue and its fix, [QubesOS/qubes-builderv2#272](https://github.com/QubesOS/qubes-builderv2/pull/272), are open. The pull request has an [end-to-end record](../QubesOS__qubes-builderv2__272/README.md) and a [record of its revision](../QubesOS__qubes-builderv2__272-r3/README.md). The issue's steps were run as written on 16 December 2026 ([record](../QubesOS__qubes-issues__11390-steps/README.md)).

## Files

The files are unchanged copies from the test run. Only lab host names, addresses and instance IDs would have been replaced.

- [`salt-pillar-render.log`](salt-pillar-render.log), 1310 bytes: the pillar render of upstream, v1 and v2
- [`builderv2-pytest.log`](builderv2-pytest.log), 692 bytes: the unit tests of upstream and v1
- [`builderv2-checks.log`](builderv2-checks.log), 1167 bytes: the signing checks of upstream and v1
- [`builderv2-checks-v2.log`](builderv2-checks-v2.log), 359 bytes: the signing checks of v2

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
