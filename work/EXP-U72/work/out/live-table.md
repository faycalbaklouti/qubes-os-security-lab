| Case | What the UpdateVM did | dom0 result |
|---|---|---|
| R1 | real sys-firewall, `qubes-dom0-update -y --enablerepo=qubes-dom0-security-testing` | exit 0; dom0 updated from the ISO's 4.3.23 to qubes-core-dom0-linux 4.3.26, admin-client 4.3.36, xen 4.19.6-9 |
| R2 | real sys-firewall, `qvm-template install debian-13-minimal` | exit 0; 4.3.0-202607181310 installed, boots (Debian 13.6) |
| H0b (control) | `qubes-dom0-update --action=reinstall qubes-core-dom0-linux`; the UpdateVM serves the signed 4.3.26 build | exit 0, reinstalled (install time from 1797478437 to 1797480182): the hostile delivery path works end to end |
| H1 | serves only older Qubes-signed builds (4.3.22, 4.3.23) of installed qubes-core-dom0-linux 4.3.26 | packages received and checked, nothing installed; 4.3.26 stays |
| H1b | same, while the user asks for `qubes-core-dom0-linux` | `already installed`, `Nothing to do` |
| H2 | adds Fedora-signed `fedora-obsolete-packages` to a routine update | not installed (it obsoletes nothing installed) |
| H3 | payload byte flipped, header byte flipped, package signed by an untrusted key | each: `Error canonicalizing ...`, exit 1, nothing installed |
| H4 | a real delta RPM named `.rpm` | `Error canonicalizing ...`, exit 1 |
| n01 | file `../escape.rpm` | unpacker status 84 (EILSEQ), no file outside the temp dir |
| n02 | file `sub/inner.rpm` | status 2 (ENOENT: no directory) |
| n03-n05 | directory, symlink to `/etc/shadow`, FIFO, each named `*.rpm` | status 22 (EINVAL) |
| n06, n07 | `repomd.xml`, `-rf.rpm` | unpacked, then `sent unexpected file` (name rule) |
| n08, n09 | escape byte, invalid UTF-8 byte in the name | status 84 (EILSEQ) |
| n10 | 300-character name | status 36 (ENAMETOOLONG) |
| n11 | the same name twice | status 17 (EEXIST) |
| n12 | 4,097 files | status 122 (EDQUOT) at the 4,097th |
| n13 | empty transfer | exit 0, nothing to install |
| n14 | one file and no end-of-transfer marker | status 121 (EREMOTEIO) |
| n15 | a valid Fedora-signed package plus `extra.txt` | both unpacked, then `sent unexpected file`; the whole set is dropped and the valid package is not installed either |
| T1 | dom0 asks for debian-12-minimal, the UpdateVM sends the signed debian-13-minimal package | `Downloaded package does not match expected template name`, no qube created |
| T2 | `qvm-template upgrade`: the UpdateVM claims build `209912310000` and sends the older signed `202510232142` | `Template 'debian-13-minimal' of higher version already installed, skipping...`; installed release stays `202607181310` |
| T3 | template search answered with a path-like name | `qubes.TemplateSearch failed: unexpected data format` |
| T4 | local unsigned template package (`--nogpgcheck`) whose `template.conf` asks for privileged settings | only `gui`, `qrexec`, `net.fake-*` and the menu lists applied; `virt-mode=pv`, the kernel name, `linux-stubdom=0`, `autostart`, `provides_network`, `netvm`, `default_dispvm`, `qrexec_timeout` and a `service.*` key ignored |

After all H cases: `rpm -qa` digest unchanged (`09c2a159859a9460` before and after), `rpm -V` clean for
qubes-core-dom0-linux and qubes-rpm-oxide, no `/var/tmp/qubes-updates-tmp*` left, no `escape.rpm` or `inner.rpm`
anywhere under `/var`, `/tmp`, `/root`.
