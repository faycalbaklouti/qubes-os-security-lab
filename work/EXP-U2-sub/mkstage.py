#!/usr/bin/env python3
"""Stage the three EXP-U2 proof folders for publish_and_push.py (copies only, never edits EXP-U2-ver)."""
import os
import shutil

SRC = "/tmp/opencode/EXP-U2-sub/src/proof"
OUT = "/tmp/opencode/EXP-U2-sub/stage"

ENV = """Environment of the end-to-end runs: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel
6.18.66-2.qubes.fc41, KSM off in dom0 (`/sys/kernel/mm/ksm/run` = 0, recorded in every log header),
one dom0 boot (`boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9`) for every run. Stock packages:
`qubes-core-dom0-4.3.53-1.fc41`, `qubes-usb-proxy-dom0-4.3.6-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`,
`qubes-core-admin-client-4.3.36-1.fc41` (signed by the Qubes release key `1c3d9b627f3fada4`, see
`bare-metal/swap-in.log`). Patched packages were built from the same release tags plus the patch in this
folder (release suffix `u2vusb`, `u2vcore`, `u2vcli`; build script and RPM checksums in `scripts/`). All
four patched packages were installed together in one swap (16:30:41 to 16:32:55 UTC) and the stock
packages were reinstalled afterwards (`bare-metal/swap-out.log`: `rpm -V` back to the pre-swap baseline,
qubesd active). Test qubes were throwaway `e2e-u2v-*` AppVMs (Fedora 44 template), removed afterwards.
The lab host name is replaced by "bare-metal host 2" in the logs.
"""


def fold(summary, path):
    body = open(path).read().rstrip("\n")
    return f"<details><summary>{summary}</summary>\n\n```text\n{body}\n```\n\n</details>\n"


def copy(rel, dest_rel=None):
    s = os.path.join(SRC, rel)
    return s, dest_rel or rel


def stage(name, files, readme, traces):
    d = os.path.join(OUT, name)
    if os.path.exists(d):
        shutil.rmtree(d)
    for s, rel in files:
        dp = os.path.join(d, rel)
        os.makedirs(os.path.dirname(dp), exist_ok=True)
        shutil.copy2(s, dp)
    open(os.path.join(d, "README.md"), "w").write(readme)
    out = []
    for summary, rel in traces:
        out.append(fold(summary, os.path.join(d, rel)))
    open(os.path.join(d, "traces.md"), "w").write("\n".join(out))


common_scripts = [copy("scripts/lib.sh", "scripts/lib.sh"), copy("scripts/phaseA.sh", "scripts/phaseA.sh"),
                  copy("scripts/phaseB.sh", "scripts/phaseB.sh"), copy("scripts/buildrpm.sh", "scripts/buildrpm.sh"),
                  copy("scripts/rpm-sha256.txt", "scripts/rpm-sha256.txt")]
swap = [copy("finding-01/bare-metal/swap-in.log", "bare-metal/swap-in.log"),
        copy("finding-01/bare-metal/swap-out.log", "bare-metal/swap-out.log")]

# ---------- 01
n1 = "QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339"
f1 = swap + common_scripts + [
    copy("finding-01/bare-metal/f01-before-stock.log", "bare-metal/f01-before-stock.log"),
    copy("finding-01/bare-metal/f01-after-patched.log", "bare-metal/f01-after-patched.log"),
    copy("finding-01/unit/f01-before-new-test-on-unpatched-main.log", "unit/f01-before-new-test-on-unpatched-main.log"),
    copy("finding-01/unit/f01-after-usb-proxy-main-patched.log", "unit/f01-after-usb-proxy-main-patched.log"),
    copy("finding-01/qubes-app-linux-usb-proxy-main.patch", "patch/qubes-app-linux-usb-proxy-main.patch"),
    copy("finding-01/qubes-app-linux-usb-proxy-v4.3.6.patch", "patch/qubes-app-linux-usb-proxy-v4.3.6.patch"),
    copy("scripts/mkpatch01.py", "scripts/mkpatch01.py"),
]
r1 = f"""# qubes-app-linux-usb-proxy: a malformed `interfaces` value from a USB qube (qubes-issues#11339)

A USB backend qube that writes a non-hex value to `/qubes-usb-devices/<port>/interfaces` in QubesDB makes
`qvm-usb list` fail in dom0, and a qube with a USB assignment from that backend fails to start. This is
QubesOS/qubes-issues#11339. The patch in `patch/` makes the loader turn any value that is not six lower-case
hex digits into the "unknown interface" entry (`?******`), so listing and starting keep working.

| | stock `qubes-usb-proxy-dom0-4.3.6-1` | patched |
|---|---|---|
| `qvm-usb list` with `:zz0101:` | `Error: Failed to list 'usb' devices ...` | `e2e-u2v-usb:1-1  ?******: Manuf Serial1` |
| `qvm-start` of the qube with the assignment | `Error: Got empty response from qubesd`, qube `Halted` | exit 0, qube `Running` |
| journal | `Start failed: Invalid characters in interface encoding` | nothing new |
| well-formed `:030101:` (regression) | `Keyboard: Manuf Serial1`, start works | same |

{ENV}
Files:

- `bare-metal/f01-before-stock.log`, `bare-metal/f01-after-patched.log`: the end-to-end runs. Section 1 of each
  is the normal-use regression check (well-formed value, assignment, start). The two `Traceback` lines in the
  journal extract of both runs come from the failed `qubes.USBAttach` of the fake device (there is no real USB
  device behind the QubesDB entry); they appear with and without the patch.
- `unit/`: the new test fails on unpatched upstream `main` `4591e95` with `ProtocolError`, and
  `TC_30_USBProxy_core3` passes 16/16 with the patch.
- `patch/`: the patch for `main` (with the test) and the variant applied to tag `v4.3.6` for the RPM build.
  The changed function is the same on `main`, `release4.3` and `v4.3.6`.
- `traces.md`: the same runs as collapsed blocks, as pasted in the PR.

No security impact is claimed: the backend qube decides which interfaces it reports, so this is a denial of
service by a broken or compromised USB qube against qubes that hold an assignment from it, cleared by
restarting the USB qube.
"""
t1 = [("Before: stock qubes-usb-proxy-dom0-4.3.6-1 (bare metal, KSM off)", "bare-metal/f01-before-stock.log"),
      ("After: patched qubes-usb-proxy-dom0-4.3.6-1.u2vusb (bare metal, KSM off)", "bare-metal/f01-after-patched.log"),
      ("Unit: new test on unpatched main (fails), then TC_30_USBProxy_core3 with the patch (16/16)",
       "unit/f01-after-usb-proxy-main-patched.log")]
stage(n1, f1, r1, t1)
# put both unit logs in one fold
d1 = os.path.join(OUT, n1)
tr = open(os.path.join(d1, "traces.md")).read()
before_unit = open(os.path.join(d1, "unit/f01-before-new-test-on-unpatched-main.log")).read().rstrip("\n")
after_unit = open(os.path.join(d1, "unit/f01-after-usb-proxy-main-patched.log")).read().rstrip("\n")
tr = tr.split("<details><summary>Unit:")[0] + (
    "<details><summary>Unit: new test on unpatched main (fails), TC_30_USBProxy_core3 with the patch (16/16)</summary>\n\n"
    f"```text\n--- new test on unpatched main 4591e95\n{before_unit}\n\n--- with the patch\n{after_unit}\n```\n\n</details>\n")
open(os.path.join(d1, "traces.md"), "w").write(tr)

# ---------- 03
n3 = "QubesOS__qubes-core-admin__required-block-ro-and-busy"
f3 = swap + common_scripts + [
    copy("finding-03/bare-metal/f03-before-stock.log", "bare-metal/f03-before-stock.log"),
    copy("finding-03/bare-metal/f03-after-patched.log", "bare-metal/f03-after-patched.log"),
    copy("finding-03/bare-metal/f03-regression-patched.log", "bare-metal/f03-regression-patched.log"),
    copy("finding-03/unit/f03-before-new-tests-on-unpatched-main.log", "unit/f03-before-new-tests-on-unpatched-main.log"),
    copy("finding-03/unit/f03-after-core-admin-main-patched.log", "unit/f03-after-core-admin-main-patched.log"),
    copy("finding-03/unit/f03-qubesvm-libvirt-xml-before-after.log", "unit/f03-qubesvm-libvirt-xml-before-after.log"),
    copy("finding-03/nested-lab/losetup-r-device.log", "nested-lab/losetup-r-device.log"),
    copy("finding-03/nested-lab/losetup-r-device.sh", "nested-lab/losetup-r-device.sh"),
    copy("finding-03/qubes-core-admin-main.patch", "patch/qubes-core-admin-main.patch"),
    copy("finding-03/qubes-core-admin-v4.3.53.patch", "patch/qubes-core-admin-v4.3.53.patch"),
    copy("scripts/mkpatch03.py", "scripts/mkpatch03.py"),
]
r3 = f"""# qubes-core-admin: `--required` block assignments skip the attach-time checks

A block device assigned with `qvm-block assign --required` is put straight into the qube's libvirt config at
start, so it never goes through the checks that `qvm-block attach` and auto-attach run. Two effects on stock
`qubes-core-dom0-4.3.53-1`:

- A device that its backend reports read-only (QubesDB `mode=r`) is attached writable. When the backend's
  read-only state is only the block-layer flag (`blockdev --setro`), the guest's write reaches the backing file.
  With `losetup -r` the loop driver itself refuses the write (`nested-lab/losetup-r-device.log`), so the effect
  depends on the backend device.
- Starting the qube takes the device away from another running qube that has it attached and mounted. The other
  qube gets I/O errors and loses the device; the two qubes never write to it at the same time.

The patch in `patch/` adds `<readonly />` when the device's mode is `r`, and refuses to start the qube with
`DeviceAlreadyAttached` (the exception the manual attach path raises) when a required device is attached
elsewhere.

| | stock | patched |
|---|---|---|
| read-only device, required: guest `xvdi` | `ro=0`, `12 bytes copied`, backing file `GUEST-WROTE` | `ro=1`, `Operation not permitted`, backing file `RW-ORIGINAL` |
| device in use by `e2e-u2v-b2`, start `e2e-u2v-fe` | starts; `e2e-u2v-b2`: `/mnt/t/more: Input/output error` | `Error: "'Device e2e-u2v-usb:loop1::1 already attached to e2e-u2v-b2'"`, `e2e-u2v-b2` keeps writing |
| normal use (regression) | | read-write and `--ro` attach, required free device (also after restart), required `--ro`, auto-attach: unchanged |

{ENV}
Files:

- `bare-metal/f03-before-stock.log`, `bare-metal/f03-after-patched.log`, `bare-metal/f03-regression-patched.log`.
  In the "after" run, the `dmesg` lines of `e2e-u2v-b2` at 33.9 s are left over from the stock run on the same
  qube; the patched run adds no I/O error.
- `unit/`: the two new tests fail on unpatched upstream `main` `d6f47cb4`; `qubes.tests.devices_block` passes
  58/58 with the patch. `qubes.tests.vm.qubesvm -k libvirt_xml`, run from a source tree inside a dom0, has the
  same 7 unrelated failures (kernel command line comparison) with and without the patch.
- `nested-lab/losetup-r-device.log`: nested Qubes OS 4.3.2 lab (KSM on at L0), stock packages, shows the
  `losetup -r` case where the write is refused by the loop driver.
- `patch/`: the patch for `main` (with tests) and the variant applied to tag `v4.3.53` for the RPM build.
- `traces.md`: the runs as collapsed blocks, as pasted in the PR.

No security impact is claimed: it needs an administrator who chose `--required` for that device.
"""
t3 = [("Before: stock qubes-core-dom0-4.3.53-1 (bare metal, KSM off)", "bare-metal/f03-before-stock.log"),
      ("After: patched qubes-core-dom0-4.3.53-1.u2vcore (bare metal, KSM off)", "bare-metal/f03-after-patched.log"),
      ("Regression: normal block device use with the patched package", "bare-metal/f03-regression-patched.log")]
stage(n3, f3, r3, t3)
d3 = os.path.join(OUT, n3)
bu = open(os.path.join(d3, "unit/f03-before-new-tests-on-unpatched-main.log")).read().rstrip("\n")
au = open(os.path.join(d3, "unit/f03-after-core-admin-main-patched.log")).read().rstrip("\n")
with open(os.path.join(d3, "traces.md"), "a") as fh:
    fh.write("\n<details><summary>Unit: new tests on unpatched main (fail), qubes.tests.devices_block with the patch (58/58)</summary>\n\n"
             f"```text\n--- new tests on unpatched main d6f47cb4\n{bu}\n\n--- with the patch\n{au}\n```\n\n</details>\n")

# ---------- 05
n5 = "QubesOS__qubes-core-admin-client__pool-ephemeral-volatile"
f5 = swap + common_scripts + [
    copy("finding-05/bare-metal/f05-before-stock.log", "bare-metal/f05-before-stock.log"),
    copy("finding-05/bare-metal/f05-after-patched.log", "bare-metal/f05-after-patched.log"),
    copy("finding-05/unit/f05-client-main-before-after.log", "unit/f05-client-main-before-after.log"),
    copy("finding-05/unit/f05-after-client-main-patched.log", "unit/f05-after-client-main-patched.log"),
    copy("finding-05/qubes-core-admin-client-main.patch", "patch/qubes-core-admin-client-main.patch"),
    copy("finding-05/qubes-core-admin-client-v4.3.36.patch", "patch/qubes-core-admin-client-v4.3.36.patch"),
    copy("scripts/mkpatch05.py", "scripts/mkpatch05.py"),
    copy("scripts/t05.py", "scripts/t05.py"),
]
r5 = f"""# qubes-core-admin-client: `Pool.ephemeral_volatile` is `True` for every pool

`qubesadmin.storage.Pool.ephemeral_volatile` returns `bool(self.config['ephemeral_volatile'])`. The value
comes from `admin.pool.Info` as the string `'False'` or `'True'`, and `bool('False')` is `True`, so the
property says `True` for every pool. `Volume` in the same file already compares with `== 'True'`; the patch in
`patch/` does the same and adds a test.

| | stock `python3-qubesadmin-4.3.36-1` | patched |
|---|---|---|
| `vm-pool` (`ephemeral_volatile False` in `qvm-pool info`) | `Pool.ephemeral_volatile=True` | `False` |
| test pool created with `ephemeral_volatile=True` | `True` | `True` |
| after `qvm-pool set ... -o ephemeral_volatile=False` | `True` | `False` |

{ENV}
No code in the Qubes repositories reads this property today (`qvm-pool info` prints the raw config), so only
third-party scripts that use the Python API see the wrong value. No security impact.

Status: held in the tracker, no upstream PR for now (see the lane notes: the fix is correct but has no
in-tree consumer, and the maintainers asked for fewer, higher-value PRs).

Files: `bare-metal/f05-before-stock.log`, `bare-metal/f05-after-patched.log` (the patched run also checks that
`qvm-pool add/info/set/remove` behave the same), `unit/` (new test fails on unpatched `main` `9bd168a` with
`True is not False`; 30/30 in `qubesadmin.tests.storage` with the patch), `patch/`, `scripts/t05.py`.
"""
t5 = [("Before: stock python3-qubesadmin-4.3.36-1 (bare metal, KSM off)", "bare-metal/f05-before-stock.log"),
      ("After: patched python3-qubesadmin-4.3.36-1.u2vcli (bare metal, KSM off)", "bare-metal/f05-after-patched.log"),
      ("Unit: qubesadmin.tests.storage before/after", "unit/f05-client-main-before-after.log")]
stage(n5, f5, r5, t5)
print("staged", os.listdir(OUT))
