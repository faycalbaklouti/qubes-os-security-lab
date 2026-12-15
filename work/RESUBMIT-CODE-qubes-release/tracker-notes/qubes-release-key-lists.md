# qubes-qubes-release: key lists that don't match the release (tracker note, not submitted)

Noticed while revising QubesOS/qubes-qubes-release#38 (15 Dec 2026). None of these is a security issue on its own, and no user has reported them, so they stay here.

1. On `main`, `%posttrans` imports `RPM-GPG-KEY-qubes-4.3-primary` and `RPM-GPG-KEY-qubes-4.3-unstable`, although `dist_version` is `devel` there. A devel dom0 gets both R4.3 keys back on every qubes-release update. Seen in the container run of `main`'s CI build (`scriptlet-arms.log`, arms `main-stock` and `main-revision`: `7f3fada4` and `9baef944` stay). Fix when `main` gets its own release keys: name the devel files there, as `release4.3` names the 4.3 ones.
2. `main` ships no `RPM-GPG-KEY-qubes-devel-unstable`, but `qubes-dom0.repo` names `RPM-GPG-KEY-qubes-$releasever-unstable` for `qubes-dom0-unstable`. On a devel dom0 that repository can't be used. The anaconda lane noted the same (`RESUBMIT-CODE-anaconda/PR-42/DECISION.md`).
3. `release4.3` ships `RPM-GPG-KEY-qubes-devel-primary` (added for the devel ISOs, eb9fde6). No R4.3 code reads it: `qubes-repo-devel` ships the same file at the same path. The R4.3.2 installer's glob is how the devel key got into fresh R4.3 dom0s. Dropping the file from `release4.3` is the maintainer's call. With QubesOS/qubes-anaconda#42 it no longer matters for new installs.

Related fact for the PR (already in its FACTS.md): before the revision, `rpm -e` with the 11 old keys removed nothing on any system that lacked one of them. That includes every fresh R4.3 install, and systems upgraded from R4.2 that lack the Fedora 25 key. Those upgraded systems still carry the R4.2 and Fedora 37 keys, which the revision now removes.
