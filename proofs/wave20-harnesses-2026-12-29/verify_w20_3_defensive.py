import glob
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import types
import unittest

REPOS = "./repos"
ANACONDA_REF = "./w13/anaconda-41.35-ref"
SALT_VM_REPO = "./w6-2-salt-libvirt/repos/qubes-mgmt-salt-dom0-virtual-machines"
WORKDIR = "./w20-3-boot-installer-secpack"


def read_utf8(path: str) -> str:
    return Path(path).read_text(encoding="utf-8")


def load_kernel_arguments_cls():
    saved = {k: sys.modules[k] for k in list(sys.modules) if k.startswith("pyanaconda")}
    try:
        sys.path.insert(0, ANACONDA_REF)
        pkg = types.ModuleType("pyanaconda")
        pkg.__path__ = [os.path.join(ANACONDA_REF, "pyanaconda")]
        core_pkg = types.ModuleType("pyanaconda.core")
        core_pkg.__path__ = [os.path.join(ANACONDA_REF, "pyanaconda", "core")]
        const_mod = types.ModuleType("pyanaconda.core.constants")
        const_mod.CMDLINE_FILES = []
        const_mod.CMDLINE_APPEND = ["modprobe.blacklist", "ifname", "ip"]
        const_mod.CMDLINE_LIST = ["addrepo"]
        sys.modules["pyanaconda"] = pkg
        sys.modules["pyanaconda.core"] = core_pkg
        sys.modules["pyanaconda.core.constants"] = const_mod

        spec = importlib.util.spec_from_file_location(
            "pyanaconda.core.kernel",
            os.path.join(ANACONDA_REF, "pyanaconda", "core", "kernel.py"),
        )
        mod = importlib.util.module_from_spec(spec)
        sys.modules["pyanaconda.core.kernel"] = mod
        spec.loader.exec_module(mod)
        return mod.KernelArguments
    finally:
        sys.path.remove(ANACONDA_REF)
        for k in list(sys.modules):
            if k.startswith("pyanaconda"):
                del sys.modules[k]
        sys.modules.update(saved)


class TestWave20Track3Audit(unittest.TestCase):
    def test_01_dom0_usb_three_way_compositional_mismatch(self):
        addon_utils = read_utf8(
            f"{REPOS}/qubes-anaconda-addon/org_qubes_os_initial_setup/utils.py"
        )
        self.assertIn('startswith("pci-0000:" + dom0_usb + "-")', addon_utils)

        sys_usb_sls = read_utf8(f"{SALT_VM_REPO}/qvm/sys-usb.sls")
        self.assertIn("{% if dev in usb_pcidevs %}", sys_usb_sls)

        pci_grains = read_utf8(f"{REPOS}/qubes-mgmt-salt-base/_grains/pci_devs.py")
        self.assertIn("yield dev.port_id", pci_grains)

        pciback_sh = read_utf8(
            f"{REPOS}/qubes-core-admin-linux/dracut/modules.d/90qubes-pciback/qubes-pciback.sh"
        )
        self.assertIn("dom0_usb=$(getarg rd.qubes.dom0_usb)", pciback_sh)

        salt_pci_usb_devs_template = ["00_14.0", "00_1d.0"]
        udev_kbd_id_path = "pci-0000:00:14.0-usb-0:1:1.0"

        def eval_spelling(dom0_usb_arg: str):
            usb_pcidevs = list(salt_pci_usb_devs_template)
            for dev in dom0_usb_arg.split(","):
                if dev in usb_pcidevs:
                    usb_pcidevs.remove(dev)
            kept_out_of_sys_usb = "00_14.0" not in usb_pcidevs

            dom0_controllers = dom0_usb_arg.split(",")
            kbd_flagged_for_sys_usb = True
            for dom0_usb in dom0_controllers:
                if udev_kbd_id_path.startswith("pci-0000:" + dom0_usb + "-"):
                    kbd_flagged_for_sys_usb = False
                    break
            default_allow_usb_keyboard = kbd_flagged_for_sys_usb
            return kept_out_of_sys_usb, default_allow_usb_keyboard

        kept_colon, allow_kbd_colon = eval_spelling("00:14.0")
        self.assertFalse(kept_colon)
        self.assertFalse(allow_kbd_colon)

        kept_underscore, allow_kbd_underscore = eval_spelling("00_14.0")
        self.assertTrue(kept_underscore)
        self.assertTrue(allow_kbd_underscore)

        kept_sbdf, allow_kbd_sbdf = eval_spelling("0000:00:14.0")
        self.assertFalse(kept_sbdf)
        self.assertTrue(allow_kbd_sbdf)

    def test_02_anaconda_kernel_args_preservation_and_skip_grub(self):
        KernelArguments = load_kernel_arguments_cls()

        def preserve_boot_args(cmdline: str, uname_rel: str = "6.12.0-1.qubes.fc41.x86_64"):
            kargs = KernelArguments.from_string(cmdline)
            global_no_preserve_args = [
                "stage2", "root", "rescue", "rd.live.check",
                "ip", "repo", "ks", "rd.md", "rd.luks",
                "rd.dm", "rd.lvm.lv", "rd.lvm", "rd.neednet",
                "rd.net.dhcp.vendor-class", "rd.driver.pre",
                "rd.live.overlay.overlayfs", "x86_64", "resume",
            ]
            out = []
            for opt, arg in kargs.items_raw():
                if opt.startswith("inst."):
                    continue
                if opt in global_no_preserve_args or opt == uname_rel:
                    continue
                new_arg = opt
                if arg:
                    new_arg += "=%s" % arg
                out.append(new_arg)
            return " ".join(out), kargs

        preserved_bl, _ = preserve_boot_args(
            "modprobe.blacklist=nouveau modprobe.blacklist=amdgpu"
        )
        self.assertEqual(preserved_bl, "modprobe.blacklist=nouveau amdgpu")

        preserved_pci, _ = preserve_boot_args(
            "rd.qubes.hide_pci=00:14.0 rd.qubes.hide_pci=00:1f.0"
        )
        self.assertEqual(preserved_pci, "rd.qubes.hide_pci=00:1f.0")
        self.assertNotIn("00:14.0", preserved_pci)

        preserved_osi, _ = preserve_boot_args('acpi_osi="!Windows 2020"')
        self.assertEqual(preserved_osi, "acpi_osi=!Windows 2020")

        _, kargs_bare = preserve_boot_args("skip_grub")
        self.assertIsNone(kargs_bare.get("skip_grub", False))
        self.assertFalse(bool(kargs_bare.get("skip_grub", False)))
        self.assertTrue(kargs_bare.is_enabled("skip_grub"))

        _, kargs_zero = preserve_boot_args("skip_grub=0")
        self.assertEqual(kargs_zero.get("skip_grub", False), "0")
        self.assertTrue(bool(kargs_zero.get("skip_grub", False)))
        self.assertFalse(kargs_zero.is_enabled("skip_grub"))

    def test_03_anaconda_addon_get_default_tpool_and_radiobutton(self):
        utils_src = read_utf8(
            f"{REPOS}/qubes-anaconda-addon/org_qubes_os_initial_setup/utils.py"
        )
        self.assertIn("fs_major = (fs_stat.st_dev & 0xFF00) >> 8", utils_src)
        self.assertIn("fs_minor = fs_stat.st_dev & 0xFF", utils_src)

        st_dev_dm260 = os.makedev(253, 260)
        self.assertEqual(os.major(st_dev_dm260), 253)
        self.assertEqual(os.minor(st_dev_dm260), 260)
        self.assertEqual(st_dev_dm260 & 0xFF, 4)

        def parse_root_table(root_table_bytes: bytes, sysfs_dm_names: dict):
            _start, _sectors, target_type, target_args = root_table_bytes.decode().split(" ", 3)
            if target_type not in ("thin", "linear"):
                return None
            lower_devnum, _args = target_args.split(" ")
            if lower_devnum not in sysfs_dm_names:
                raise FileNotFoundError(f"/sys/dev/block/{lower_devnum}/dm/name")
            lower_devname = sysfs_dm_names[lower_devnum]
            if lower_devname.endswith("-tpool"):
                lower_devname = lower_devname.replace("--", "=")
                volume_group, thin_pool, _tpool = lower_devname.rsplit("-", 2)
                volume_group = volume_group.replace("=", "-")
                thin_pool = thin_pool.replace("=", "-")
            else:
                lower_devname = lower_devname.replace("--", "=")
                volume_group, _lv_name = lower_devname.rsplit("-", 1)
                volume_group = volume_group.replace("=", "-")
                thin_pool = None
            return volume_group, thin_pool

        vg_luks, tp_luks = parse_root_table(
            b"0 41943040 linear 253:0 2048\n",
            {"253:0": "luks-11111111-2222-3333-4444-555555555555", "253:1": "qubes_dom0-root"},
        )
        self.assertEqual(vg_luks, "luks-11111111-2222-3333-4444")
        self.assertIsNone(tp_luks)

        with self.assertRaises(FileNotFoundError):
            parse_root_table(b"0 41943040 linear 259:3 2048\n", {"253:0": "qubes_dom0-root"})

        with self.assertRaises(ValueError):
            parse_root_table(
                b"0 20971520 linear 253:0 2048\n20971520 20971520 linear 253:0 41945088\n",
                {"253:0": "luks-uuid"},
            )

        spoke_src = read_utf8(
            f"{REPOS}/qubes-anaconda-addon/org_qubes_os_initial_setup/gui/spokes/qubes_os.py"
        )
        self.assertIn(
            "self.choice_select_pool.create_pool_choice.set_selected(\n                self.qubes_data.create_default_tpool\n            )",
            spoke_src,
        )
        self.assertNotIn("custom_pool_choice.set_selected", spoke_src)

    def test_04_libvirt_and_lvm2_keys_and_virtxend_socket(self):
        now = int(time.time())
        p_r43_key = subprocess.run(
            ["git", "-C", f"{REPOS}/qubes-core-libvirt", "show", "origin/release4.3:redhat-jiri-denemark-key.asc"],
            capture_output=True,
            check=True,
        )
        p_gpg = subprocess.run(
            ["gpg", "--show-keys", "--with-colons"],
            input=p_r43_key.stdout,
            capture_output=True,
            check=True,
        )
        pub_line = [l for l in p_gpg.stdout.decode().splitlines() if l.startswith("pub:")][0].split(":")
        self.assertEqual(pub_line[1], "e")
        self.assertLess(int(pub_line[6]), now)

        p_veillard = subprocess.run(
            ["gpg", "--show-keys", "--with-colons", f"{REPOS}/qubes-core-libvirt/redhat-veillard-key.asc"],
            capture_output=True,
            text=True,
            check=True,
        )
        v_pub = [l for l in p_veillard.stdout.splitlines() if l.startswith("pub:")][0].split(":")
        self.assertEqual(v_pub[3], "17")
        self.assertEqual(v_pub[2], "1024")

        p_lvm_key = subprocess.run(
            ["gpg", "--show-keys", "--with-colons", f"{REPOS}/qubes-lvm2/mcsontos-key.asc"],
            capture_output=True,
            text=True,
            check=True,
        )
        l_pub = [l for l in p_lvm_key.stdout.splitlines() if l.startswith("pub:")][0].split(":")
        self.assertEqual(l_pub[1], "e")
        self.assertLess(int(l_pub[6]), now)

        lvm_spec = read_utf8(f"{REPOS}/qubes-lvm2/lvm2.spec.in")
        self.assertIn("--with-default-use-devices-file=1", lvm_spec)
        dom0_preset = read_utf8(
            f"{REPOS}/qubes-core-admin-linux/system-config/75-qubes-dom0.preset"
        )
        self.assertIn("enable virtxend.socket", dom0_preset)
        self.assertNotIn("enable libvirtd", dom0_preset)
        self.assertNotIn("lvm-devices-import", dom0_preset)

        libvirt_spec = read_utf8(f"{REPOS}/qubes-core-libvirt/libvirt.spec.in")
        self.assertIn("%define with_polkit 0", libvirt_spec)
        self.assertIn("cat >> src/remote/libvirtd.conf", libvirt_spec)
        self.assertNotIn("virtxend.conf", libvirt_spec.split("cat >> src/remote/libvirtd.conf")[1][:300])

    def test_05_qubes_secpack_trust_anchors_and_hygiene(self):
        secpack = f"{REPOS}/qubes-secpack"
        now = int(time.time())
        with tempfile.TemporaryDirectory() as td:
            os.chmod(td, 0o700)
            env = dict(os.environ, GNUPGHOME=td)

            p_woju = subprocess.run(
                ["gpg", "--import", f"{secpack}/keys/doc-signing/woju-qubes-doc-signing-keys.asc"],
                capture_output=True,
                text=True,
                env=env,
            )
            self.assertEqual(p_woju.returncode, 2)
            self.assertIn("500BF9EC3C677AEC", p_woju.stderr)

            for kf in sorted(glob.glob(f"{secpack}/keys/**/*.asc", recursive=True)):
                if "/retired/" not in kf:
                    subprocess.run(["gpg", "--quiet", "--import", kf], env=env)

            for cmd in [
                ["git", "-C", secpack, "tag", "-v", "marmarek_sec_32b11ee0"],
                ["gpg", "--verify", f"{secpack}/digests/Qubes-R4.3.2-x86_64.iso.DIGESTS.asc", f"{secpack}/digests/Qubes-R4.3.2-x86_64.iso.DIGESTS"],
                ["gpg", "--verify", f"{secpack}/canaries/canary-049-2026.txt.sig.marmarek", f"{secpack}/canaries/canary-049-2026.txt"],
                ["gpg", "--verify", f"{secpack}/canaries/canary-049-2026.txt.sig.simon", f"{secpack}/canaries/canary-049-2026.txt"],
                ["gpg", "--verify", f"{secpack}/QSBs/qsb-132-2026.txt.sig.marmarek", f"{secpack}/QSBs/qsb-132-2026.txt"],
                ["gpg", "--verify", f"{secpack}/QSBs/qsb-132-2026.txt.sig.simon", f"{secpack}/QSBs/qsb-132-2026.txt"],
            ]:
                p = subprocess.run(cmd, capture_output=True, text=True, env=env)
                self.assertEqual(p.returncode, 0, f"Failed: {cmd}: {p.stderr}")

            p_unman = subprocess.run(
                ["gpg", "--show-keys", "--with-colons", f"{secpack}/keys/doc-signing/unman-qubes-doc-signing-keys.asc"],
                capture_output=True,
                text=True,
                env=env,
            )
            u_pub = [l for l in p_unman.stdout.splitlines() if l.startswith("pub:")][0].split(":")
            self.assertEqual(u_pub[1], "e")
            self.assertLess(int(u_pub[6]), now)

            for uncert_key_id in ["C7ABBE591CBE626C", "16D7539A228D30DB", "D2415BA744612EE3"]:
                cs = subprocess.run(
                    ["gpg", "--check-sigs", "--with-colons", uncert_key_id],
                    capture_output=True,
                    text=True,
                    env=env,
                )
                qmsk_sigs = [l for l in cs.stdout.splitlines() if l.startswith("sig:") and "DDFA1A3E36879494" in l]
                self.assertEqual(qmsk_sigs, [])

            subprocess.run(
                ["gpg", "--quiet", "--import", f"{secpack}/keys/security-team/retired/joanna-qubes-secpack-signing-key.asc"],
                env=env,
            )
            p_c26 = subprocess.run(
                ["gpg", "--verify", f"{secpack}/canaries/canary-026-2021.txt.sig.joanna", f"{secpack}/canaries/canary-026-2021.txt"],
                capture_output=True,
                text=True,
                env=env,
            )
            self.assertEqual(p_c26.returncode, 1)

            multisig_src = read_utf8(f"{secpack}/utils/multisigntx-combine")
            self.assertIn('print >>sys.stderr, "Loading transaction no {}".format(counter)', multisig_src)
            with self.assertRaises(TypeError):
                eval('print >>sys.stderr, "Loading transaction no 1"', {"sys": sys})

    def test_06_stubdom_legacy_retirement_and_c_asan_invariants(self):
        r43_yml = read_utf8(f"{REPOS}/qubes-builderv2/example-configs/qubes-os-r4.3.yml")
        self.assertIn("vmm-xen-stubdom-linux", r43_yml)
        self.assertNotIn("stubdom-legacy", r43_yml)

        legacy_spec = read_utf8(
            f"{REPOS}/qubes-vmm-xen-stubdom-legacy/xen-hvm-stubdom-legacy.spec.in"
        )
        self.assertIn("BuildRequires: python2-devel", legacy_spec)

        core_spec = read_utf8(f"{REPOS}/qubes-core-admin/rpm_spec/core-dom0.spec.in")
        self.assertIn("Requires:       xen-hvm-stubdom-linux", core_spec)
        self.assertNotIn("xen-hvm-stubdom-legacy", core_spec)

        c_src = os.path.join(WORKDIR, "verify_w20_3_c_invariants.c")
        c_bin = os.path.join(WORKDIR, "verify_w20_3_c_invariants")
        subprocess.run(
            [
                "gcc",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-fsanitize=address,undefined",
                "-O1",
                c_src,
                "-o",
                c_bin,
            ],
            check=True,
        )
        p_run = subprocess.run([c_bin], capture_output=True, text=True, check=True)
        self.assertIn("C_INVARIANTS_OK", p_run.stdout)


if __name__ == "__main__":
    unittest.main(verbosity=2)
