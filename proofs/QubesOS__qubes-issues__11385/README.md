# qubes-issues#11385: google-chrome.repo of the Fedora 44 template

The Google Chrome repository file in the official Fedora templates uses plain HTTP, no repository signature check and a key file with Google's retired signing key ([QubesOS/qubes-issues#11385](https://github.com/QubesOS/qubes-issues/issues/11385)). A Fedora 44 container tested the official fedora-44-xfce template file and the patched file. dnf talked to the real Google repository.

As of 18 December 2026 this is fixed. [QubesOS/qubes-builder-rpm#161](https://github.com/QubesOS/qubes-builder-rpm/pull/161) switched the file to HTTPS, `repo_gpgcheck=1` and the current Chrome key. It was merged on 14 December 2026 at 12:45 UTC, and marmarek closed the issue as completed at the same time.

## Result

| Repository file | Signature check of the Chrome package | Test install |
|---|---|---|
| official | `digests SIGNATURES NOT OK` | exit code 1 |
| patched | `digests signatures OK` | exit code 0 |

The official template's repository file:

```text
[google-chrome]
name=google-chrome - $basearch
baseurl=http://dl.google.com/linux/chrome/rpm/stable/$basearch
enabled=1
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/google-linux_signing_key.pub
```

In the template the repository is disabled by an override, so this applies once a user enables it: dnf lists it as `disabled` (`f5-override-effective.txt`).

## Files

The files are unchanged copies from the test run. Only lab host names, addresses and instance IDs would have been replaced.

- [`f5-official-fedora-44-xfce-202609140233.txt`](f5-official-fedora-44-xfce-202609140233.txt), 2921 bytes: the repository files, the key and the dnf overrides of the official template
- [`f5-dnf-pre.txt`](f5-dnf-pre.txt), 1231 bytes: metadata and signature check with the official file
- [`f5-dnf-post.txt`](f5-dnf-post.txt), 1192 bytes: the same with the patched file
- [`f5-install-pre.txt`](f5-install-pre.txt), 695 bytes: the test install with the official file
- [`f5-install-post.txt`](f5-install-post.txt), 695 bytes: the same with the patched file
- [`f5-override-effective.txt`](f5-override-effective.txt), 91 bytes: the repository as dnf sees it with the template's overrides

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
