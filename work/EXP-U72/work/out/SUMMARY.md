# EXP-U72: dom0 update chain leftovers (UpdateVM side, hostile UpdateVM end to end, rpmcanon fuzzing, templates, delta RPMs, Obsoletes)

No security finding. A compromised UpdateVM that chooses which signed packages and which bytes reach dom0 could not
get dom0 to install anything beyond what the signatures allow, in any of the paths this lane covered. Nothing was
queued, posted or mailed.

## Live run (private nested Qubes OS 4.3.2 lab on aws)

Lab: QEMU/KVM on aws (host boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM off at L0), dom0 boot_id
`a4039fcc-f4f9-4459-8c6c-6d4b3a4d4fb0`, installed from the signed R4.3.2 ISO and updated from `current` and
`security-testing` during R1 (qubes-core-dom0-linux 4.3.26, qubes-core-admin-client 4.3.36, qubes-rpm-oxide
0.2.9, rpm 4.20.1, dnf5 <public-ip>, xen-hypervisor 4.19.6-9 installed; running Xen 4.19.5, which these tests don't
depend on). The stand-in UpdateVM was an AppVM `standin-updatevm` (fedora-44-xfce) set as the global UpdateVM, with
`qubes-download-dom0-updates.sh` and `qvm-template-repo-query` bind-mounted by `live/standin/fake-download.sh` and
`fake-repo-query`; crafted transfers came from `live/standin/sender.py`. Everything on the dom0 side was the shipped
code. Logs: `live/*.log`.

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

Lab notes: transfers sometimes failed in this nested lab with `gnttab: error: mmap failed: Invalid argument` and a
qrexec data-vchan timeout (n14, n15 and H0a on their first runs, 3 of 28 `qubes.ReceiveUpdates` transfers); dom0 failed closed every time, and the
affected cases were run again until they reached the check they test (`rerun.log`, `retry.log`). H0a's package,
`fedora-obsolete-packages`, provides `libsolv-self-destruct-pkg()`, so dnf5 never keeps it installed; H0b is the
control that dom0 installs what the stand-in serves.

FUZZ_RESULTS

## What was covered and how

| Brief item | Result | Evidence tier |
|---|---|---|
| 1. UpdateVM side (`qubes-download-dom0-updates*.sh`, `qubes.TemplateSearch`, `qubes.TemplateDownload`, `qvm-template-repo-query`) | Nothing there is in the path of a dom0 check; what crosses to dom0 is a qfile transfer, exit codes and filtered text, and for templates the search lines and the download stream | source (`main` and `release4.3`) |
| 2a. `Obsoletes:` in signed packages | 0 packages in Fedora 41 (`fedora`, `updates`, `updates-testing`, the full `updates-archive`) or the Qubes R4.3 host and template repositories obsolete anything installed in a stock R4.3.2 dom0; positive control found | repository metadata, rpm's own range comparison |
| 2b. Same-name packages from the other key, both directions | 0 Fedora builds outrank a Qubes-signed package; 0 Qubes builds outrank a Fedora-signed one | repository metadata |
| 2c. Signed but older packages | not installed by `dnf upgrade` or `dnf install` | live (H1) |
| 2d. Delta RPMs | dom0 never applies one (4 independent reasons); a real delta RPM is rejected by `rpmcanon` (`header not signed`) | source, harness, live (H4) |
| 2e. `qvm-template-postprocess` and `template.conf` | a template package can set only its own TemplateVM's allow-listed features, `virt_mode` (`pvh`/`hvm`) and an empty kernel; nothing for other qubes or global settings | source, live (T4) |
| 3. `rpmcanon` coverage-guided differential campaign | see the fuzzing table | harness |
| 4. End to end through a real UpdateVM path | must-keep-working runs and hostile cases in a private nested lab | live |

Details with file and line references: `covered-clean.md`. Fuzz design and controls: `fuzz-design.md`. How to re-run
everything: `RERUN.md`. Lab bring-up and harness notes: `NOTES.md`.

## Already reported, not repeated

- dom0 trusts every key in its RPM database (on 4.3.26 the devel and community-templates keys from fresh installs):
  EXP-U1-01, QubesOS/qubes-qubes-release#38 (open) and QubesOS/qubes-core-admin-linux#254 (merged on `main` only; R4.3
  still ships 4.3.26).
- The UpdateVM chooses the template repository name and with it the key: H08-01, tracker advisory 25.
- Symlinks inside template packages: EXP-U1b-01, QubesOS/qubes-core-admin-client#546 (open).
- Template download overrun: EXP-U1b-03 (tracker record only).
- Parallel and unsolicited `qubes.ReceiveUpdates` calls on 4.3.26: EXP-U1-02 and #254.

## Model record (from this lane's transcript)

| Step | Model |
|---|---|
| Source review (UpdateVM side, dom0 side, `qvm-template`, `template.conf`, rpm-oxide) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Obsoletes, same-name and reverse metadata checks, with their controls | Claude Opus 5.5 |
| Fuzz harness, oracle, campaign and triage | Claude Opus 5.5 |
| Lab bring-up, stand-in UpdateVM, live cases | Claude Opus 5.5 |
| SUMMARY, covered-clean, notes, tracker note | Claude Opus 5.5 |

MODEL_COUNT No fix code was written (no finding). The verifier lane EXP-U72-ver (Gemini 4 Neon per the brief) is
from another model family and did none of this work.
