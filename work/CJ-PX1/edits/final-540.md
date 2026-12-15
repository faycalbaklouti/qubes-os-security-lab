`rpm2archive` writes a gzip-compressed tar unless it is given `-n`, and both template pipelines undo that right away with tar's `z` flag: `extract_rpm()` (`qubesadmin/tools/qvm_template.py:844-852`) and `import_root_img()` (`qubesadmin/tools/qvm_template_postprocess.py:103-112`). Both stream the whole payload (5.9 GB for the current debian-13-xfce template), so every `qvm-template install`, `reinstall`, `upgrade` and `downgrade` compresses it twice only to decompress it again.

This passes `-n` to both `rpm2archive` calls and drops `z` from both tar calls. tar reads the same members with the same filters, and the package verification before extraction is not touched. `-n` exists since rpm 4.17, so the spec now requires that.

Evidence:
- Unit tests: `test_003_import_root_img_tar_uncompressed` (new) runs the real `rpm2archive` and tar pipeline on a test RPM and checks that the stream is a plain tar; it fails on main (gzip magic) and passes here. `test_010`/`test_011` only get the new command lines. CI test job and pylint: no new failures.
- `rpm2archive -n` gives the same tar listing on every distro this package is built for (Fedora 41, 43, 44, 45, Debian 12, 13, forky, Ubuntu 24.04, Arch).
- Measured on a shared x86 server (not in a qube), Fedora 41's rpm 4.20.1 and tar 1.35, the debian-13-xfce template RPM, 4 repeats of 5 interleaved runs. The image was hashed, not written to a pool. Extracted files and root.img are byte-identical.

| CPU time of rpm2archive and tar (range of the repeats' medians) | main | this change |
|---|---|---|
| `extract_rpm()` | 136-154 s | 8.9-9.9 s |
| `import_root_img()` | 170-182 s | 38.5-45.3 s |

These timings were taken on 9-10 Dec on an AWS server whose KSM setting (kernel page merging, which can change timings) was not recorded; a re-run on a bare-metal Qubes OS host with KSM off is in progress.

Tested on Qubes OS 4.3.2 in a nested test system (Xen 4.19.6 under KVM, python3-qubesadmin 4.3.36, rpm 4.20.1, tar 1.35). This commit's two tool changes ran from a copy of the installed `qubesadmin` (via `PYTHONPATH`); they were not built as an RPM or run on bare metal, and the spec change was not part of this run. `qvm-template install --skip-start` of debian-13-minimal (4.3.0-202607181310) ran `rpm2archive -` twice with the stock tools and `rpm2archive -n -` twice with this change, and the new template's root volume had the same sha256 both times (`3bd59fca...`). After the patched install, the template started and answered `qvm-run` only after its `qrexec` feature was set by hand, because `--skip-start` had left it unset. That start was not tried with the stock tools. Commands and raw logs: https://github.com/faycalbaklouti/qubes-os-performance-review/blob/6b3d17ada400f3082ff1086589324228000488b3/impl/maintenance/evidence/live-lab-qvm-template/README.md

4.3 is affected; the commit cherry-picks cleanly onto release4.3, where the touched tests pass.

No open PR gets a new conflict (`git merge-tree`), but draft #409 copies `extract_rpm()` into `qubesadmin/templates.py`; whichever lands second needs the same change there; I can update it once one lands.

<details><summary>Install with the stock 4.3.36 tools (rpm2archive calls logged by a PATH shim)</summary>

```text
== W1-stock start 2026-12-09T14:15:03Z as user
RPM=/var/tmp/qvmt-dl/qubes-template-debian-13-minimal-0:4.3.0-202607181310.rpm
Installing template 'perf2b2-ac-d13min'...
perf2b2-ac-d13min: Importing data
real	1m44.848s
user	1m22.349s
sys	1m35.406s
install exit 0
== calls.log: 2 lines
rpm2archive -
rpm2archive -
== root volume
pool=vm-pool vid=qubes_dom0/vm-perf2b2-ac-d13min-root size=21474836480
== digest start 2026-12-09T14:16:49Z
3bd59fca54f29a282340e5e8e24642291f14822aada2c8ac500c29f17a03c4b4  -
```

Command: `time env PATH=/tmp/qvmt-shim:$PATH qvm-template install --name perf2b2-ac-d13min --skip-start "$RPM"`, then `sudo head -c 21474836480 /dev/$V | sha256sum` on the root volume. The shim appends its arguments to `calls.log` and runs `/usr/bin/rpm2archive`. The `time` lines come from a busy nested lab and are not a speed claim.

</details>

<details><summary>Install with this change, then start the template</summary>

```text
== W2-patched start 2026-12-09T14:25:39Z as user
RPM=/var/tmp/qvmt-dl/qubes-template-debian-13-minimal-0:4.3.0-202607181310.rpm
Installing template 'perf2b2-ac-d13min'...
perf2b2-ac-d13min: Importing data
real	1m21.085s
user	0m36.184s
sys	1m34.464s
install exit 0
== calls.log: 2 lines
rpm2archive -n -
rpm2archive -n -
== root volume
pool=vm-pool vid=qubes_dom0/vm-perf2b2-ac-d13min-root size=21474836480
== digest start 2026-12-09T14:27:00Z
3bd59fca54f29a282340e5e8e24642291f14822aada2c8ac500c29f17a03c4b4  -
== start and print the Debian version
2026-12-09 14:27:22.850 qrexec-client[159650]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.perf2b2-ac-d13min: No such file or directory
start+run rc=125
[...]
== qvm-features perf2b2-ac-d13min qrexec 1
features rc=0
== request's start+print line, same qube
13.6
start+run rc=0
shutdown rc=0
```

Same command with `PYTHONPATH=/tmp/qvmt-ab`, a copy of the installed `qubesadmin` with this commit's tool changes. The first start failed because the install used `--skip-start`, which leaves the `qrexec` feature unset; with the feature set, the template started and printed its Debian version. That start step was not repeated with the stock tools.

</details>

Written with AI assistance.
