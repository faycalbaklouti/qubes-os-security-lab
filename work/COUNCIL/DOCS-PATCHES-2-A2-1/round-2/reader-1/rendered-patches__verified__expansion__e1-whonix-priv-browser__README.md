# Whonix 18 and Kicksecure: seven fixes inside one qube for privileged helpers, Tor Browser tools and `bindp`

Three root helpers act on paths the user controls. Two small tools crash or accept unchecked arguments. All seven packages are installed by default in `sys-whonix`, `anon-whonix` or both.

None crosses a qube boundary or qualifies for a Qubes security bulletin. See [advisory 51](../../../../advisories/02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md) (`0` QSBs). Testing used only containers and sanitizers, not a live Qubes qube.

## The patches

| Patch | What it fixes |
|---|---|
| [setup-wizard-dist.patch](setup-wizard-dist.patch) | Root writes to a world-writable status directory without the sticky bit |
| [tb-starter.patch](tb-starter.patch) | A root mount helper follows paths the user can swap and reverses the `noexec` test |
| [tb-updater.patch](tb-updater.patch) | The updater gives its sandbox account a root-created stash directory and may unmount a symlink |
| [tor-control-panel.patch](tor-control-panel.patch) | `tcp-write-torrc` writes an invalid torrc, and the parser mishandles some characters |
| [open-link-confirmation.patch](open-link-confirmation.patch) | The link preview can be empty, so confirmation is skipped or shows a blank URL |
| [bindp.patch](bindp.patch) | The `LD_PRELOAD` library writes into a read-only address, lacks bounds checks and can skip its setup |
| [msgcollector.patch](msgcollector.patch) | Five functions build paths from unchecked arguments, allowing `../` traversal |

## Where they were sent

All seven went to the Whonix and Kicksecure lead developer in an OpenPGP-encrypted mail on 10 December 2026, with the self-check and mitigation for `setup-wizard-dist` in [WORKAROUNDS.md, section 19](../../../../advisories/WORKAROUNDS.md#19-whonix-18--kicksecure-intra-qube-status-files-directory-permissions-setup-wizard-dist).

Only the `tor-control-panel` fix went to GitHub, as issue [Kicksecure/tor-control-panel#6](https://github.com/Kicksecure/tor-control-panel/issues/6) with pull request [#7](https://github.com/Kicksecure/tor-control-panel/pull/7). This audit closed both on 16 December 2026 because another contributor's `org-ai-assisted/tor-control-panel#18` (opened 28 November) fixes the same three bugs more generally. A later fix for the same helper is patch `14` in [`final-completion-20261212`](../../final-completion-20261212/README.md). The other six had no public issue filings. Advisory 51 keeps the current state.

## How they were tested

Each patch applies with `git am --whitespace=error` to the 9 December 2026 `origin/HEAD` listed in the [manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json). Each regression test failed before the patch and passed after. The tests ran in an offline Debian 13 (Trixie) container with `privleapd`, `dpkg-buildpackage`, GCC and Clang, built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

Two model families each reported `7/7 PASS` in round 3.

[collapsed: Review records]

[collapsed: Base commit, installed version and changes by patch]

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
