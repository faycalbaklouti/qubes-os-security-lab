# Whonix 18 and Kicksecure: seven fixes inside one qube for privileged helpers, Tor Browser tools and `bindp`

 Three root helpers act on paths the user controls.  Two small tools crash or accept unchecked arguments. Every package here is installed by default in `sys-whonix`, `anon-whonix` or both.

None of the seven crosses a qube boundary, so they sit outside the Qubes security bulletin bar, in [advisory 51](../../../../advisories/02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md) (`0` QSBs). They were tested in containers and with sanitizers only, not in a live Qubes qube.

## The patches

| Patch | What it fixes |
|---|---|
| [setup-wizard-dist.patch](setup-wizard-dist.patch) | Root writes to a world-writable status directory without the sticky bit |
| [tb-starter.patch](tb-starter.patch) | A root mount helper follows paths the user can swap and reverses the `noexec` test |
| [tb-updater.patch](tb-updater.patch) | The updater hands a root-created stash directory to its sandbox account and unmounts a path that can be a symlink |
| [tor-control-panel.patch](tor-control-panel.patch) | The `tcp-write-torrc` helper writes a torrc that failed validation, and the torrc parser mishandles some characters |
| [open-link-confirmation.patch](open-link-confirmation.patch) | The link preview can be empty, so confirmation is skipped or shows a blank URL |
| [bindp.patch](bindp.patch) | The `LD_PRELOAD` library writes into a read-only address, lacks bounds checks and can skip its setup |
| [msgcollector.patch](msgcollector.patch) | Five functions build paths from unchecked arguments, allowing `../` traversal |

## Where they were sent

All seven went to the Whonix and Kicksecure lead developer in an OpenPGP-encrypted mail on 10 December 2026, with the self-check and mitigation for `setup-wizard-dist` in [WORKAROUNDS.md, section 19](../../../../advisories/WORKAROUNDS.md#19-whonix-18--kicksecure-intra-qube-status-files-directory-permissions-setup-wizard-dist).

Only the `tor-control-panel` fix went to GitHub, as issue [Kicksecure/tor-control-panel#6](https://github.com/Kicksecure/tor-control-panel/issues/6) with pull request [#7](https://github.com/Kicksecure/tor-control-panel/pull/7). This audit closed both on 16 December 2026, because an earlier pull request by another contributor, `org-ai-assisted/tor-control-panel#18` (opened on 28 November), fixes the same three bugs with a more general design. A later fix for the same helper is patch `14` in [`final-completion-20261212`](../../final-completion-20261212/README.md). The other six items weren't filed as public issues. Advisory 51 keeps the current state.

## How they were tested

Each file applies with `git am --whitespace=error` onto the upstream `origin/HEAD` of 9 December 2026, as recorded in the [manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json). Each regression test failed before the patch and passed after. The tests ran in an offline Debian 13 (Trixie) container with `privleapd`, `dpkg-buildpackage`, GCC and Clang, built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

Two reviews from different model families passed all seven in round 3 (`7/7 PASS`).

[collapsed: Review records]

[collapsed: Base commit, installed version and changes by patch]

## Checksums

Check the files with `sha256sum -c SHA256SUMS.txt`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
