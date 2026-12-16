# Fresh R4.3 installs trust the devel and community-templates signing keys in dom0

A Qubes OS 4.3.2 dom0 installed from the ISO has five keys in its RPM database. Its repository files name only
three of them. The installer's `50-qubes.ks` runs `rpm --import /etc/pki/rpm-gpg/*`, and since `qubes-release`
started shipping `RPM-GPG-KEY-qubes-devel-primary` (for the weekly devel ISOs, qubes-issues#10973), that glob also
imports the "Qubes OS Devel Host Packages Signing Key" (`1cbe626c`) and the "Qubes OS Release 4.3 Community
Templates Signing Key" (`b8d0b898`). dom0 accepts any update package signed by a key in that database, so the
UpdateVM can hand dom0 a development build from `yum.qubes-os.org/devel/` during a normal update. This is the same
problem as qubes-issues#8632, which `qubes-release` fixed for the scriptlet but not for the installer.

The attacker is a compromised UpdateVM. It can't sign anything: it can only pick among builds that Qubes signed
with the devel key. No full devel upgrade of dom0 was run.

## What was run

| Step | Where | Result |
|---|---|---|
| Keys after a real ISO install | bare-metal Qubes OS 4.3.2 dom0, read-only | 5 keys; `b8d0b898`, `1cbe626c` (and `9baef944`) imported at 10:06:20, during the installer's `%post` scripts |
| Before: UpdateVM sends `qubes-rpm-oxide-0.2.9-1.1.fc41` from the devel repo | nested Qubes OS 4.3.2 lab, stock `qubes-release-4.3-6` | `qubes-dom0-update --downloadonly` exit 0, package accepted into dom0's update repo |
| After: patched `qubes-release-4.3-6.1` installed, its own `%posttrans` unit started | same dom0 | keys left: `e99d6ad1`, `7f3fada4`, `9baef944`; the same devel build is refused (`Error canonicalizing ...`), exit 1 |
| Regression: UpdateVM sends the normal R4.3 build `qubes-rpm-oxide-0.2.9-1.fc41` | same dom0, patched | exit 0, received |
| Opt-in: `qubes-repo-devel` installed (a dummy package with that name) | same dom0, patched | `1cbe626c` is kept |
| Patched `50-qubes.ks` `%post` body | Fedora 41 container with `qubes-release` installed (4.3 and main/devel) | 4.3: imports only `e99d6ad1`, `7f3fada4`, `9baef944`; devel: `e99d6ad1`, `1cbe626c`; exit 0 |

The UpdateVM part uses the real `sys-firewall` and the real `qubes.ReceiveUpdates` path. To play a compromised
UpdateVM, the test bind-mounts a two-line script over `qubes-download-dom0-updates.sh` in `sys-firewall` that sends
a chosen RPM (both RPMs downloaded from `yum.qubes-os.org` in that run). The lab dom0 was installed with a different
procedure, so before the run its key set had been brought to the fresh-install state with the same command the
installer runs (`rpm --import /etc/pki/rpm-gpg/*`); the bare-metal log shows that state comes from a real ISO install.

Environment: Qubes OS 4.3.2, `qubes-release-4.3-6`, `qubes-core-dom0-linux-4.3.26`, `rpm-4.20.1`, `dnf5-5.2.17`.
The live dom0 runs nested in KVM (KSM on at the host level; nothing here depends on timing or memory). The patched
RPM was built from `release4.3` plus `qubes-release.patch` in a Fedora 41 container (`build.log`; sha256 of
`qubes-release-4.3-6.1.fc41.noarch.rpm` is `617310ad...277751`, the same file installed in dom0).

Not tested: a full Anaconda ISO install with the patched `50-qubes.ks` (its `%post` body was run in a container
root with `qubes-release` installed), a devel ISO, and the real `qubes-repo-devel` package (a dummy with that name
was used, which is all the `rpm -q` check looks at).

The first attempt of this run could not start the transient `%posttrans` unit by hand (the helper stopped its timer
first, which unloads the unit); that attempt changed no keys, and `live-e2e-qubes-release.log` is the rerun.

## Files

- `live-e2e-qubes-release.log`: before, after, regression and opt-in run in the live dom0
- `baremetal-install-keys.log`: keyring and installer logs of a bare-metal R4.3.2 install
- `ks-test.log`: stock and patched `50-qubes.ks` bodies on 4.3 and devel `qubes-release`
- `build.log`: patched `qubes-release` builds for `release4.3` and `main`, with their `%posttrans` scripts
- `qubes-release.patch`, `qubes-anaconda-50-qubes-ks.patch`: the changes
- `e2e-release.sh`, `ks-test.sh`, `build.sh`: the scripts that produced the logs
- `earlier-run-live-e2e.log`: an earlier live run of a previous version of the patches (same before/after
  result; the current patches differ only in shell style, see the scripts above for what changed)

## Am I affected?

```
rpm -qa gpg-pubkey --qf '%{VERSION}  %{SUMMARY}\n'
```

If `1cbe626c` is listed and you did not install `qubes-repo-devel` on purpose, or `b8d0b898` is listed, you can
remove them in dom0 (`qvm-template` does not use dom0's RPM database for template keys):

```
sudo rpm -e gpg-pubkey-1cbe626c-6942a63f
sudo rpm -e gpg-pubkey-b8d0b898-663c8aa7
```

<!-- models: QubesOS/qubes-issues#11404 -->
## Models used for each step of QubesOS/qubes-issues#11404

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 |
| verification | Claude Opus 5.5, Gemini 4 Carbon |
| review | Claude Opus 5.5 |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits and reader test by GPT 6.3 Astra (council), restorations and answers to the cuts by Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-issues#11404 -->
