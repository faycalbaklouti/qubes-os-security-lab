# dom0 updates against a hostile UpdateVM: what was tested and held up (Qubes OS 4.3.2)

A compromised UpdateVM could not make dom0 install anything that the package signatures don't allow. It chose
which signed packages, file names and bytes reached dom0 in a private Qubes OS 4.3.2 lab, and dom0 either ignored
them or refused the whole transfer. No security issue was found, so nothing was sent upstream.

The attacker here controls the UpdateVM (by default `sys-firewall`), or a mirror that answers it. It can choose the
set of signed packages, send any file names and bytes over `qubes.ReceiveUpdates`, and answer template searches and
downloads. It holds no signing key.

## Results

The lab ran Qubes OS 4.3.2 updated from `current` and `security-testing` (qubes-core-dom0-linux 4.3.26,
qubes-core-admin-client 4.3.36, qubes-rpm-oxide 0.2.9). A stand-in qube replaced the UpdateVM's download scripts
and served chosen files. Everything on the dom0 side was the shipped code.

| What the UpdateVM sent | What dom0 did |
|---|---|
| The signed qubes-core-dom0-linux build that is installed, for a reinstall the user asked for (control) | reinstalled it |
| Older signed builds of an installed Qubes package, in a routine update and when the user asked for it | installed nothing: `already installed` |
| Fedora's signed `fedora-obsolete-packages` | accepted it into its own repository, did nothing with it |
| A package with a changed payload byte, one with a changed header byte, one signed by an unknown key, a delta RPM | refused the transfer: `Error canonicalizing` |
| Names with `../`, a slash, an escape byte, invalid UTF-8, 300 characters; a directory, a symlink, a FIFO; a duplicate name; 4,097 files; a transfer cut off before its end | refused the transfer in the unpacker |
| `repomd.xml`, `-rf.rpm`, or a valid package next to `extra.txt` | refused the whole set by name, the valid package included |
| A different signed template than the one requested | `Downloaded package does not match expected template name` |
| An older signed template, advertised as a newer one, during `qvm-template upgrade` | `of higher version already installed, skipping` |
| A template search answer with a path in the name | `unexpected data format` |

After the hostile runs, the list of installed packages was the same as before (a digest of `rpm -qa`), `rpm -V` was
clean, and no file had appeared outside the temporary directory.

FUZZ_PARAGRAPH

Repository metadata answered the questions no live run can settle. No signed package in any Fedora 41 repository,
the archive of older update builds included, or in the Qubes R4.3 host and template repositories obsoletes a
package installed in a stock 4.3.2 dom0. No package signed by one trusted key has a higher
version than an installed package of the same name signed by the other. With `obsoletes=1` and vendor changes
allowed, dom0's dnf would act on such a package in a routine update, so this holds only as long as no trusted signer
ships one.

dom0 never applies delta RPMs. dnf5 and libdnf5 don't link the delta library, `applydeltarpm` isn't installed,
dom0's repository has no delta metadata, and `rpmcanon` rejects a real delta RPM because its header isn't signed.

A template package can set only its own template's allow-listed features, its virtualization mode (PVH or HVM,
PV only with `--allow-pv`) and an empty kernel. Nothing in it reaches other qubes or global settings, and its RPM
scriptlets never run.

## Not covered

Builds that were signed but never reached a repository, packages a user installed beyond the stock set, the R4.4
progress-reporting update path on a live system, and real hardware. The lab is a nested QEMU/KVM system with KSM off
at L0. No timing or memory claim is made.

## Already known and not repeated here

dom0 accepts packages signed by any key in its RPM database, including keys that fresh installs import but no
enabled repository uses: QubesOS/qubes-qubes-release#38 and QubesOS/qubes-core-admin-linux#254. The UpdateVM
chooses the template repository name and with it the key: advisory 25. Symlinks inside template packages:
QubesOS/qubes-core-admin-client#546.

Written with AI assistance: Claude Opus 5.5 ran the lab tests and the fuzzing and wrote this note, and nothing was checked by hand.
