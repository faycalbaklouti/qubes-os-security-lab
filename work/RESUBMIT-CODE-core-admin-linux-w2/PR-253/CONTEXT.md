# Context: QubesOS/qubes-core-admin-linux#253 as it is today (head 6b501059a2687d66108091469b658ff1cdeec568, base f2120f69f8, main now 2532b67)

## Commit messages
--- 6b501059a2687d66108091469b658ff1cdeec568
dom0: raise default xen_gntalloc limit to 65536 pages

Linux's xen_gntalloc driver defaults to limit=1024 pages (4 MiB). While
qubes-gui-agent-linux and qubes-vmm-xen-stubdom-linux raise that limit
in GUI qubes and stubdomains, dom0 is left at 1024 pages. Because each
dom0->VM qrexec-client data vchan allocates 33 grant pages and each
running qube's qubesdb-daemon allocates 3 grant pages, ~31 concurrent
qrexec-client calls or ~341 running qubes exhaust dom0's gntalloc pool
and block VM startups and dom0->VM qrexec calls.

- Ship /usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf setting
  options xen_gntalloc limit=65536 (256 MiB). kmod passes options from
  all modprobe.d files in file name order and the last limit= wins, so
  the 00- prefix lets any administrator file in /etc/modprobe.d
  override it.
- Ship 50-qubes-xen-gntalloc.rules and a %post check so systems booting
  an unregenerated initramfs or upgrading in place raise the unconfigured
  1024 default to 65536. %post only touches sysfs on a Xen dom0.
- Add vmupdate/tests/test_dom0_gntalloc.py.

Related to QubesOS/qubes-issues#11373

## Diff against the base
~~~diff
diff --git a/rpm_spec/core-dom0-linux.spec.in b/rpm_spec/core-dom0-linux.spec.in
index 0e2594e..ccc19ec 100644
--- a/rpm_spec/core-dom0-linux.spec.in
+++ b/rpm_spec/core-dom0-linux.spec.in
@@ -153,6 +153,7 @@ install -D system-config/cpufreq-xen.modules $RPM_BUILD_ROOT/etc/sysconfig/modul
 install -m 0440 -D system-config/qubes.sudoers $RPM_BUILD_ROOT/etc/sudoers.d/qubes
 install -m 0644 -D -- system-config/polkit-1-qubes-allow-all.rules "$RPM_BUILD_ROOT/etc/polkit-1/rules.d/00-qubes-allow-all.rules"
 install -D system-config/qubes-dom0.modules $RPM_BUILD_ROOT/etc/sysconfig/modules/qubes-dom0.modules
+install -m 0644 -D system-config/00-qubes-xen-gntalloc.conf "$RPM_BUILD_ROOT/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf"
 install -m 0644 -D -- system-config/qubes-sync-clock.cron "$RPM_BUILD_ROOT/etc/cron.d/qubes-sync-clock.cron"
 install -D system-config/lvm-cleanup.cron-daily $RPM_BUILD_ROOT/etc/cron.daily/lvm-cleanup
 install -d $RPM_BUILD_ROOT%_udevrulesdir
@@ -160,6 +161,7 @@ install -m 644 system-config/00-qubes-ignore-devices.rules $RPM_BUILD_ROOT%_udev
 install -m 644 system-config/12-qubes-ignore-lvm-devices.rules $RPM_BUILD_ROOT%_udevrulesdir
 install -m 644 system-config/11-qubes-ignore-zvol-devices.rules $RPM_BUILD_ROOT%_udevrulesdir
 install -m 644 system-config/99z-qubes-mark-ready.rules $RPM_BUILD_ROOT%_udevrulesdir
+install -m 644 system-config/50-qubes-xen-gntalloc.rules $RPM_BUILD_ROOT%_udevrulesdir
 install -m 644 -D system-config/disable-lesspipe.sh $RPM_BUILD_ROOT/etc/profile.d/zz-disable-lesspipe.sh
 install -m 755 -D system-config/kernel-grub2.install $RPM_BUILD_ROOT/usr/lib/kernel/install.d/80-grub2.install
 install -m 755 -D system-config/kernel-xen-efi.install $RPM_BUILD_ROOT/usr/lib/kernel/install.d/90-xen-efi.install
@@ -227,6 +229,14 @@ systemctl --quiet preset usbguard.service
 systemctl --quiet preset qubes-starfighter-display-quirk.service
 systemctl --quiet preset qubes-check-reboot-required.service
 
+# Raise xen_gntalloc limit immediately when still at the 1024-page default
+# (only on a Xen dom0, so builds on other hosts leave their sysfs alone)
+if grep -qs control_d /proc/xen/capabilities && \
+   [ -w /sys/module/xen_gntalloc/parameters/limit ] && \
+   [ "$(cat /sys/module/xen_gntalloc/parameters/limit 2>/dev/null)" = "1024" ]; then
+    echo 65536 > /sys/module/xen_gntalloc/parameters/limit || :
+fi
+
 # migrate dom0-updates check disable flag
 if [ $1 -ge 2 ]; then
     if [ -e /var/lib/qubes/updates/disable-updates ]; then
@@ -332,6 +342,8 @@ chmod -x /etc/grub.d/10_linux
 %_udevrulesdir/12-qubes-ignore-lvm-devices.rules
 %_udevrulesdir/11-qubes-ignore-zvol-devices.rules
 %_udevrulesdir/99z-qubes-mark-ready.rules
+%_udevrulesdir/50-qubes-xen-gntalloc.rules
+/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf
 %attr(0755,root,root) %_prefix/lib/udev/zvol_is_qubes_volume
 /usr/lib/qubes/qubes-starfighter-display-quirk
 %_unitdir/qubes-starfighter-display-quirk.service
diff --git a/system-config/00-qubes-xen-gntalloc.conf b/system-config/00-qubes-xen-gntalloc.conf
new file mode 100644
index 0000000..9e679ea
--- /dev/null
+++ b/system-config/00-qubes-xen-gntalloc.conf
@@ -0,0 +1,4 @@
+# Raise dom0 xen_gntalloc limit from the 1024-page (4 MiB) kernel default to
+# 65536 pages (256 MiB). Each dom0->VM qrexec-client data vchan allocates 33
+# pages and each running qube's qubesdb-daemon allocates 3 pages.
+options xen_gntalloc limit=65536
diff --git a/system-config/50-qubes-xen-gntalloc.rules b/system-config/50-qubes-xen-gntalloc.rules
new file mode 100644
index 0000000..4dbeef1
--- /dev/null
+++ b/system-config/50-qubes-xen-gntalloc.rules
@@ -0,0 +1,4 @@
+# Apply the raised limit when xen_gntalloc was already loaded in an older
+# initramfs with the kernel's 1024-page default, without overriding custom
+# /etc/modprobe.d settings.
+ACTION=="add", SUBSYSTEM=="module", KERNEL=="xen_gntalloc", ATTR{parameters/limit}=="1024", ATTR{parameters/limit}="65536"
diff --git a/vmupdate/tests/test_dom0_gntalloc.py b/vmupdate/tests/test_dom0_gntalloc.py
new file mode 100644
index 0000000..128f5c6
--- /dev/null
+++ b/vmupdate/tests/test_dom0_gntalloc.py
@@ -0,0 +1,130 @@
+# coding=utf-8
+#
+# The Qubes OS Project, https://www.qubes-os.org
+#
+# This program is free software; you can redistribute it and/or
+# modify it under the terms of the GNU General Public License
+# as published by the Free Software Foundation; either version 2
+# of the License, or (at your option) any later version.
+#
+# This program is distributed in the hope that it will be useful,
+# but WITHOUT ANY WARRANTY; without even the implied warranty of
+# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
+# GNU General Public License for more details.
+#
+# You should have received a copy of the GNU General Public License
+# along with this program; if not, see <https://www.gnu.org/licenses/>.
+
+import re
+import shutil
+import subprocess
+from pathlib import Path
+
+ROOT = Path(__file__).parents[2]
+MODPROBE_CONF = ROOT / "system-config" / "00-qubes-xen-gntalloc.conf"
+UDEV_RULE = ROOT / "system-config" / "50-qubes-xen-gntalloc.rules"
+SPEC_FILE = ROOT / "rpm_spec" / "core-dom0-linux.spec.in"
+EXPECTED_LIMIT = 65536
+QREXEC_CLIENT_PAGES = 33
+
+
+def test_modprobe_raises_dom0_gntalloc_limit(tmp_path):
+    assert MODPROBE_CONF.is_file(), f"missing {MODPROBE_CONF}"
+    text = MODPROBE_CONF.read_text(encoding="utf-8")
+    match = re.search(
+        r"^\s*options\s+xen[_-]gntalloc\s+limit=(\d+)\s*$",
+        text,
+        re.MULTILINE,
+    )
+    assert match is not None, f"invalid modprobe config: {text!r}"
+    limit = int(match.group(1))
+    assert limit == EXPECTED_LIMIT
+    assert limit // QREXEC_CLIENT_PAGES >= 1000
+
+    modprobe = shutil.which("modprobe")
+    if modprobe:
+        conf_dir = tmp_path / "modprobe.d"
+        conf_dir.mkdir()
+        shutil.copy2(MODPROBE_CONF, conf_dir / MODPROBE_CONF.name)
+        res = subprocess.run(
+            [modprobe, "-C", str(conf_dir), "-c"],
+            capture_output=True,
+            text=True,
+            check=True,
+        )
+        assert f"options xen_gntalloc limit={EXPECTED_LIMIT}" in res.stdout
+
+
+def test_modprobe_conf_sorts_before_admin_overrides():
+    # kmod concatenates "options" lines from all modprobe.d files in file
+    # name order and the kernel keeps the last value, so the shipped file
+    # must sort before any administrator file in /etc/modprobe.d.
+    for admin_name in ("gntalloc.conf", "local.conf", "xen.conf", "01-x.conf"):
+        assert MODPROBE_CONF.name < admin_name
+
+
+def test_udev_rule_raises_only_default_1024_limit():
+    assert UDEV_RULE.is_file(), f"missing {UDEV_RULE}"
+    rule_text = UDEV_RULE.read_text(encoding="utf-8")
+    assert 'SUBSYSTEM=="module"' in rule_text
+    assert 'KERNEL=="xen_gntalloc"' in rule_text
+    assert 'ATTR{parameters/limit}=="1024"' in rule_text
+    assert f'ATTR{{parameters/limit}}="{EXPECTED_LIMIT}"' in rule_text
+
+    udevadm = shutil.which("udevadm")
+    if udevadm:
+        verify_help = subprocess.run(
+            [udevadm, "verify", "--help"],
+            capture_output=True,
+            text=True,
+            check=False,
+        )
+        if verify_help.returncode == 0:
+            subprocess.run(
+                [udevadm, "verify", str(UDEV_RULE)],
+                capture_output=True,
+                text=True,
+                check=True,
+            )
+
+
+def test_spec_installs_and_applies_gntalloc_limit(tmp_path):
+    spec = SPEC_FILE.read_text(encoding="utf-8")
+    assert "/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf" in spec
+    assert "50-qubes-xen-gntalloc.rules" in spec
+
+    match = re.search(
+        r"(# Raise xen_gntalloc limit.*?fi\n)",
+        spec,
+        re.DOTALL,
+    )
+    assert match is not None, "missing xen_gntalloc %post snippet in spec"
+    limit_file = tmp_path / "limit"
+    caps_file = tmp_path / "capabilities"
+    snippet = (
+        match.group(1)
+        .replace(
+            "/sys/module/xen_gntalloc/parameters/limit",
+            str(limit_file),
+        )
+        .replace("/proc/xen/capabilities", str(caps_file))
+    )
+    script = tmp_path / "post_snippet.sh"
+    script.write_text(f"set -eu\n{snippet}", encoding="utf-8")
+    subprocess.run(["sh", "-n", str(script)], check=True)
+
+    # Outside dom0 (build host, chroot) the running kernel is left alone
+    limit_file.write_text("1024\n", encoding="utf-8")
+    subprocess.run(["sh", str(script)], check=True)
+    assert limit_file.read_text(encoding="utf-8").strip() == "1024"
+    caps_file.write_text("control_d\n", encoding="utf-8")
+
+    # Default 1024 is raised immediately to 65536
+    limit_file.write_text("1024\n", encoding="utf-8")
+    subprocess.run(["sh", str(script)], check=True)
+    assert limit_file.read_text(encoding="utf-8").strip() == str(EXPECTED_LIMIT)
+
+    # Custom administrator override is preserved untouched
+    limit_file.write_text("131072\n", encoding="utf-8")
+    subprocess.run(["sh", str(script)], check=True)
+    assert limit_file.read_text(encoding="utf-8").strip() == "131072"
~~~