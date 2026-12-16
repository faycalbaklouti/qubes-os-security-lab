# Plan: QubesOS/qubes-qubes-release#38, rework of 16 Dec 2026

## Problem

A fresh R4.3 dom0 has the R4.3 community templates key (`b8d0b898`) in rpmdb, and since R4.3.2 also the devel host key (`1cbe626c`), because the installer imports every file in `/etc/pki/rpm-gpg`. On R4.3, qubes-receive-updates accepts a package signed by any key in rpmdb, so a compromised UpdateVM can hand dom0 a devel build (shown live on 12 and 15 Dec). The stock `%posttrans` cleanup can't fix existing installs: its one `rpm -e` of 11 names removes nothing when one of them is missing, and fresh R4.3 installs have none of them.

## Where things stand

- PR head `b15804d` (12 Dec): filters the key files `%install` ships, builds `import_keys` from `%{dist_version}`, removes the keys one by one, and decides about the devel key in `%posttrans`, 5 minutes before the removal runs. Its commit carries a `Co-authored-by` tool trailer, so a new commit is needed in any case.
- Rework of 15 Dec (`e00a3b0`, tree `e31c9ca1`, item `RESUBMIT-CODE-qubes-release-pr38`, rounds 1-4): `%posttrans` only, three community templates keys (R4.2 `6d5c71b3`, R4.3 `b8d0b898`, devel `9f30ddd4`), devel key unless `qubes-repo-devel` is installed when the unit runs, one key at a time. Built by CI's job on both branches, 7 container arms, live run on R4.3.2. Round 4 left one blocking point (Gemini 4 Neon): the `%if` guards only `devel_key=...`, while the deferred `rpm -q --quiet qubes-repo-devel || echo $devel_key` and its comment stay unconditional, so main's scriptlet queries a package for nothing and expands an unset variable.
- New since then: QubesOS/qubes-core-admin-linux#254 was merged on main (15 Dec 19:51 UTC): qubes-receive-updates checks against the keys of the enabled repositories. `release4.3` doesn't have it. rpmdb keys still decide what dnf installs from the local update repository (`qubes-cached.repo`, `gpgcheck = 1`).

## Options

A. Keep `e00a3b0` and reject the round-4 point (main's dead query is harmless).
B. Move the whole devel key part into the `%if`: it prepends the deferred lookup to `remove_keys`, and the `systemd-run` line loops over `$remove_keys` only.
C. As B, with a separate variable inside the `%if` (`devel_key='$(...)'`) and `for k in $devel_key $remove_keys`.
D. Look the package up in `%posttrans` inside the `%if` (the PR head's line).

## Trade-offs

- A: main's spec shows an `%if` that guards half of the logic, and main's scriptlet runs a query whose answer nothing uses.
- B: everything about the devel key sits inside the `%if`; main's scriptlet has no devel part and no unset variable. `remove_keys` carries a command substitution that the unit's `sh` evaluates, which the comment has to say.
- C: the same behaviour as B with a clearer name, but `$devel_key` is unset on main.
- D: plainest text, but `qubes-repo-devel` imports its key 5 s after its install, so one installed in the 5 minutes after a qubes-release update loses the key (container arm `r43-pr-head-repo-devel-during`). Rounds 1 to 3 blocked on that.

## Maintainers' preference, with evidence

- b2387d6 (marmarek, "Remove old keys", Fixes QubesOS/qubes-issues#8632): key cleanup lives in the `remove_keys` list and its deferred `systemd-run` line.
- qubes-meta-packages `rpm_spec/qubes-dom0-meta-packages.spec.in`, `%posttrans -n qubes-repo-contrib`: marmarek's key scriptlets run their `rpm -q` checks inside the deferred command.
- Repository guide, section 8: keep devel definitions apart from release ones. The `%if` lets one commit stay right on main and when cherry-picked to `release4.3`.

## Choice

B. Unchanged from `e00a3b0`: the key list, one key at a time, `%install`, `import_keys`, the 5-minute deferral. On `release4.3` the unit's command is token for token the one the 15 Dec live run tested; on main it loses the devel part.

```
+%if "%{dist_version}" != "devel"
+# A release needs the devel key only with qubes-repo-devel, which imports it
+# itself; look for that package when the keys are removed
+remove_keys="\$(rpm -q --quiet qubes-repo-devel || echo gpg-pubkey-1cbe626c-6942a63f) $remove_keys"
+%endif
...
-systemd-run --on-active=5min sh -c "rpm -e $remove_keys; rpm --import $import_keys"
+# One rpm -e removes nothing if any key is missing, so remove them one by one
+systemd-run --on-active=5min sh -c "for k in $remove_keys; do \
+    rpm -q --quiet \$k && rpm -e \$k; done; rpm --import $import_keys"
```

Decision after round 1 (clean, GPT 6.3 Astra chose B): B, with the comment of the `%if` reworded to "Only qubes-repo-devel needs the devel key on a release. Check for it when the timer fires, as it may be installed after this update." Answers in `round-1/RESPONSES.md`. Commit 48c75bc (tree f125f303) on main, cherry-picked as 954066e (tree 5d4c4374) onto release4.3 for the live build. Round 2 reworded only the commit message: the final commit is 82e72a9 (same tree f125f303), cherry-picked as 0a1ceca (same tree 5d4c4374). The builds of 16 Dec, and so the container arms and the live run, used 48c75bc and 954066e, which have exactly these trees; only the changelog line inside the packages names the old subject and hash.

Commit: one commit on main `f5da609`, written again from this diff, bare `QubesOS/qubes-issues#11404` last (neither this PR nor QubesOS/qubes-anaconda#42 alone fixes every install), no trailer. Verification: CI's build job for main and `release4.3`, the 7 container arms, CI's install job, and the live run again with the new `release4.3` build (stock, revision, `qubes-repo-devel` installed during the delay, reverted, R4.3 and Fedora packages still accepted).
