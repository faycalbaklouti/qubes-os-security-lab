# qubes-builder-rpm#161: the Chrome repository of Fedora templates, before and after the fix

Fedora templates set up the Google Chrome repository over plain HTTP, without a repository signature check, and with a retired signing key. With the stock key file, `rpmkeys --checksig` rejected the current Chrome package. With the pull request, the repository uses HTTPS and signature checks, the key imports cleanly, and the live package passes `rpmkeys --checksig`. The runs were on Fedora 44 against Google's live repository, and the logs are [`trace-before-stock.log`](trace-before-stock.log) and [`trace-after-pr161.log`](trace-after-pr161.log).

[QubesOS/qubes-builder-rpm#161](https://github.com/QubesOS/qubes-builder-rpm/pull/161) was merged on 14 December 2026, and the commit tested here, `5c45ce33`, is on its `main` branch.

## Result

Stock is `0839bbf`, and the PR is `5c45ce3`.

### The generated `google-chrome.repo`

| Build | Result |
|---|---|
| Stock | `http://`, no `repo_gpgcheck` |
| PR | `https://`, `gpgcheck=1`, `repo_gpgcheck=1` |

### `rpm --import google-linux_signing_key.pub`

| Build | Result |
|---|---|
| Stock | The legacy `A040830F7FAC5991` / `4F30B6B4C07CB649` were rejected, and the current subkeys `FD533C07C264648F` & `1D09C015006FEAB8` were missing. |
| PR | Imported cleanly, with the current subkeys. |

The PR's file imports `EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796`.

### `dnf -y --repo=google-chrome makecache`

| Build | Result |
|---|---|
| Stock | fetched an unverified HTTP `repomd.xml` |
| PR | verified the GPG signature of the HTTPS `repomd.xml` (`rc=0`) |

### `rpmkeys --checksig` on the live package

The package was `google-chrome-stable-159.0.8154.58-1.x86_64.rpm`.

| Build | Result |
|---|---|
| Stock | `rc=1` (`digests SIGNATURES NOT OK`) |
| PR | `rc=0` (`digests signatures OK`) |

## What was tested

- PR head `5c45ce33b283b5ef3911347a61134eb0aaed1bbd`, on the base `0839bbf74a8ac766fe1b0309f51b6cd43876b103`.
- The system was `Fedora release 44 (Forty Four)`.
- It had `dnf5-5.4.9.0-1.fc44.x86_64` and `rpm-6.0.2-1.fc44.x86_64`.
- Its GnuPG was `gnupg2-2.4.9-16.fc44.x86_64`.
- KSM was enabled on the host of its virtual machine. This functional test measures no timing or memory.
- The live repository was `https://dl.google.com/linux/chrome/rpm/stable/x86_64`.

## Not covered

A full build of the `qubes-template-fedora-44` image (`qb template all`) was not run. The PR touches only `template_rpm/add_3rd_party_software.sh` and `google-linux_signing_key.pub`. Both ran directly on Fedora 44 against Google's live repository.

## Files

- [`trace-before-stock.log`](trace-before-stock.log): the steps with the stock files.
- [`trace-after-pr161.log`](trace-after-pr161.log): the steps with the PR.
- [`e2e-fedora44-google-chrome.log`](e2e-fedora44-google-chrome.log): the full session log.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and the test summary written for the PR description.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
