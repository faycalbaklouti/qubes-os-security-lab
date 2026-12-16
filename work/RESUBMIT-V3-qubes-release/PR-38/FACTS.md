# Facts for the body of QubesOS/qubes-qubes-release#38 (16 Dec 2026 revision)

Placement: V = visible text, T = the bold "Testing and verification" fold, F = plain trace folds below it, P = proof page only, X = leave out.
The PR has one commit; its message is in the patch given as the diff. The title becomes the commit subject plus the tag: "Remove unused signing keys from rpmdb [sec:mid]".
Repository: the maintainer writes very short bodies (median 3 visible words). Keep the visible part to the facts below, for the package maintainer, no headings.

## Security grounds (V, first paragraph, before any file or variable name)

- Attacker: a compromised UpdateVM. It can't sign anything, but it chooses which files dom0 receives as updates.
- Boundary: UpdateVM to dom0. On R4.3, dom0 accepts an update package signed by any key in its RPM database (rpmdb), and dnf installs from the local update repository against the same keys.
- Precondition: a default install from the R4.3.2 ISO, with nothing opted in. Such a dom0 trusts two keys that no dom0 repository uses: the devel host packages key `1cbe626c` and the R4.3 community templates key `b8d0b898`.
- Limit: the UpdateVM can only send packages that Qubes OS already signed with those keys, for example devel builds. Qubes has signed devel builds that are newer than the R4.3 ones (the devel `qubes-rpm-oxide-0.2.9-1.1.fc41` is offered as an upgrade over R4.3's `0.2.9-1.fc41`).
- Shown (one short clause, no test narration): on Qubes OS 4.3.2 with the keys of a fresh install, dom0 accepted a devel build of `qubes-rpm-oxide` sent by the UpdateVM and offered it as an upgrade. It was not installed. With this change, dom0 refused the same build once the cleanup had run.

## Who is affected, and since when (V, short)

- Every dom0 installed from the R4.3 ISOs has the R4.3 community templates key. R4.3.2 installs also have the devel host key: qubes-release ships its key file since 4.3-5 (commit eb9fde6 "Add devel release key", for QubesOS/qubes-issues#10973).
- Systems upgraded from R4.2 may still have the R4.2 community templates key `6d5c71b3` (P: seen only in a container seeded with the R4.2-era keys, not on a real upgraded system).

## Cause (V, one sentence each)

- The installer imports every key file in `/etc/pki/rpm-gpg`. QubesOS/qubes-anaconda#42 changes that for new installs; this PR handles existing installs.
- The `%posttrans` cleanup can't remove them today. It doesn't list them, and its single `rpm -e` of 11 old keys removes nothing when any of them is missing. Fresh R4.3 installs have none of the 11, so on those systems the cleanup never removes anything. (Shown live with stock 4.3-6: 11 `is not installed` errors, all keys kept; the unit still ends successfully because `rpm --import` runs last.)

## What the change does (V, in behaviour terms)

- On update, remove the R4.2, R4.3 and devel community templates keys.
- On a release (not devel), also remove the devel host key, unless qubes-repo-devel is installed when the timer fires. On devel (`main`) the devel host key is the release key, so the `%if` leaves all devel-key handling out of main's scriptlet.
- Remove the keys one at a time and skip the ones that aren't installed.
- Everything else stays: the package ships the same files (`/etc/pki/rpm-gpg` unchanged), imports the same keys, and the cleanup still runs 5 minutes after the update.
- dom0 doesn't need the removed keys: qvm-template checks templates with its own key files, and qubes-repo-devel imports the devel host key itself.

## Why this design (V, at most two sentences; a maintainer would ask about the delayed check)

- qubes-repo-devel imports the devel key a few seconds after its own install, through its own timer. If the check ran in `%posttrans`, a qubes-repo-devel installed during the 5-minute delay would lose its key, as the PR's earlier version did in a container test (P). So the check runs in the timer's shell, when the keys are removed.
- It reuses the removal list and timer added in b2387d6 ("Remove old keys", Fixes QubesOS/qubes-issues#8632). Which keys a new install imports stays the installer's job.

## Backport (V, one clause)

- Meant for R4.3 too: the commit cherry-picks onto `release4.3` with the same diff. On `main`, QubesOS/qubes-core-admin-linux#254 (merged 15 Dec) already makes qubes-receive-updates check against the keys of the enabled repositories; `release4.3` doesn't have that.

## Testing and verification (T: three to five plain sentences, then the proof link)

- Where: a Qubes OS 4.3.2 dom0 (running in a KVM virtual machine) with the key set of a fresh install, UpdateVM `sys-net`. The package was built with this repository's CI build job (qubes-builderv2, host-fc41) from `release4.3` plus this commit, installed with dnf, and its real 5-minute timer fired.
- The UpdateVM played a compromised one: a two-line script bind-mounted over its download script sent a chosen signed RPM through the normal `qubes.ReceiveUpdates` path. The dom0 command each time: `qubes-dom0-update --clean --downloadonly -y`.
- Before (stock `qubes-release-4.3-6`): dom0 accepted the devel build (exit 0).
- After: the timer removed `b8d0b898` and `1cbe626c`; dom0 refused the devel build (exit 1, `Error canonicalizing`). Regression check: the R4.3 build of the same package and a Fedora 41 package (`tree-2.1.0-6.fc41`) were still accepted.
- The real qubes-repo-devel 4.3.9-1, installed after the update but before the timer fired, kept the devel key; removing it again removed the key through its own `%postun`.
- Reverted to stock: the stock cleanup removed nothing and dom0 accepted the devel build again.
- Also (P, may be one clause in T): CI's build job succeeded on `main` and `release4.3`; the file lists equal stock (25 files on release4.3, 26 on main); both scriptlets pass `sh -n` and ShellCheck; main's scriptlet has no devel-key line; seven container cases of the scriptlets (stock, this change, qubes-repo-devel installed before and during the delay, the PR's earlier version, main stock and main with this change) give the key sets the live run shows where they overlap, and main with this change keeps the devel host key; CI's install job installs both builds with dnf exit 0 (its `%posttrans` can't start the timer there because the CI container has no systemd; the stock scriptlet calls systemd-run the same way).
- Not tested (T, one sentence): no devel (`main`) dom0 was tested live, only its build, scriptlet and the container cases; no real R4.2-to-R4.3 upgraded system.
- Proof link: PROOF_URL (full logs, scripts, build logs).

## Decisive lines (F: plain folds, verbatim from the live log of 16 Dec; "..." marks omitted lines)

Before, stock qubes-release-4.3-6:
```
=== 1. BEFORE: stock qubes-release-4.3-6, the UpdateVM sends the devel build
qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  signed by key: EdDSA/SHA256, Mon 22 Dec 2025 01:24:29 PM UTC, Key ID c7abbe591cbe626c
```

After, with this change (release4.3 build), once the timer fired:
```
dom0 rpmdb keys after the timer fired:
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
--- the UpdateVM sends the devel build again
qubes-dom0-update exit: 1
  errors: Error canonicalizing /var/tmp/qubes-updates-tmpygjietg8.UNTRUSTED/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
--- regression: the UpdateVM sends the R4.3 build
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
--- regression: the UpdateVM sends a Fedora 41 package
qubes-dom0-update exit: 0
  received: tree-2.1.0-6.fc41.x86_64.rpm
```

qubes-repo-devel 4.3.9-1 installed during the delay:
```
dom0 rpmdb keys with qubes-repo-devel installed:
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
```

Reverted to stock 4.3-6 (its own timer):
```
dom0 sh[489331]: error: package gpg-pubkey-fdb19c98-56fd6333 is not installed
...
dom0 systemd[1]: run-rdefaa5bbee5f420ab5fdd039938888ea.service: Deactivated successfully.
dom0 rpmdb keys after the stock timer fired:
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
--- the UpdateVM sends the devel build
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
```

## Trailer (last lines)

- `Related to QubesOS/qubes-issues#11404` (not `Fixes`: the installer half is QubesOS/qubes-anaconda#42; the commit message ends with the bare issue reference).
- Then the one-sentence AI disclosure. The lane adds it; the writer leaves it out.

## Leave out (X)

- The PR's history: earlier versions, force-pushes, reviews of our own drafts, how the bug was found.
- Lab, host, VM and lane names, KSM, our tool names, model names.
- The 12 Dec run and its numbers; anything not on the 16 Dec proof page.
- Line-by-line narration of the diff.
