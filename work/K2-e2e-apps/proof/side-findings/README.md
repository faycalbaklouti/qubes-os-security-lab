# Side findings from lane K2 (not part of the three kits; not judged, not sent)

## 1. split-ssh: `.ssh-add-option` is ignored when the agent service starts (Fedora, SELinux enforcing)

`selinux-ssh-add-option.log`, live on bare-metal Qubes OS 4.3.2, throwaway qube on a `fedora-44-xfce` clone, `qubes-split-ssh` built from main b7082e9, `selinux-policy-targeted-44.13-1.fc44`, `getenforce` = Enforcing.

`split-ssh-agent@<agent>.service` runs `/usr/lib/split-ssh/start-agent` as `init_t`. Reading `~/.ssh/identities.d/<agent>/<key>.ssh-add-option` (`ssh_home_t`) is denied (`AVC avc: denied { read } ... comm="start-agent" name="id_dest.ssh-add-option" ... permissive=0`), and the key is then loaded without its options. With the option `-c` (confirm every use) the agent signed through its socket with no confirmation; after `split-ssh reload work` run by the user, the same key correctly asked for confirmation (and failed without a display). The same was seen for `-h target`: the key was usable for another host until reloaded by the user (`../split-ssh-agent-filter/logs/earlier-runs/ssh-main-v1.log`, T5).

Who is affected: users of the new split-ssh package on Fedora templates who rely on `.ssh-add-option` for `-c`, `-h` or `-t`, and who let the service load the keys at start. A client then gets silent use of a key the user meant to be confirm-only or host-restricted. Needs its own judge pass (threat-model placement, Debian behaviour, duplicate search) before anything is sent.

## 2. qvm-convert-pdf `--password` needs `qpdf` in the client, which the package doesn't require

`pdf-main-before-qpdf.log` (R8): with qubes-pdf-converter built from main 7ea66b6 in a `fedora-44-xfce` clone (no `qpdf` installed), `qvm-convert-pdf --password secret locked.pdf` prints `error: locked.pdf: [Errno 2] No such file or directory: 'qpdf'` and `0/1` after the disposable has done the work. `Job._reencrypt()` runs `qpdf`, but `rpm_spec/qpdf-converter.spec.in` has no `Requires`/`Recommends` for it. Not checked: whether 2.2.x with this feature has shipped to users yet, the Debian package, and existing issues.
