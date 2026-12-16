# Facts for the description of unman/shaker#37

Written by Claude Opus 5.5 on 16 Dec 2026 from the final diff (one commit, unchanged since 12 Dec), the proof page
and its logs, and the repository at `main` 963a992. Nobody has commented on or reviewed the PR.

PR title (unchanged): `qubes-builder, qubes-doc: update GitHub CLI signing key [bug:mid]`

Proof page (all logs and commands): PROOF_URL. Its tables are A (live runs on Qubes OS) and B (containers).

Placement: V = visible description, T = the bold "Testing and verification" fold, F = the plain fold with the
decisive lines below it, P = proof page only (leave out of the text).

## What breaks (V)

- Applying the `qubes-doc.install` or `qubes-builder.install` state fails at `pkg.installed`: dnf rejects the `gh`
  package with `Transaction failed: Signature verification failed`, and `gh` is not installed. The other states of
  the step run, so the failure shows up as one failed state.
- Cause: the bundled `gh.asc` holds only GitHub CLI key `23F3D4EA75716059`, which expired on 2026-09-05. Current
  `gh` packages are signed with GitHub's newer key `5612B36462313325`. The `gpgkey` line of `gh-cli.repo` names the
  same expired key on keyserver.ubuntu.com, so dnf's own key import fails as well ("Import of the key didn't help,
  wrong key?").

## The change (V)

- Both `gh.asc` files become GitHub's current keyring file,
  https://cli.github.com/packages/githubcli-archive-keyring.asc, and the `gpgkey` line of both `gh-cli.repo` files
  points at that URL, as the `gh-cli.repo` that GitHub publishes does.
- Why this way (one clause at most): both files are then exactly the files GitHub publishes, so a reviewer can check
  each with one sha256. The keyring still carries the old key next to the new one.
- One way to check the key data without trusting the PR (V, a three-row table at most, or F):
  - SHA-256 of the new `gh.asc` = GitHub's keyring file: `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd`
    (checked 12 and 16 Dec 2026)
  - old key, still in the keyring, expired 2026-09-05: `2C61 0620 1985 B60E 6C7A  C873 23F3 D4EA 7571 6059`
  - new key, created 2026-04-07, signs current packages: `7F38 BBB5 9D06 4DBC B3D8  4D72 5612 B364 6231 3325`
- The `gpgkey` change matters when the key isn't in the rpm database yet: then dnf fetches the key from that line.
  On `main` that fetch gets the expired key and fails; with the PR it gets GitHub's keyring and works (F, or one
  clause; table B rows `main-noimport` and `pr-noimport`).

## Commit message (the text may reuse it; it is unchanged)

```
qubes-builder, qubes-doc: update GitHub CLI signing key

The bundled gh.asc only has GitHub CLI key 23F3D4EA75716059, which
expired on 2026-09-05. Current gh packages are signed with
5612B36462313325, so rpm rejects them and installing gh fails.

Replace gh.asc with https://cli.github.com/packages/githubcli-archive-keyring.asc
and point gpgkey in gh-cli.repo at the same URL, matching the
gh-cli.repo that GitHub publishes.
```

## Testing and verification (T, three to five plain sentences)

- Where and how: on Qubes OS 4.3.2 (bare metal), both install states applied with `qubesctl` to throwaway
  Fedora 44 qubes, from `main` and from this branch, gh 2.107.0 (table A).
- Before and after: on `main` both states fail at `gh` with `Signature verification failed`; with this branch both
  install `gh` 2.107.0 and import the new key.
- The formulas' own templates are `fedora-42` (qubes-doc) and `fedora-43-minimal` (qubes-builder). In Fedora 42,
  43 and 44 containers, the formula's two steps (`rpm --import` of `gh.asc`, then `dnf install gh`) fail on `main`
  and with this commit reverted, and install gh 2.107.0 with this branch, also without the import step (table B).
- Caveat a reviewer will see: on Fedora 44 each state still reports one failed package after this change,
  `nodejs` for qubes-doc and `pacman-key` for qubes-builder. Both are package names, unrelated to the key.
- Not tested: a live run on the formulas' own templates, and the `create` and `clone` states.
- Proof link: PROOF_URL

## Decisive lines (F, below the testing fold)

The formula's two steps in a Fedora 44 qube on Qubes OS 4.3.2 (table A3; commands and output shortened to the
result lines, full ones on the proof page):

```
# main
$ rpm --import /etc/pki/rpm-gpg/gh.asc; dnf -y install gh
Transaction failed: Signature verification failed.
OpenPGP check for package "gh-2.107.0-1.x86_64" (...) from repo "gh-cli" has failed: Import of the key didn't help, wrong key?

# this branch
$ rpm --import /etc/pki/rpm-gpg/gh.asc; dnf -y install gh
Complete!
$ gh --version
gh version 2.107.0 (2026-12-10)
```

And the state, `qubesctl --skip-dom0 --targets=<qube> state.apply qubes-doc.install` (table A1):

```
# main
            ID: qubes-doc_install
        Result: False
                      Transaction failed: Signature verification failed.
# this branch
gh version 2.107.0 (2026-12-10)
gpg-pubkey-7f38bbb59d064dbcb3d84d725612b36462313325-69d4e1f8 GitHub CLI <opensource+cli@github.com> public key
```

## Leave out (P or nowhere)

- How the bug was found, and the history of the PR.
- The test hosts' network setup (a proxy in dom0 stood in for the update proxy) and the qubesd restart during one run.
- `rpm --import` warns about the expired old certificate and still exits 0 (on the proof page).
- The caching-proxy branch of `install.sls` (it rewrites only `baseurl` and `metalink`).
- No issue exists, so there is no `Fixes` line.
- Don't write the AI disclosure sentence: it is added after the text.
