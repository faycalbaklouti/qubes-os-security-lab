# qubes-issues#11386, #11387 and #11388: harness runs for the Gentoo builds and the Wayland clipboard

The harnesses ran the real scripts and C sources before and after each fix in containers, not on Qubes OS:

- [QubesOS/qubes-issues#11386](https://github.com/QubesOS/qubes-issues/issues/11386): anyone who controls a Gentoo mirror or the network path of a Gentoo template build can serve their own stage3 tarball. The build accepts unsigned hashes appended to a signed `.DIGESTS` file, extracts the tarball as root and builds the template from it.
- [QubesOS/qubes-issues#11387](https://github.com/QubesOS/qubes-issues/issues/11387): an attacker who controls the Git server that supplies Qubes sources to a Gentoo template build can serve an older signed release under the requested tag. The overlay accepts a trusted signature on any tag of the same commit.
- [QubesOS/qubes-issues#11388](https://github.com/QubesOS/qubes-issues/issues/11388): copying from a Wayland qube can corrupt the text or close its windows.

Only Gentoo template builds are affected by the first two. The harnesses used qubes-builder-gentoo with real Gentoo-signed files fetched on 2026-12-11, qubes.eclass with real Qubes-signed tags, and qubes_clipboard.c under ASan/UBSan.

## Result

| Check | Before the fix | With the fix |
|---|---|---|
| #11386: an unsigned SHA512 hash appended to a signed `.DIGESTS` file | accepted | refused, and a genuine signed file is still accepted |
| #11387: an unsigned tag `v4.2.99` moved to the older `v4.2.37` | accepted | refused, and the signed tag `v4.2.38` is still accepted |
| #11388: a 4-byte clipboard copy | 275 bytes sent, 271 of them uninitialized heap | exactly 4 bytes sent |
| #11388: a 32756-byte clipboard copy | the compositor aborts (signal 6) | the copy completes |

The failures before the fixes, from `a2-rerun.log`:

```text
=== [1/4] qubes-gui-agent-wayland (clipboard heap leak & SIGABRT) ===
FAIL [HEAP LEAK]: copied 4 bytes ("test") but MSG_CLIPBOARD_DATA sent untrusted_len=275 (leaked 271 uninitialized heap bytes, including 271 0xA5 secret canary bytes)!
[...]
FAIL [CRASH]: 32756-byte async clipboard copy killed compositor with signal 6 (Aborted)!
[...]
=== [2/4] qubes-builder-gentoo (PGP clearsign verification bypass) ===
FAIL [CLEARSIGN BYPASS]: prepare-chroot-base accepted unsigned trailing SHA512 HASH outside PGP clearsign block!
[...]
FAIL [TAG ROLLBACK BYPASS]: qubes_verify_sources_git accepted unsigned rolled-back tag v4.2.99 pointing at older v4.2.37!
```

The harness also checked the ebuild for the `gentoo-minimal` flavour. Before the fix it found nftables missing from the dependencies and the firewall units and rulesets not installed, and it labelled the result "FIREWALL FAIL-OPEN". A later live run on bare-metal Qubes OS 4.3.2 showed that this label was wrong: the stock template fails closed, and no traffic leaves the NetVM ([record](../QubesOS__qubes-issues__11387/README.md)).

Part 4 of the log covers qubes-vmm-xen-stubdom-legacy, unrelated to all three issues. In both Gentoo signature logs, gpg marks the Gentoo release key as expired.

## Where the fixes stand

As of 18 December 2026 all three issues and their pull requests are open:

| Issue | Pull request | Later records |
|---|---|---|
| #11386 | [builder-gentoo#15][bg15], with [builderv2#277][bv277] | [issue steps][s86], [sqv check][sqv] |
| #11387 | [gentoo#41][g41] | [issue steps][s87], [tag check][tag] |
| #11388 | [gui-agent-wayland#1][gaw1] | [live run][gaw1-run] |

[bg15]: https://github.com/QubesOS/qubes-builder-gentoo/pull/15
[bv277]: https://github.com/QubesOS/qubes-builderv2/pull/277
[g41]: https://github.com/QubesOS/qubes-gentoo/pull/41
[gaw1]: https://github.com/QubesOS/qubes-gui-agent-wayland/pull/1
[s86]: ../QubesOS__qubes-issues__11386-steps-20261216/README.md
[s87]: ../QubesOS__qubes-issues__11387-steps-20261216/README.md
[sqv]: ../QubesOS__qubes-builder-gentoo__15-sqv/README.md
[tag]: ../QubesOS__qubes-gentoo__41-tagcheck-20261216/README.md
[gaw1-run]: ../QubesOS__qubes-gui-agent-wayland__1-rev2/README.md

## Files

The files retain the test run's original contents and scratch paths. Only lab host names, addresses and instance IDs would have been replaced.

- [`a2-rerun.log`](a2-rerun.log), 5046 bytes: the four harness parts, before and after each fix
- [`a2-builder-gentoo-forged-digests.log`](a2-builder-gentoo-forged-digests.log), 456 bytes: the original and the patched check on a signed `.DIGESTS` file with an appended unsigned hash
- [`a2-builder-gentoo-real-digests.log`](a2-builder-gentoo-real-digests.log), 843 bytes: the patched check on the real Gentoo files

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
