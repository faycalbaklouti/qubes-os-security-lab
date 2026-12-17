# End-to-End Proof: QubesOS/qubes-builder-rpm#161

PR head tested: `5c45ce33b283b5ef3911347a61134eb0aaed1bbd` (base: `0839bbf74a8ac766fe1b0309f51b6cd43876b103`)

## Environment

- OS: `Fedora release 44 (Forty Four)` (`dnf5-<public-ip>-1.fc44.x86_64`, `rpm-6.0.2-1.fc44.x86_64`, `gnupg2-2.4.9-16.fc44.x86_64`, KSM enabled on L0 host)
- Live upstream repository tested: `https://dl.google.com/linux/chrome/rpm/stable/x86_64` (`google-chrome-stable-159.0.8154.58-1.x86_64.rpm`)

## Results

| Step in Fedora 44 with live `dl.google.com` | Stock (`0839bbf`) | PR #161 (`5c45ce3`) |
|---|---|---|
| Generated `google-chrome.repo` | `http://`, no `repo_gpgcheck` | `https://`, `gpgcheck=1`, `repo_gpgcheck=1` |
| `rpm --import google-linux_signing_key.pub` | Rejected legacy `A040830F7FAC5991` / `4F30B6B4C07CB649`; lacked current subkeys `FD533C07C264648F` & `1D09C015006FEAB8` | Imported cleanly (`EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796` with current subkeys) |
| `dnf -y --repo=google-chrome makecache` | Fetched unverified HTTP `repomd.xml` | Verified HTTPS `repomd.xml` GPG signature (`rc=0`) |
| `rpmkeys --checksig` on live `google-chrome-stable-159.0.8154.58-1.x86_64.rpm` | `rc=1` (`digests SIGNATURES NOT OK`) | `rc=0` (`digests signatures OK`) |

## Scope Not Covered

A full `qubes-template-fedora-44` image build (`qb template all`) was not run; `template_rpm/add_3rd_party_software.sh` and `google-linux_signing_key.pub` are the only files touched by this PR and were executed directly on Fedora 44 against Google's live repository.
