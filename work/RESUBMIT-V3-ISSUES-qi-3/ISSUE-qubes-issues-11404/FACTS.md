# Facts: QubesOS/qubes-issues#11404 (edit of our open issue, in place)

Current title: installer: fresh R4.3 installs trust the devel and community-templates RPM keys in dom0 [sec:mid]
New title (no component prefix): Fresh R4.3 installs trust the devel and community templates RPM keys in dom0 [sec:mid]
Template: Bug report (Markdown template), six headings exactly. Maintainers put the `security` label on this issue.

## Security grounds (open the Brief summary with them)
- Attacker: a compromised UpdateVM. It decides which files it hands to dom0 as updates. It can't sign anything: it can only pick among builds that Qubes already signed with the devel key, which are newer than the R4.3 builds of many dom0 packages.
- Boundary: UpdateVM to dom0. On R4.3, dom0 accepts an update package signed by any key in its RPM database.
- Precondition: a fresh install from the R4.3.2 ISO, nothing opted in. That is the default.
- Shown: on an R4.3.2 dom0 with the key set of a fresh install, `qubes-dom0-update --clean --downloadonly -y` accepted a devel-signed build of `qubes-rpm-oxide` sent by the UpdateVM, and dnf offered it as an upgrade. It was not installed; no full devel upgrade of dom0 was tried.

## What the user sees
- A fresh R4.3 dom0 trusts two RPM signing keys that no dom0 repository uses: "Qubes OS Devel Host Packages Signing Key" (`1cbe626c`) and "Qubes OS Release 4.3 Community Templates Signing Key" (`b8d0b898`). Its repository files name only Fedora 41, Qubes 4.3 and Qubes 4.3 unstable.

## Steps (as run)
1. In dom0 of a fresh R4.3.2 install: `rpm -qa gpg-pubkey --qf '%{VERSION}  %{INSTALLTIME:date}  %{SUMMARY}\n'`
2. To stand in for a compromised UpdateVM, bind-mount this script over `/usr/lib/qubes/qubes-download-dom0-updates.sh` in the UpdateVM, with `qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm` from `https://yum.qubes-os.org/devel/current-testing/host/fc41/rpm/` in `/tmp`:
   ```
   #!/bin/sh
   exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent /tmp/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
   ```
3. In dom0: `sudo qubes-dom0-update --clean --downloadonly -y`

## Expected / Actual (observations)
- Expected: dom0 has only the keys its repository files name, and refuses the devel build.
- Actual, step 1 (bare-metal R4.3.2 install): five keys; `b8d0b898`, `9baef944` and `1cbe626c` were imported at 10:06:20, during the installer's `%post` scripts:
  ```
  e99d6ad1  Thu 10 Dec 2026 09:40:49 AM UTC  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
  7f3fada4  Thu 10 Dec 2026 09:40:50 AM UTC  Qubes OS Release 4.3 Signing Key public key
  b8d0b898  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Community Templates Signing Key public key
  9baef944  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Unstable Signing Key public key
  1cbe626c  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Devel Host Packages Signing Key public key
  ```
- Actual, step 3: dom0 accepts the devel build and offers it as an upgrade:
  ```
  qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
  qubes-dom0-update exit: 0
    received: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
    signed by key: EdDSA/SHA256, Mon 22 Dec 2025 01:24:29 PM UTC, Key ID c7abbe591cbe626c
  ```

## Cause (one permalink)
- The installer's `50-qubes.ks` runs `rpm --import /etc/pki/rpm-gpg/*`: https://github.com/QubesOS/qubes-anaconda/blob/e2a5faf52c0457d4d44524614924bf214336a375/50-qubes.ks#L3 . Since `qubes-release` started shipping the devel key file for the devel ISOs (QubesOS/qubes-issues#10973), that glob imports it on stable installs too. This is QubesOS/qubes-issues#8632 again: `qubes-release` now imports keys by name, but the installer still uses the glob.

## Why dom0 needs neither key
- `qvm-template` checks templates with the keys in `/etc/qubes/repo-templates/keys`, in a temporary keyring. The opt-in `qubes-repo-devel` package ships and imports the devel key itself.

## Workaround (until a fix lands; keep `1cbe626c` if `qubes-repo-devel` was installed on purpose)
```
sudo rpm -e gpg-pubkey-1cbe626c-6942a63f
sudo rpm -e gpg-pubkey-b8d0b898-663c8aa7
```
- With the two keys removed, the same devel build was refused (`Error canonicalizing ...`), and the normal R4.3 build `qubes-rpm-oxide-0.2.9-1.fc41` still went through.

## Fixes
- Our open PRs carry the explanation: QubesOS/qubes-anaconda#42 (the installer imports only this release's keys) and QubesOS/qubes-qubes-release#38 (removes the two keys from existing installs).
- Current state, new since the issue was filed: QubesOS/qubes-core-admin-linux#254 was merged into main on 15 Dec 2026. It makes dom0 check update packages only against the keys of the repositories the update uses. In that PR's tests, a devel-signed package sent during an update was refused (`digests SIGNATURES NOT OK`). R4.3.2 as released still accepts it.

## Releases
- Affected: Qubes OS 4.3 fresh installs (tested: 4.3.2, `qubes-release-4.3-6`, `anaconda-41.35-3`). Main has #254 merged; the installer glob is still in qubes-anaconda.

## Proof
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md (bare-metal keyring read-only; nested R4.3.2 dom0 with the real sys-firewall UpdateVM for the update runs)

## Notes for the writer
- Our PRs are open and carry the explanation, so the issue stays short and points to them.
- Release line under "Qubes OS release": Qubes OS 4.3.2, fresh install from the ISO (`qubes-release-4.3-6`, `anaconda-41.35-3`).
- The two key listings and the dom0 acceptance lines are short enough to stay visible under Actual behavior; no extra fold needed. The full logs are on the proof page.
- No mentions of people. No lab or host names.
- Last line, exactly: Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
