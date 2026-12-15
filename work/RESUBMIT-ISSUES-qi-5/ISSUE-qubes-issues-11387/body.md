### Qubes OS release

R4.3, Gentoo overlay `release4.2` at `b166e17`

### Brief summary

An attacker who controls the Git server for Qubes sources can serve an older signed release under the version tag that a Gentoo ebuild asks for. The signature check in the Gentoo overlay accepts it. I reproduced this outside Portage: in a plain clone of the core agent sources, the check accepted `v4.2.38` after I moved it to the commit of `v4.2.26`. If the build succeeds, Portage could install the older code under the requested version.

But the older commit must still have a tag with a trusted signature. The ebuilds fetch from github.com over HTTPS by default. Only Portage builds from the Gentoo overlay are affected. Neither of the two community template repositories for R4.3 listed a Gentoo template on 14 Dec 2026 ([community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)).

### Steps to reproduce

1. Clone the core agent sources and the Gentoo overlay:

   ```sh
   git clone -q https://github.com/QubesOS/qubes-core-agent-linux
   git clone -q -b release4.2 https://github.com/QubesOS/qubes-gentoo
   ```

2. In the core agent clone, point the tag `v4.2.38` at the commit of the older release `v4.2.26`:

   ```sh
   cd qubes-core-agent-linux
   git tag -f v4.2.38 'v4.2.26^{commit}'
   ```

3. Run the check from the overlay on `v4.2.38` with a throwaway GnuPG home:

   ```sh
   GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
   ```

### Expected behavior

The check fails for the moved tag `v4.2.38`.

### Actual behavior

The check passes:

```text
gpg: inserting ownertrust of 6
rc=0
```

### Additional information

The [check](https://github.com/QubesOS/qubes-gentoo/blob/b166e1731e5b38e12c57035559d253662f65448b/eclass/qubes.eclass#L13-L22) accepts a trusted signature on any tag that points at the commit of the requested tag. qubes-builderv2 uses the same rule ([code](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py#L369-L414)). But it takes the package version from the `version` file of the commit it checks ([code](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/component.py#L149-L161)). Portage instead takes the version from the name of the ebuild file. The ebuild [asks for the tag](https://github.com/QubesOS/qubes-gentoo/blob/b166e1731e5b38e12c57035559d253662f65448b/app-emulation/qubes-core-agent-linux/.qubes-core-agent-linux.ebuild.0#L9-L13) `v${PV}` and [checks it](https://github.com/QubesOS/qubes-gentoo/blob/b166e1731e5b38e12c57035559d253662f65448b/app-emulation/qubes-core-agent-linux/.qubes-core-agent-linux.ebuild.0#L59), so a trusted signature on an older tag can satisfy the check for 4.2.38.

Fix: QubesOS/qubes-gentoo#41.

<details><summary>Steps 1 to 3 on Ubuntu 24.04 with Git 2.43 and GnuPG 2.4.4, then the signed release tag as a control (14 Dec 2026)</summary>

[Record of this run](PROOF_URL), with the raw log.

```text
######## steps as written in the issue

$ git clone -q https://github.com/QubesOS/qubes-core-agent-linux

$ git clone -q -b release4.2 https://github.com/QubesOS/qubes-gentoo

$ git -C qubes-gentoo rev-parse HEAD
b166e1731e5b38e12c57035559d253662f65448b

$ cd qubes-core-agent-linux

$ git tag -f v4.2.38 'v4.2.26^{commit}'
Updated tag 'v4.2.38' (was c2451134)

$ GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
gpg: inserting ownertrust of 6
rc=0

######## what the tag is now

$ git cat-file -t v4.2.38; git rev-parse 'v4.2.38^{commit}' 'v4.2.26^{commit}'; git tag --points-at=v4.2.38
commit
5a29270b84666343913844a5372414bb220f3f7f
5a29270b84666343913844a5372414bb220f3f7f
v4.2.26
v4.2.38

######## control: the genuine signed v4.2.38 tag, stock eclass

$ git fetch -q --force origin 'refs/tags/v4.2.38:refs/tags/v4.2.38'

$ git cat-file -t v4.2.38
tag

$ GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
gpg: inserting ownertrust of 6
rc=0
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
