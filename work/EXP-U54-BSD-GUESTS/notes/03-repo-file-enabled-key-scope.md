# OpenBSD template, drop 1: the repository file is enabled by default, so its key is good for every template name in dom0

Kind: bug, low (hardening of a default; the behaviour is how `qvm-template` works with any extra repository). Not a
security claim against the project. Kept as a tracker note.

## What adding the repository changes in dom0

The guide has the tester copy two files into dom0: `qubes-bsd-guests.repo` into `/etc/qubes/repo-templates/` and
the key into `/etc/qubes/repo-templates/keys/`. Nothing else in dom0 changes: the key is not imported into dom0's
RPM key ring, dom0's package repositories are untouched, and dom0's dnf does not read that directory (it reads
`/etc/yum.repos.d`), so the repository can never supply a dom0 package.

What it can supply is any template. `qvm-template` reads every `*.repo` file in that directory, asks the update
qube which repositories offer a package for the template name, takes the highest version across all enabled
repositories, and checks the package with the key of the repository the update qube names
(`qvm_template.py`: `filter_version`, `get_keys_for_repos`, `download`). It has no notion of "this repository may
only provide openbsd-8".

The project's file has `enabled=1`. From then on, a package called `qubes-template-fedora-44-xfce` (or any other
installed template) with a higher version, signed with the project's key and listed in the project's repository,
is what `qvm-template upgrade` selects for the official template. Whoever holds the release key and controls the
project's GitHub Pages site holds that power on every tester's machine. The same key also signs the project's
Redox releases.

This is not a flaw in the template and nothing suggests misuse. It is the trust a tester gives without being told,
and it is wider than "one OpenBSD template". Qubes ships its own community template repositories switched off
(`enabled = 0` in the stock `qubes-templates.repo`); a user turns them on per command with `--enablerepo`.

## How to see it

A throwaway repository with one dummy package named like an official template (`qubes-template-fedora-44-xfce`
version 99.0, one text file inside, signed with a throwaway key), its repository file shaped like the project's
(`enabled=1`, `gpgcheck=1`, own key). Nothing was installed and the official template was not touched.

```
$ qvm-features fedora-44-xfce template-version ; qvm-features fedora-44-xfce template-release
4.3.0
202609140233

$ cat test-thirdparty.repo
[test-thirdparty]
name=throwaway third-party template repository
baseurl=file:///home/user/repo/
enabled=1
gpgcheck=1
repo_gpgcheck=0
gpgkey=file:///root/audit/RPM-GPG-KEY-test-demo

$ qvm-template --updatevm test-update --repo-files test-thirdparty.repo list --upgrades
Available Upgrades
fedora-44-xfce  0:99.0-1  test-thirdparty

$ qvm-template --updatevm test-update --repo-files test-thirdparty.repo download --downloaddir dl fedora-44-xfce
Downloading 'qubes-template-fedora-44-xfce-0:99.0-1'...
[rc=0]
$ ls dl
qubes-template-fedora-44-xfce-0:99.0-1.rpm

$ rpmkeys --dbpath=<db with only the official Qubes template key> --checksig dl/qubes-template-fedora-44-xfce-0:99.0-1.rpm
dl/qubes-template-fedora-44-xfce-0:99.0-1.rpm: digests SIGNATURES NOT OK
[rc=1]
```

dom0 offered the dummy as the upgrade of the installed official template and accepted the download, because the
package carries a good signature from the key named in the extra repository file. The official key does not
verify it. `--repo-files` adds to the default `/etc/qubes/repo-templates/*.repo`, so this is the same situation as
a file copied into that directory. The upgrade itself was not run.

## What would help

Ship the file with `enabled=0` and give testers the two commands with the repository named:

```
qvm-template --enablerepo=qubes-bsd-guests install openbsd-8
qvm-template --enablerepo=qubes-bsd-guests upgrade openbsd-8
```

Then the repository is consulted only when the tester asks for it, and only for the template named on the command
line.

That narrows when the repository is asked; it does not take the key out of dom0's trust. dom0 looks the key up by
the repository name that the update qube reports, in every repository file, enabled or not
(`get_keys_for_repos` has no check of `enabled`). A tester who wants the key gone between installs removes the two
files again after `qvm-template install`; the installed template keeps working without them. That is what was done
on the lab here. A sentence in the guide ("while these two files are in dom0, this key can sign any template")
would tell testers what they are agreeing to.

## Also checked

- `repo_gpgcheck=0` in the project's file is the same as Qubes' stock template repositories, which set no
  `repo_gpgcheck`. dom0 never parses repository metadata; the update qube does, and dom0 trusts only the package
  signature. The project still publishes a signed `repomd.xml`; nothing checks it.
- The package entry uses `xml:base` to point at the GitHub release asset. dom0 never sees that URL; the update
  qube downloads the file and dom0 verifies it (`rpmcanon` while it streams in, `rpmkeys --checksig` afterwards).

## Evidence

- dom0's `qvm_template.py` from `qubes-core-admin-client-4.3.36` (sha256 `86c489a7...19fb`).
- `logs/10-live-install.log` (what the install changed in dom0), `logs/17-live-repo-scope.log` (the listing and
  download test).
- Tier: dom0 code and live (nested Qubes OS 4.3.2). The dummy package was only listed and downloaded.
