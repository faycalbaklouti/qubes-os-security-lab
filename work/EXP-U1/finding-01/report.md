# Finding 01: fresh R4.3 installs trust the Devel and Community Templates keys for dom0 packages

A freshly installed Qubes OS 4.3.2 dom0 has five package signing keys in its RPM keyring, but its
repository files name only three of them. The other two are the "Qubes OS Devel Host Packages Signing
Key" (`1cbe626c`) and the "Qubes OS Release 4.3 Community Templates Signing Key" (`b8d0b898`). dom0
accepts any package signed with any key in that keyring when the UpdateVM sends it, so a compromised
UpdateVM can make a routine dom0 update install development builds from `yum.qubes-os.org/devel/`.

## Why it happens

`qubes-release-4.3-6` ships five key files in `/etc/pki/rpm-gpg/`. Its own scriptlet imports three
(`RPM-GPG-KEY-fedora-41-primary`, `RPM-GPG-KEY-qubes-4.3-primary`, `RPM-GPG-KEY-qubes-4.3-unstable`),
which are exactly the keys named by the sections of `/etc/yum.repos.d/*.repo`.

The installer imports all of them. `qubes-anaconda` (`e2a5faf`, version 41.35-3) installs
`50-qubes.ks` into `/usr/share/anaconda/post-scripts/`:

```
%post

rpm --import /etc/pki/rpm-gpg/*

%end
```

The devel key file was added to `qubes-release` in July 2026 (`eb9fde6`, "Add devel release key",
for qubes-issues#10973, weekly devel ISO builds). Since then the glob also imports it on stable installs.

`qubes-receive-updates` (qubes-core-dom0-linux 4.3.26, lines 105 and 112; the captured live log
labels them 104 and 110, which is off by a line or two) checks each received RPM
with `rpmcanon` and `rpmkeys -K` against the system keyring, and `dnf` checks `gpgcheck=1` against the
same keyring. Neither looks at which repository a key belongs to. The package list on the UpdateVM side
is not trusted by design, so the keyring is the only thing that decides what dom0 installs.

`qvm-template` does not use the system keyring (it imports only the repository's key into a temporary
one, `qvm_template.py` lines 713-718 and 799-812), so dom0 does not need the Community Templates key
in its keyring.

## Who is affected

- Attacker: a compromised UpdateVM (`sys-firewall` by default, or `sys-net` / `sys-whonix`).
- Configuration: default. Systems installed from an ISO whose `qubes-release` ships the devel key file.
  Checked on a bare-metal R4.3.2 host installed on 10 Dec 2026. Systems upgraded in place from R4.2
  were not checked; `qubes-dist-upgrade` imports keys by name, so they probably lack the two keys.
- Effect: during a normal `qubes-dom0-update` (terminal, Qubes Update GUI or Salt), dom0 installs
  packages from the `devel` repository, which no repository file in dom0 mentions and the user never
  enabled. The devel repository holds automatic builds of the development branch for `fc41`, the same
  dist tag as R4.3 dom0, with higher versions (for example `qubes-core-dom0-4.4.1-1.93`,
  `xen-hypervisor-4.22.0-1.18`, `qubes-release-4.4-0.1.9` on 12 Dec 2026).

What was not shown: the attacker cannot sign anything, so this is not arbitrary code execution in dom0.
It can only choose among existing devel builds. Only one small package was installed in the test; a
full devel upgrade of dom0 (dependency resolution, Xen 4.22) was not run. Nothing signed with the
Community Templates key other than templates is known, so for that key this is only extra trust.

## Proof

| Step | Where | Result |
|---|---|---|
| Keyring and installer script | bare-metal Qubes OS 4.3.2 dom0 (read-only) | five keys; the two extra ones imported at 10:06:20 during installation; `50-qubes.ks` has the glob |
| The two acceptance commands of `qubes-receive-updates` on a devel build | same dom0 (read-only, nothing installed) | `rpmcanon` exit 0, `rpmkeys`: `digests signatures OK` |
| Whole path: `qubes-receive-updates` then `createrepo_c` then `dnf upgrade` | Fedora 41 container with the shipped dom0 packages | devel build installed |
| Control: keyring with the three intended keys | same container | rejected: `No key available!` |

Evidence tier: live read-only checks on real hardware plus a container run of the real shipped
binaries. In the container `qubesadmin` and the qrexec transport are stubs. No update was run through
a real UpdateVM on a Qubes host.

From the live dom0 (`poc/live-check.log`):

```
1cbe626c  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Devel Host Packages Signing Key public key
b8d0b898  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Community Templates Signing Key public key
...
rpmcanon exit: 0
/root/e2e/expu1/out.rpm: digests signatures OK
rpmkeys exit: 0
```

From the container (`poc/e5-devel-key.log`):

```
=================== CONTROL: only keys that a dom0 repo section names ===================
  [qubes.ReceiveUpdates] ... Error canonicalizing file: No key available!
  qubes.ReceiveUpdates exit: 1
  installed after:  qubes-rpm-oxide-0.2.9-1.fc41.x86_64   signed by: 1c3d9b627f3fada4

=================== AS INSTALLED (R4.3.2): after 'rpm --import /etc/pki/rpm-gpg/*' ===================
  qubes.ReceiveUpdates exit: 0
  accepted into dom0 repo: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  [dnf upgrade] Complete!
  installed after:  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64   signed by: c7abbe591cbe626c
```

Run it again: `podman run --rm --tmpfs /var/tmp:size=320m,mode=1777 --tmpfs /var/lib/qubes:size=320m
-v $PWD:/work:Z expu1-fc41 bash /work/e5-devel-key.sh` (image built by `poc/mkimg.sh`).

## Am I affected, and workaround

```
rpm -qa gpg-pubkey --qf '%{VERSION}  %{SUMMARY}\n'
```

If `1cbe626c` or `b8d0b898` is listed, they can be removed in dom0:

```
sudo rpm -e gpg-pubkey-1cbe626c-6942a63f gpg-pubkey-b8d0b898-663c8aa7
```

The control run above shows that dom0 then rejects the devel build. The removal itself was not run on
a live Qubes system, and `qvm-template` with community templates was not re-tested after it (by code
reading it uses its own keyring).

## Fix

`patch/` has two proposed changes. Neither was built or tested; they need an installer run.

1. `qubes-anaconda`: import the keys by name instead of by glob.
2. `qubes-release` (release4.3): remove the two keys on existing installs, next to the old keys that
   the scriptlet already removes.

## Duplicate check

- qubes-issues#8632 ("R4.2-rc1 dom0 trusts too many keys for RPM package signing", P: major, closed
  2023) is the same class of problem for older keys. It was fixed by removing old keys in
  `qubes-release`; the installer glob stayed.
- The 12 Dec comment on qubes-issues#11391 lists the five keys and calls the result a design limit. It
  does not name the installer glob, the mismatch with `qubes-release`, or the devel repository.
- Tracker (`advisories/`, `proofs/`, `docs/`, `verification/`): no entry about the installer glob or
  the devel key.
