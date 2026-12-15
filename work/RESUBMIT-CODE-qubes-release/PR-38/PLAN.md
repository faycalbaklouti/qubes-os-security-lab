# Plan: revision of QubesOS/qubes-qubes-release#38

## Problem

Fresh R4.3 installs have the devel host key (`1cbe626c`) and the R4.3 community templates key (`b8d0b898`) in dom0's RPM database, because the installer imported every file in `/etc/pki/rpm-gpg`. dom0's check of update packages accepts any key there, so a compromised UpdateVM can hand dom0 a devel build. The installer half is QubesOS/qubes-anaconda#42. This PR has to remove the two keys from existing installs on the next qubes-release update.

## Options

A. Keep the PR head: ship only this release's key files, remove the keys, build `import_keys` from `%{dist_version}`, loops with existence checks. +14/-6.
B. Only the `%posttrans` cleanup: add `b8d0b898` and `9f30ddd4` to `remove_keys`; remove `1cbe626c` unless `dist_version` is `devel` or `qubes-repo-devel` is installed; remove the keys one at a time. `%install` and `import_keys` stay as on `main`. About +6/-2.
C. Like B without the `%if`, as a new PR against `release4.3`.
D. Stop shipping the two key files, with no `%posttrans` change.

## Trade-offs

- A also covers new installs without the installer change. But it repeats anaconda#42. Its filter would also drop the next release's key, which qubes-dist-upgrade imports from `/etc/pki/rpm-gpg`. And it changes the keys a devel dom0 imports on `main`. Largest diff.
- B does only what qubes-release alone can do, keeps the package's files and `main`'s imports, and is the smallest. New installs rely on anaconda#42.
- C has the simplest code, but changes go to `main` first in this repository, the open PR targets `main`, and `release4.3` has only version commits since it branched.
- D doesn't touch the RPM database of existing installs at all, and breaks the same things as A.

## Maintainers' preference, with evidence

- b2387d6 (marmarek, "Remove old keys", Fixes QubesOS/qubes-issues#8632): key cleanup lives in the `%posttrans` `remove_keys` list, run outside the transaction by `systemd-run`. B extends that list and line.
- qubes-meta-packages, `qubes-repo-devel`: imports `1cbe626c` in `%posttrans`, removes it in `%postun`, one key per `rpm -e` call. It owns the devel key on stable systems, which is what the guard respects.
- `release4.2` ships `RPM-GPG-KEY-qubes-4.3-primary`, which `qubes-dist-upgrade-r4.3.sh:377` imports by name from `/etc/pki/rpm-gpg`. On `main`, `qubes-dom0.repo` names `RPM-GPG-KEY-qubes-$releasever-primary`, which is the devel key file on a devel dom0. So the package's files stay. (The image build reads key files from the source tree, `qubes-builderv2` `installer/Makefile:108`, so it doesn't depend on them.)
- Repository guide, section 8: don't mix devel keys with `release4.3` definitions. The `%if` keeps one commit right for both branches.

## Code for B

The `systemd-run` line keeps its double-quoted form; only the removal changes.

```
             gpg-pubkey-beb24936-659c9647 \
             gpg-pubkey-b8d0b898-663c8aa7 \
             gpg-pubkey-9f30ddd4-6a884ae5"
%if "%{dist_version}" != "devel"
rpm -q qubes-repo-devel >/dev/null 2>&1 || remove_keys="$remove_keys gpg-pubkey-1cbe626c-6942a63f"
%endif
...
systemd-run --on-active=5min sh -c "for k in $remove_keys; do rpm -q \$k >/dev/null 2>&1 && rpm -e \$k; done; rpm --import $import_keys"
```

Open points for the critics:

1. Keep the double-quoted line (smaller diff), or the PR head's positional form `sh -c '...' sh "$remove_keys" "$import_keys"`?
2. Issue line: bare `QubesOS/qubes-issues#11404` (repository norm, 10 bare to 1 `Fixes`; the anaconda#42 revision uses bare, since neither PR alone covers all installs) or `Fixes` (b2387d6 used `Fixes` for #8632)?
3. Keep `9f30ddd4` (devel community templates key, present only on devel installs)?

Commit: one commit on `main` f5da609, subject "Remove the devel and community templates keys", author faycalbaklouti, unsigned, no trailer.

## Verification

builderv2 CI build (`host-fc41`) of `main` plus the commit; cherry-pick onto `release4.3` and build it. A container test of the removal line with three arms (stock line, new line, reverted). A live run on a nested R4.3.2 dom0 through the real `sys-firewall` UpdateVM path: stock (devel build accepted), patched (devel build refused, R4.3 build accepted, a dummy `qubes-repo-devel` keeps `1cbe626c`), reverted (accepted again). `rpm -V` clean at the end.

## Choice

B, subject to this round.

## Decision after round 1

B, with the `qubes-repo-devel` lookup moved into the deferred command (both valid critiques block on the 5-minute gap; answers in `round-1/RESPONSES.md`). Final shape:

```
# Remove old keys, and keys that dom0 doesn't need
remove_keys="... gpg-pubkey-beb24936-659c9647 \
             gpg-pubkey-b8d0b898-663c8aa7 \
             gpg-pubkey-9f30ddd4-6a884ae5"
%if "%{dist_version}" != "devel"
# Only qubes-repo-devel needs the devel key on a release, and it imports it itself
devel_key=gpg-pubkey-1cbe626c-6942a63f
%endif
...
# rpm -e removes nothing if one of the keys is missing, so remove them one by
# one, and look for qubes-repo-devel only when the unit runs
systemd-run --on-active=5min sh -c "for k in $remove_keys \$(rpm -q --quiet qubes-repo-devel || echo $devel_key); do rpm -q --quiet \$k && rpm -e \$k; done; rpm --import $import_keys"
```

Issue line: bare `QubesOS/qubes-issues#11404`. Keep `9f30ddd4`. Added while writing the code: the R4.2 community templates key `6d5c71b3`, which the list was missing next to the R3 and R4 ones (DECISION.md, "The R4.2 community templates key"). Subject: "Remove devel and community templates keys from rpmdb"; the body says why the keys are in rpmdb, why dom0 needs neither, when the devel key stays, and why removal is key by key. Verification as in RESPONSES.md (GPT B2, Neon NB4).
