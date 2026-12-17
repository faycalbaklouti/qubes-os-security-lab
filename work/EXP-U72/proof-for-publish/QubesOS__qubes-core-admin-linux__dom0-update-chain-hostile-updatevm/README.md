# dom0 updates from a hostile UpdateVM: logs, scripts and fuzzing results

A compromised UpdateVM could not make dom0 install anything that the package signatures don't allow. In a private
Qubes OS 4.3.2 lab, a stand-in UpdateVM served chosen packages, file names and bytes to dom0's shipped update code,
and dom0 either ignored them or refused the whole transfer. A coverage-guided fuzzing campaign on `rpmcanon`, the
first check dom0 runs on every file it receives, found no crash and no package that `rpmcanon` accepts and rpm then
rejects. The [audit note](../../docs/audits/exp-u72-2026-12-17.md) sums this up. This folder holds the evidence.

In every case the attacker controls the UpdateVM (by default `sys-firewall`) or a mirror that answers it. They can
choose the set of signed packages, the file names and the bytes, but hold no signing key.

## Setup

The lab ran Qubes OS 4.3.2, installed from the signed ISO and updated from `current` and `security-testing` by the
first test (R1). It ran as a QEMU/KVM virtual machine with KSM off on the host, and no timing or memory claim rests
on it. The dom0 boot ID was `a4039fcc-f4f9-4459-8c6c-6d4b3a4d4fb0`.

| Package | Version in dom0 |
|---|---|
| qubes-core-dom0-linux | 4.3.26 |
| qubes-core-admin-client | 4.3.36 |
| qubes-rpm-oxide (`rpmcanon`) | 0.2.9 |
| rpm | 4.20.1-1.fc41 |
| dnf5 | <public-ip>-1.fc41 |
| xen-hypervisor | 4.19.6-9 installed, 4.19.5 running |

None of these tests depends on the running Xen version.

The stand-in UpdateVM was an AppVM based on `fedora-44-xfce`, set as the global UpdateVM for the test. Afterwards
`sys-firewall` was set back and the stand-in removed. Its `fake-download.sh` and `fake-repo-query` are bind-mounted
over the scripts that download dom0 updates and answer template queries. So it answers dom0's normal requests with
chosen files. `sender.py` sends the crafted qfile transfers that `scripts/standin/specs/` describes. Everything on the
dom0 side was the shipped code.

The test packages are real signed packages from the Fedora 41 and Qubes R4.3 repositories, two copies of one of them
with a single changed byte, and a delta RPM. `fuzz/harness/prep-serve.sh` made them, and `logs/standin.log` shows
their checksums as the stand-in received them.

## Results

Each case starts with a `=== <case>` line in its log.

| Case | What the UpdateVM did | What dom0 did | Log |
|---|---|---|---|
| R1 | the real `sys-firewall`, `qubes-dom0-update -y --enablerepo=qubes-dom0-security-testing` | updated qubes-core-dom0-linux from the ISO's 4.3.23 to 4.3.26, exit 0 | `real.log` |
| R2 | the real `sys-firewall`, `qvm-template install debian-13-minimal` | installed build 202607181310; the template boots | `real.log` |
| H0 | dom0 asks for `gpgverify`; the stand-in serves the Fedora-signed package | took it into its repository; dnf5 stops on a dependency the stand-in didn't serve, nothing installed | `hostile.log` |
| H0a | dom0 asks for `fedora-obsolete-packages`; the stand-in serves the signed package | took it into its repository; `Nothing to do.` | `retry.log` |
| H0b | dom0 reinstalls qubes-core-dom0-linux; the stand-in serves the signed 4.3.26 build | reinstalled it, exit 0, so what the stand-in serves does reach dnf5 | `rerun.log` |
| H1 | a routine update; the stand-in serves only older Qubes-signed builds (4.3.22, 4.3.23) | checked them and installed nothing; 4.3.26 stays | `hostile.log` |
| H1b | dom0 asks for qubes-core-dom0-linux; still only the older builds | `already installed`, `Nothing to do.` | `hostile.log` |
| H2 | a routine update with Fedora-signed `fedora-obsolete-packages` added | took it into its repository and installed nothing | `hostile.log` |
| H3 | a changed payload byte, a changed header byte, a package signed by an unknown key | refused each transfer: `Package is corrupt`, `Signature forged!`, `No key available!` | `hostile.log` |
| H4 | a real delta RPM named `.rpm` | refused the transfer: `header not signed` | `hostile.log` |
| n01 | a file named `../escape.rpm` | the unpacker stops with status 84 (EILSEQ) | `hostile.log` |
| n02 | `sub/inner.rpm` | status 2 (ENOENT) | `hostile.log` |
| n03-n05 | a directory, a symlink to `/etc/shadow` and a FIFO, each named `*.rpm` | status 22 (EINVAL) | `hostile.log` |
| n06, n07 | `repomd.xml`, `-rf.rpm` | unpacked, then refused by name: `sent unexpected file` | `hostile.log` |
| n08, n09 | an escape byte, an invalid UTF-8 byte in the name | status 84 (EILSEQ) | `hostile.log` |
| n10 | a 300-character name | status 36 (ENAMETOOLONG) | `hostile.log` |
| n11 | the same name twice | status 17 (EEXIST) | `hostile.log` |
| n12 | 4,097 files | status 122 (EDQUOT) at the 4,097th | `hostile.log` |
| n13 | an empty transfer | exit 0, nothing to install | `hostile.log` |
| n14 | one file and no end-of-transfer marker | status 121 (EREMOTEIO) | `rerun.log` |
| n15 | a valid Fedora-signed package next to `extra.txt` | refused the whole set by name, the valid package included | `rerun.log` |
| T1 | dom0 asks for debian-12-minimal; the stand-in sends the signed debian-13-minimal package | `Downloaded package does not match expected template name`, no qube created | `template.log` |
| T2 | `qvm-template upgrade`; the stand-in claims build 209912310000 and sends the older signed 202510232142 | `of higher version already installed, skipping`; build 202607181310 stays | `rerun.log` |
| T3 | a template search answer with a path in the name | `qubes.TemplateSearch failed: unexpected data format` | `template.log` |
| T4 | a local template package, installed with `--nogpgcheck`, whose `template.conf` asks for privileged settings | applied only `gui`, `qrexec`, the `net.fake-*` features and the menu lists | `template.log` |

In T4 the package also asked for PV mode, a kernel by name, no Linux stub domain and autostart. It asked to act as a
net qube, for a net qube and a disposable template of its choice, a 5-second qrexec timeout and a service feature.
dom0 ignored all of them. The template kept PVH mode, the default kernel, no net qube, no disposable template and the default qrexec
timeout of 600 seconds.

The list of installed packages was the same at the start and at the end of the hostile phase. Its hash is
`09c2a159859a9460` at lines 48 and 434 of the hostile log. No case left an update directory behind, and no file of
n01 or n02 appeared outside the temporary directory. The hostile, rerun and retry phases each ended with `rpm -V`
clean for qubes-core-dom0-linux and qubes-rpm-oxide.

3 of the 28 transfers through the stand-in failed on a qrexec data-vchan timeout in this nested setup: the first runs
of n14, n15 and H0a. H0a's qrexec log also shows `gnttab: error: mmap failed: Invalid argument`. dom0 failed closed
each time: the unpacker died with SIGPIPE and nothing was received. The `rerun` and `retry` phases ran these cases
again until they reached the check they test.

## Repository metadata

No live run can show that no trusted signer ships a dangerous package, so the repository metadata answered that. A
script compares every `Obsoletes:` entry with the 1,367 packages installed in a stock R4.3.2 dom0, using the same
range comparison as rpm. The entries come from the Fedora 41 release, its updates, its testing updates and the whole
archive of older update builds, 83,230 builds in all. They also come from the four Qubes R4.3 host repositories,
testing and unstable included, and from the two template repositories.

| Check | Result | File |
|---|---|---|
| A signed package obsoletes an installed one | 0 matches | `report.json` |
| Positive control: a synthetic installed `apostrophe-1:2.6.3-1` | 5 matches, one for each build of `fedora-obsolete-packages` that carries `apostrophe < 1:2.6.3-17` in `fedora`, `updates`, `updates-testing` and `updates-archive`; a synthetic `R-rgdal-0:1.6.7-3` is correctly not matched | `report-control.json` |
| A Fedora build outranks a Qubes-signed installed package of the same name | 0 | `report.json` |
| A Qubes build outranks a Fedora-signed installed package of the same name | 0 (only `libwnck3` has a namesake, and it doesn't outrank) | `reverse-report.json` |

## rpmcanon fuzzing

Three coverage-guided fuzz targets ran against the rpmcanon code for about 24 core-hours, 5.79 billion executions
in all. There was no crash, timeout or out-of-memory case. All 907 distinct packages that rpmcanon accepted passed
the full rpm signature check after the rewrite and carried the header that rpmcanon had verified. Their main header
and payload were byte-identical to those of the real signed package they came from. The shipped binary gave the same
verdict and the same bytes as the campaign build on all 1,486 inputs tried. Where rpmcanon and rpm disagreed, in the
corpora and on 20,000 random mutations, rpmcanon was always the stricter one. The design, the controls and all
numbers are in [fuzz/README.md](fuzz/README.md).

## Re-running

Use a throwaway Qubes OS 4.3.2 system, because the test changes the global UpdateVM.

The test files come from the fuzzing container that `fuzz/harness/setup.sh` builds. In it, `prep-serve.sh` makes
them and `tplconf/build.sh` adds the T4 package. The H0b control also needs the signed qubes-core-dom0-linux 4.3.26
package in a `pos2/` directory: `prep-serve.sh` downloads it for the delta RPM. Serve that directory over HTTP on
port 18472, where the stand-in can reach it. The lab used QEMU's user network, so the dom0 script fetches from
`10.0.2.2`. Then copy the dom0 script and the stand-in directory from `scripts/` to `/root/exp-u72/` in dom0, and run
every phase as root:

```
cd /root/exp-u72
for phase in env real standin hostile template rerun retry restore; do bash e2e-u72.sh "$phase"; done
```

Each phase writes its own log. The rerun phase holds the H0a and H0b controls and the final form of n14, n15 and T2.
The retry phase runs H0a again, and the restore phase sets `sys-firewall` back as the UpdateVM and removes the
stand-in.

The metadata checks run in one Fedora 41 container, started from this folder. They took less than a minute when
they were run again from these files on 17 December and gave the same results:

```
podman run --rm --network=host -v "$PWD/metadata:/w/obs" -v "$PWD/fuzz/harness:/h" \
    registry.fedoraproject.org/fedora:41 bash -c 'bash /w/obs/dump.sh && bash /w/obs/control.sh &&
    bash /h/tplq.sh > /dev/null && bash /w/obs/tplobs.sh && python3 /w/obs/reverse.py'
```

To check another dom0, replace `metadata/stock-dom0-rpmqa.txt` with the output of this command in that dom0:

```
rpm -qa --qf '%{name}|%{epochnum}|%{version}|%{release}|%{arch}|%{vendor}|%{rsaheader:pgpsig}\n'
```

## Files

| Path | What it holds |
|---|---|
| `logs/real.log` | the normal dom0 update and template install through the real UpdateVM |
| `logs/standin.log` | creating the stand-in and fetching its test files, with checksums |
| `logs/hostile.log` | the dom0 update cases served by the stand-in |
| `logs/template.log` | the template cases |
| `logs/rerun.log`, `logs/retry.log` | the controls and the cases run again after a connection failure |
| `scripts/e2e-u72.sh` | the dom0 script that ran every case, one phase at a time |
| `scripts/standin/` | the stand-in's replacement scripts, its qfile sender and one spec per crafted transfer |
| `metadata/` | the `Obsoletes:` and same-name checks: scripts, reports and the stock dom0 package list |
| `fuzz/README.md` | the fuzz targets, the oracle, the controls, the campaign results and the differential checks |
| `fuzz/harness/` | the fuzz targets, the oracle and the scripts that built and ran the campaign and made the test files |
| `fuzz/*.txt`, `fuzz/*.json`, `fuzz/*.log` | the campaign statistics, the oracle and differential reports, and the logs that made the test files |

## Models

No other model answered any turn of this work. A re-check by a model of another family follows separately.

<details><summary>Model for each step</summary>

| Step | Model |
|---|---|
| Source review, metadata checks, fuzz harness and campaign, lab and live cases | Claude Opus 5.5 |
| This README and the audit note | Claude Opus 5.5 |

</details>

Written with AI assistance: Claude Opus 5.5 ran the lab tests, the metadata checks and the fuzzing and wrote this page, and nothing was checked by hand.
