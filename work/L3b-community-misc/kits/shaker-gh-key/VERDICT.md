# unman/shaker: expired GitHub CLI signing key in qubes-builder and qubes-doc

Recommendation: SUBMIT as PR only (no separate issue). `[low priority]` tag: yes (functional, no security impact; the failure is closed, rpm refuses the packages).

## Facts
- Upstream HEAD `963a992539822518245dfb40533f909e33cac51e`. `qubes-builder/gh.asc` and `qubes-doc/gh.asc` contain only key `2C6106201985B60E6C7AC87323F3D4EA75716059`, expired 2026-09-05 (`gpg --show-keys`). `gh-cli.repo` `gpgkey=` points to keyserver.ubuntu.com for the same old key.
- GitHub's current `githubcli-archive-keyring.asc` (sha256 `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd`, fetched 2026-12-12) holds the old key plus `7F38BBB59D064DBCB3D84D725612B36462313325` (created 2026-04-07). GitHub's own `gh-cli.repo` now uses `gpgkey=https://cli.github.com/packages/githubcli-archive-keyring.asc`.
- Duplicates: none (35 issues/PRs checked).

## Impact
Users of the `qubes-builder` / `qubes-doc` formulas cannot install `gh` (rpm signature check fails). No security impact.

## Verification (tier: container, real rpm)
`logs/rpm-checksig-pre-vs-fix.log`: Fedora 41 container, rpm 4.20.1, `gh_2.107.0_linux_amd64.rpm` from cli.github.com. Old key: `SIGNATURES NOT OK` (rc 1). New keyring: `signatures OK` (rc 0). The Salt states themselves were not run.

## Patch
`patch/0001-qubes-builder-qubes-doc-update-GitHub-CLI-signing-ke.patch` (both gh.asc replaced byte-for-byte with GitHub's file, two `gpgkey=` lines). The diff is mostly key armour; reviewers can compare against the URL.
