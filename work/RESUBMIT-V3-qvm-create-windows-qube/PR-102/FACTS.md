# FACTS: QubesOS/qvm-create-windows-qube#102 (revised)

Title (fixed, don't change it): `install.sh: Verify signature of HEAD instead of root commit [sec:mid]`
The PR has one commit; its message is in the diff file. The repository's maintainers are marmarek and fepitre.

Placement: V = visible text, T = inside the bold "Testing and verification" fold, F = a plain fold below it with only
the decisive lines, P = proof page only (don't put it in the text), X = leave out.

## Security grounds (V, first, before any file or function name)

- Attacker: someone who controls the GitHub repository that the installer clones, but holds no maintainer signing key.
  They control the commits that clone gets.
- Effect and boundary: they can get their code into dom0. `install.sh` copies `qvm-create-windows-qube` from the clone's
  HEAD into dom0's `/usr/bin`, and users then run that program in dom0 to create Windows qubes.
- Precondition: the user installs or reinstalls the tool with `install.sh`, as the README's install and update steps
  say. Only those users are affected.
- Shown: on Qubes OS 4.3.2, `install.sh` from `master` printed "Good signature" (for the repository's first commit,
  signed in 2019) and copied the program from an unsigned commit on top of the signed history into dom0.

## What goes wrong and why (V)

- `install.sh` runs `git verify-commit` on the repository's root commit, from 2019, not on HEAD. Every HEAD that has
  that history passes, and the "Good signature" line is the same for all of them. So the out-of-band key check that the
  installer's own prompt asks for can't catch a tampered HEAD.
- (P) Context, only if it helps: the README asks users to review `install.sh` before running it; the signature check
  is what covers the much longer `qvm-create-windows-qube` that it installs.

## The change (V)

- `install.sh` verifies HEAD instead. An unsigned tip, or one signed with a key that isn't in `maintainers.asc`, now
  stops the installation before anything is copied to dom0, and the key gpg prints is the one that signed the commit
  being installed.
- One line changes; there is no other signature check in the repository.

## Limits (V, one or two sentences; they change how maintainers merge and what users check)

- Merge condition: the tip of `master` must be signed by a key in `maintainers.asc`, or the installation stops. A merge
  made in GitHub's web interface fails: this repository's own web merge `f542537` (2023, signed with GitHub's key)
  gives "Can't check signature: No public key". The 16 most recent `master` commits, including fepitre's merge
  `c8a9cb0`, are signed with keys from `maintainers.asc`, so the current tip `3da35c5` passes.
- The keys still come from `maintainers.asc` in the same clone. So someone who controls the repository can add a key
  there and sign HEAD with it; the check then passes and gpg prints that key. That printed key is what the user is
  asked to verify out of band, and now it belongs to the code being installed. (Shown with a throwaway key; P has the
  log.)

## Testing and verification (T: three to five plain sentences)

- Where: dom0 of a bare-metal Qubes OS 4.3.2 system (Xen 4.19.6). `install.sh` ran unchanged, as root, six times: with
  a Fedora 44 default template (`master`, this branch, and this branch with the fix reverted) and with a Debian 13
  default template (this branch). The test host has no internet for qubes, so the clone URL was
  pointed at local mirrors: the upstream history (tip `3da35c5`, signed by Marek), and the same history plus one
  unsigned commit that adds a marker line to `qvm-create-windows-qube`.
- Before and after: with the tampered mirror, `install.sh` from `master` printed "Good signature" for the 2019 commit,
  exited 0 and installed the tampered program. This branch stopped at the check, exited 1 and installed nothing, with
  both templates. With the fix reverted, the result was the same as on `master`.
- Normal use: with the upstream mirror, this branch showed Marek's signature on `3da35c5` and installed a program
  byte-identical to upstream's, with both templates. A real GitHub clone through the installer's URL passes the new
  check too (checked outside Qubes OS with the same command).
- Not tested: a full installation cloning from GitHub itself (no internet on the test host), creating a Windows qube
  with the installed program (the program is unchanged), and starting `install.sh` as the dom0 user with `sudo`.
- Proof page with all logs and scripts: PROOF_URL

## Decisive lines (F: one plain fold per run, these lines only, copied from the logs with long hashes cut to "...";
## the lines starting with "---" are written by the test script; qube names are role names, the logs use unique names)

Before, `master`, tampered clone (Fedora 44):

```text
dom0# RESOURCES_QUBE=windows-mgmt bash install.sh test-net
gpg: Signature made Sat Nov 30 07:48:44 2019 UTC
gpg: Good signature from "Elliot Killick <elliotkillick@zohomail.eu>" [unknown]
[+] Installation complete!
--- install.sh exit code: 0
--- after: install.sh wrote /usr/bin/qvm-create-windows-qube, sha256 f54dd83e... (upstream file at 3da35c5: edda09be...); first 2 lines:
#!/bin/bash
# TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

After, this branch, tampered clone (Fedora 44; Debian 13 gives the same result):

```text
dom0# RESOURCES_QUBE=windows-mgmt bash install.sh test-net
[i] Please check for a "Good signature" from GPG (Verify it out-of-band if necessary)...
gpg: Total number processed: 3
[!] An unexpected error has occurred! Exiting...
--- install.sh exit code: 1
--- after: install.sh wrote no /usr/bin/qvm-create-windows-qube
```

Normal use, this branch, upstream clone (Fedora 44; Debian 13 gives the same result):

```text
dom0# RESOURCES_QUBE=windows-mgmt bash install.sh test-net
gpg: Signature made Fri Dec 11 12:46:12 2026 UTC
gpg: Good signature from "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" [unknown]
[+] Installation complete!
--- install.sh exit code: 0
--- after: install.sh wrote /usr/bin/qvm-create-windows-qube, sha256 edda09be... (upstream file at 3da35c5: edda09be...)
```

## Leave out (X)

- How the bug was found, the earlier version of this PR and what it contained, the cleanup after a failed or
  interrupted run (a separate problem, not part of this change), host names, qube names from the logs, KSM, package
  versions beyond the release, the mount namespace and placeholder used on the test host, shellcheck results (same on
  `master` and the branch; P has them).

## Last line of the text

End with this line, exactly: `Fixes QubesOS/qubes-issues#11392`
Don't write any AI-disclosure or model line; it is added afterwards.
