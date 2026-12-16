# Facts for the description of unman/shaker#37

Written by Claude Opus 5.5 on 16 Dec 2026 from the final diff (one commit, unchanged since 12 Dec), the proof page
and its logs, and the repository at `main` 963a992. Revised the same day after the plan round
(`COUNCIL/RESUBMIT-V3-unman-shaker-PR-37-plan/round-1`). Nobody has commented on or reviewed the PR.

PR title (unchanged): `qubes-builder, qubes-doc: update GitHub CLI signing key [bug:mid]`

Proof page (all logs and commands): PROOF_URL. Its tables are A (live runs on Qubes OS) and B (containers).

Placement: V = visible description, T = the bold "Testing and verification" fold, F = a plain fold below it, P =
proof page only (leave out of the text).

## What breaks (V)

- The qubes-doc and qubes-builder formulas can no longer install the GitHub CLI. When their install states run,
  dnf rejects the `gh` package with `Transaction failed: Signature verification failed`, and `gh` is not installed.
- The first sentence of the text names no file, state or variable. The state names (`qubes-doc.install`,
  `qubes-builder.install`) belong in the traces.

## Cause (V)

- The bundled `gh.asc` holds only GitHub CLI key `23F3D4EA75716059`, which expired on 2026-09-05. GitHub signs
  current `gh` packages with a different key, `5612B36462313325`, which that file doesn't have.
- The `gpgkey` line of `gh-cli.repo` names the same old key on keyserver.ubuntu.com. When the signing key is
  missing, dnf imports the key from that line, and it can't verify the package either: dnf reports "Import of the
  key didn't help, wrong key?".

## The change (V)

- Both `gh.asc` files become GitHub's current keyring file,
  https://cli.github.com/packages/githubcli-archive-keyring.asc, and the `gpgkey` line of both `gh-cli.repo` files
  points at that URL.
- Why this way (one clause at most): both files are then exactly the files GitHub publishes, the keyring at that
  URL and https://cli.github.com/packages/rpm/gh-cli.repo.

## Testing and verification (T, three to five plain sentences, then the proof link)

- Live: on Qubes OS 4.3.2 (bare metal), both install states applied with `qubesctl` to throwaway Fedora 44 qubes.
  On `main` both fail at `gh` with `Signature verification failed`; with this branch both install `gh` 2.107.0 and
  import the new key (table A).
- Containers: in Fedora 42, 43 and 44 containers, the formula's two steps (`rpm --import` of `gh.asc`, then
  `dnf install gh`) fail on `main` and with this commit reverted, and install gh 2.107.0 with this branch, also
  without the import step (table B). Fedora 42 and 43 are the releases of the formulas' templates, `fedora-42`
  (qubes-doc) and `fedora-43-minimal` (qubes-builder).
- Caveat a reviewer will see: on Fedora 44 each state still reports one failed package with this branch, `nodejs`
  for qubes-doc and `pacman-key` for qubes-builder. Both are package-name problems, unrelated to the key.
- Not tested: a live run on the formulas' own templates, and the `create` and `clone` states.
- Proof link: PROOF_URL

## Key data (F, a plain fold of its own, the first one below the testing fold)

A three-row table:

| | |
|---|---|
| SHA-256 of the new `gh.asc` and of GitHub's keyring file | `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd` |
| Old key, still in the keyring, expired 2026-09-05 | `2C61 0620 1985 B60E 6C7A  C873 23F3 D4EA 7571 6059` |
| New key, created 2026-04-07, signs current packages | `7F38 BBB5 9D06 4DBC B3D8  4D72 5612 B364 6231 3325` |

## Before: `main` (F, a plain fold for this run)

Throwaway Fedora 44 qubes on Qubes OS 4.3.2; commands and output shortened to the result lines (the full ones are on
the proof page):

```
$ rpm --import /etc/pki/rpm-gpg/gh.asc; dnf -y install gh
Transaction failed: Signature verification failed.
OpenPGP check for package "gh-2.107.0-1.x86_64" (...) from repo "gh-cli" has failed: Import of the key didn't help, wrong key?
$ qubesctl --skip-dom0 --targets=<qube> state.apply qubes-doc.install
            ID: qubes-doc_install
        Result: False
                      Transaction failed: Signature verification failed.
```

## After: this branch (F, a plain fold for this run)

The same commands with this branch. The state still reports `Result: False`, now for `nodejs` (the caveat above),
while `gh` is installed and the new key imported:

```
$ rpm --import /etc/pki/rpm-gpg/gh.asc; dnf -y install gh
Complete!
$ gh --version
gh version 2.107.0 (2026-12-10)
$ qubesctl --skip-dom0 --targets=<qube> state.apply qubes-doc.install
            ID: qubes-doc_install
        Result: False
       Comment: The following packages failed to install/update: nodejs
$ gh --version; rpm -q gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n' | grep -i 'GitHub CLI'
gh version 2.107.0 (2026-12-10)
gpg-pubkey-7f38bbb59d064dbcb3d84d725612b36462313325-69d4e1f8 GitHub CLI <opensource+cli@github.com> public key
```

## Leave out (P or nowhere)

- How the bug was found, and the history of the PR.
- The test hosts' network setup (a proxy in dom0 stood in for the update proxy) and the qubesd restart during one run.
- `rpm --import` warns about the expired old certificate and still exits 0 (on the proof page).
- The `qubes-builder.install` lines: they match the qubes-doc ones, with `pacman-key` instead of `nodejs`.
- The caching-proxy branch of `install.sls` (it rewrites only `baseurl` and `metalink`).
- Any claim that dnf will pick up GitHub's next key by itself: not tested.
- No issue exists, so there is no `Fixes` line.
- Don't write the AI disclosure sentence: it is added after the text.
