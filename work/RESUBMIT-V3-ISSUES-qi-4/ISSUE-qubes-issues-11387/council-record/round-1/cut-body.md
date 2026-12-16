### Qubes OS release

R4.3, Gentoo overlay `release4.2` at b166e17

### Brief summary

An attacker controlling the Git server supplying Qubes sources for a Gentoo template build can serve an older signed release under the tag the ebuild requests. The default is github.com over HTTPS. The overlay accepts the older release because it checks for a trusted signature on any tag pointing to the same commit, not necessarily the requested tag. Portage could then build and install older code under the newer version number. The attacker can choose only releases signed by Qubes developers. I reproduced this in a plain core agent clone outside Portage.

### Steps to reproduce

Tested on Ubuntu 24.04 with Git 2.43 and GnuPG 2.4.4.

1. Clone the core agent sources and the Gentoo overlay:
```sh
git clone -q https://github.com/QubesOS/qubes-core-agent-linux
git clone -q -b release4.2 https://github.com/QubesOS/qubes-gentoo
```
2. Point `v4.2.38` at the older `v4.2.26` commit:
```sh
cd qubes-core-agent-linux
git tag -f v4.2.38 'v4.2.26^{commit}'
```
3. Run the overlay's check on `v4.2.38` with a throwaway GnuPG home:
```sh
GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
```

### Expected behavior

The check fails for the moved tag `v4.2.38`.

### Actual behavior

The check accepts the moved tag:
```text
gpg: inserting ownertrust of 6
rc=0
```

### Additional information

- Cause: https://github.com/QubesOS/qubes-gentoo/blob/b166e1731e5b38e12c57035559d253662f65448b/eclass/qubes.eclass#L13-L22
- Fix: QubesOS/qubes-gentoo#41. At e122cb9, the check rejects the moved tag and accepts the signed release tag.
- Only Portage builds from the Gentoo overlay are affected. Neither R4.3 template repository lists a Gentoo template ([templates-community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [templates-community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)).
- This issue covers only the tag check. The PR describes the separate `gentoo-minimal` net qube problem.
- Proof (steps and full logs): PROOF_URL

<details><summary>Decisive lines</summary>

The moved tag points directly to the same commit as signed tag `v4.2.26`:
```text
$ git cat-file -t v4.2.38
commit
$ git tag --points-at=v4.2.38
v4.2.26
v4.2.38
```
With the fix:
```text
die: Tag header mismatch for v4.2.38 (got '')!
```
</details>

Written with AI assistance: an AI agent found the bug, ran the steps and wrote this text, and no person checked them by hand.
