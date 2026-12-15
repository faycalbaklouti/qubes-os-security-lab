`rpm2archive` writes a gzip-compressed tar unless it is given `-n`, and both template pipelines undo that right away with tar's `z` flag: `extract_rpm()` (`qubesadmin/tools/qvm_template.py:844-852`) and `import_root_img()` (`qubesadmin/tools/qvm_template_postprocess.py:103-112`). Both stream the whole payload (5.9 GB for the current debian-13-xfce template), so every `qvm-template install`, `reinstall`, `upgrade` and `downgrade` compresses it twice only to decompress it again.

This passes `-n` to both `rpm2archive` calls and drops `z` from both tar calls. tar reads the same members with the same filters, and the package verification before extraction is not touched. `-n` exists since rpm 4.17, so the spec now requires that.

On a bare-metal Qubes OS 4.3.2 machine (Xeon E-2386G, Xen 4.19.6, rpm 4.20.1, tar 1.35, KSM off in dom0), with RPMs built from main `9bd168a0` and from this PR with the package's spec, `qvm-template install` of debian-13-xfce (4.3.0-202609140233):

| | main | this PR |
|---|---|---|
| install, wall time | 246.3 s | 112.7 s |
| CPU of all `rpm2archive` and `tar` processes | 322.0 s | 98.3 s |
| `rpm2archive` calls | `rpm2archive -` (x2) | `rpm2archive -n -` (x2) |
| template starts (qubes.PostInstall, then `qvm-run`) | yes, `debian 13.7` | yes, `debian 13.7` |
| root volume sha256, install with `--skip-start` | `eca46ee9...` | `eca46ee9...` |

The real `extract_rpm()` and `import_root_img()` from each RPM, run on the same template RPM in that dom0 with the image hashed instead of written to a pool, median (min-max) of 5 interleaved runs, CPU of `rpm2archive` and `tar`:

| pipeline | main | this PR | before, on a cloud server outside Qubes |
|---|---|---|---|
| `extract_rpm()` | 135.4 s (125.2-137.0) | 10.8 s (9.6-11.1) | 136-154 s -> 8.9-9.9 s |
| `import_root_img()` | 217.9 s (201.1-221.1) | 94.5 s (91.0-98.0) | 170-182 s -> 38.5-45.3 s |

The `extract_rpm()` numbers hold. For `import_root_img()` the saving is about the same in seconds (123 s here, about 135 s before), but the patched pipeline costs more in this dom0 than the 38.5-45.3 s measured outside Qubes: the inner `tar xSOf -` that unpacks root.img, which this PR does not change, takes about 75 s here, much of it system time. So in a Qubes dom0 the import step gets about 2.3 times cheaper, not 4 times. The cloud numbers came from a shared x86 server (Fedora 41 container, KSM state not recorded) and are replaced by the ones above. Extracted files and root.img were byte-identical in every run of both arms.

Other evidence:
- Unit tests: `test_003_import_root_img_tar_uncompressed` (new) runs the real `rpm2archive` and tar pipeline on a test RPM and checks that the stream is a plain tar; it fails on main (gzip magic) and passes here. `test_010`/`test_011` only get the new command lines. CI test job and pylint: no new failures.
- `rpm2archive -n` gives the same tar listing on every distro this package is built for (Fedora 41, 43, 44, 45, Debian 12, 13, forky, Ubuntu 24.04, Arch).

How the Qubes test ran: main's `python3-qubesadmin` 4.4.3 declares `Conflicts: qubes-core-dom0 < 4.4.1`, so both arms also had a `qubes-core-dom0` RPM of core-admin main `e27c86b6` installed, and `--nodeps` skipped only the `qubes-core-qrexec >= 4.4.2` requirement (the machine has 4.3.15). `qvm-template` ran as root with a PATH shim that logs each `rpm2archive` and `tar` call with its CPU time; one install per arm with the template start, one per arm with `--skip-start` for the root volume comparison (qubes.PostInstall writes to the root volume). The signed 4.3.53 / 4.3.36 packages were reinstalled afterwards (`rpm -V` clean). Commands, raw logs and the RPM build logs: https://github.com/faycalbaklouti/qubes-os-performance-review/blob/dce1c012e117024ea9bd25d86a6ec8f158536aeb/impl/maintenance/evidence/bare-metal-rpm-qvm-template/README.md

4.3 is affected; the commit cherry-picks cleanly onto release4.3, where the touched tests pass.

No open PR gets a new conflict (`git merge-tree`), but draft #409 copies `extract_rpm()` into `qubesadmin/templates.py`; whichever lands second needs the same change there; I can update it once one lands.

<details><summary>qvm-template install with main's RPMs (bare metal)</summary>

```text
[14:33:27] KSM in dom0: run=0 pages_shared=0 full_scans=0; Xen: 4.19.6; dom0 6.18.64-1.qubes.fc41.x86_64; Qubes release 4.3.2 (R4.3);  Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz
[14:33:33] template rpm: 1592163907 bytes, sha256 39da8f836e1ee0766c6ad45622abf0fdb5a1f5e1475f30ff89081d1fbcd8ac8d;  digests signatures OK
[14:33:38] [before] now: qubes-core-dom0-4.4.1-1.px2base1007.fc41.noarch python3-qubesadmin-4.4.3-1.px2base540.fc41.noarch qubes-core-admin-client-4.4.3-1.px2base540.fc41.noarch
      d0c265549cfdf4dff726918010ad31fe6ecc3ce4f58f3e57c22a9436986b69ee /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
      a5b94433749b05ed4b61b2766470377612c1c6eaba9193130209dda54287c580 /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template_postprocess.py
      Installing template 'e2e-px2-d13x'...
      e2e-px2-d13x: Importing data
[14:37:44] [before] qvm-template install exit=0; 246.30 s wall; qvm-template and children: 285.71 s user + 117.00 s sys
[14:37:44] [before] rpm2archive and tar calls (PATH shim, CPU per process):
      rpm2archive user=77.94 sys=0.80 wall=81.12 exit=0 | /usr/bin/rpm2archive -
      tar user=30.90 sys=12.08 wall=81.12 exit=0 | /usr/bin/tar xz -C /var/tmp/tmpwjwv9b8q ./var/lib/qubes/vm-templates/debian-13-xfce/ --exclude=root.img.part.?[!0] --exclude=root.img.part.[!0]0
      Command exited with non-zero status 2
      tar user=0.00 sys=0.00 wall=0.01 exit=2 | /usr/bin/tar tvf /var/tmp/tmpwjwv9b8q/var/lib/qubes/vm-templates/debian-13-xfce/root.img.part.00
      rpm2archive user=78.67 sys=0.86 wall=138.02 exit=0 | /usr/bin/rpm2archive -
      tar user=31.46 sys=13.15 wall=138.02 exit=0 | /usr/bin/tar xzSOf - --wildcards */root.img.part.*
      tar user=31.41 sys=44.74 wall=138.02 exit=0 | /usr/bin/tar xSOf -
[14:37:44] [before] CPU of rpm2archive + tar: 322.0 s (user 250.4 + sys 71.6)
[14:37:44] [before] template: e2e-px2-d13x|TemplateVM|Halted|-; features qrexec=1
[14:38:19] [before] start + qvm-run: rc=0 'e2e-px2-d13x debian 13.7' (13.8 s)
```

The `tar tvf` exit 2 is `get_root_img_size()` reading the first header of a split part; it happens on main too and this PR doesn't touch it.

</details>

<details><summary>qvm-template install with this PR's RPMs (bare metal)</summary>

```text
[14:38:29] [after] now: qubes-core-dom0-4.4.1-1.px2base1007.fc41.noarch python3-qubesadmin-4.4.3-1.px2pr540.fc41.noarch qubes-core-admin-client-4.4.3-1.px2pr540.fc41.noarch
      087d4a60930b1486aefc980552ed1f0a244d0a0abfaff04168251bdd1b0417af /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
      92d13490047947ec62f7ffe7441bad68ee7348553f402cede39a6a0670ea24b0 /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template_postprocess.py
      Installing template 'e2e-px2-d13x'...
      e2e-px2-d13x: Importing data
[14:40:21] [after] qvm-template install exit=0; 112.71 s wall; qvm-template and children: 80.14 s user + 100.10 s sys
[14:40:21] [after] rpm2archive and tar calls (PATH shim, CPU per process):
      tar user=0.55 sys=1.71 wall=7.08 exit=0 | /usr/bin/tar x -C /var/tmp/tmpr71mrpnu ./var/lib/qubes/vm-templates/debian-13-xfce/ --exclude=root.img.part.?[!0] --exclude=root.img.part.[!0]0
      rpm2archive user=5.24 sys=1.37 wall=7.09 exit=0 | /usr/bin/rpm2archive -n -
      Command exited with non-zero status 2
      tar user=0.00 sys=0.00 wall=0.00 exit=2 | /usr/bin/tar tvf /var/tmp/tmpr71mrpnu/var/lib/qubes/vm-templates/debian-13-xfce/root.img.part.00
      tar user=1.05 sys=4.39 wall=78.51 exit=0 | /usr/bin/tar xSOf - --wildcards */root.img.part.*
      tar user=31.30 sys=44.40 wall=78.51 exit=0 | /usr/bin/tar xSOf -
      rpm2archive user=5.79 sys=2.51 wall=78.51 exit=0 | /usr/bin/rpm2archive -n -
[14:40:21] [after] CPU of rpm2archive + tar: 98.3 s (user 43.9 + sys 54.4)
[14:40:21] [after] template: e2e-px2-d13x|TemplateVM|Halted|-; features qrexec=1
[14:40:56] [after] start + qvm-run: rc=0 'e2e-px2-d13x debian 13.7' (13.9 s)
[14:41:13] rpm -V qubes-core-dom0 python3-qubesadmin qubes-core-admin-client: clean (only the pre-existing /var/run/qubes mode note)
```

</details>

<details><summary>Same root volume with --skip-start, and the pipeline benchmark</summary>

```text
[15:00:49] [before] qvm-template install exit=0; 240.96 s wall; qvm-template and children: 289.45 s user + 120.42 s sys
[15:00:49] [before] CPU of rpm2archive + tar: 330.6 s (user 255.5 + sys 75.1)
[15:01:18] [before] root volume qubes_dom0/vm-e2e-px2-d13x-root: sha256 eca46ee91f4de340c29cbda12ff5be3f68f0824b2e6de757b5dc95260506da47
[15:03:16] [after] qvm-template install exit=0; 111.10 s wall; qvm-template and children: 81.33 s user + 106.18 s sys
[15:03:16] [after] CPU of rpm2archive + tar: 105.7 s (user 46.6 + sys 59.1)
[15:03:41] [after] root volume qubes_dom0/vm-e2e-px2-d13x-root: sha256 eca46ee91f4de340c29cbda12ff5be3f68f0824b2e6de757b5dc95260506da47

extract  stock    n=5 ok=True child_cpu   135.4 (125.2-137.0) child_user   119.2 (111.4-121.8) child_sys    14.9 (13.8-16.3) wall   103.0 (87.0-104.7) output ['78b28c10e4ee1db8']
extract  patched  n=5 ok=True child_cpu    10.8 (9.6-11.1) child_user     6.8 (6.1-7.0) child_sys     4.0 (3.5-4.3) wall    10.5 (7.9-11.5) output ['78b28c10e4ee1db8']
import   stock    n=5 ok=True child_cpu   217.9 (201.1-221.1) child_user   153.0 (142.3-155.5) child_sys    65.0 (58.8-65.5) wall   174.0 (143.6-178.0) output ['eca46ee91f4de340']
import   patched  n=5 ok=True child_cpu    94.5 (91.0-98.0) child_user    40.0 (38.9-41.5) child_sys    54.4 (52.1-56.4) wall    94.1 (87.1-106.7) output ['eca46ee91f4de340']
```

The `--skip-start` installs also printed `Failed to set default application list ... PermissionError` in both arms: run as root, `qvm-template` extracts to a temporary directory that `qvm-appmenus`, run as `user`, can't read. That comes from running it as root for the test.

</details>

Written with AI assistance.
