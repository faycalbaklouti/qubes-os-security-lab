#!/usr/bin/env python3
import pathlib
import re
import subprocess
import sys

REPO = pathlib.Path("./repos/qubes-vmm-xen")
XEN_QUBES = pathlib.Path("./xen-src/xen-4.19.6-qubes")
XEN_STAGING = pathlib.Path("./xen-src/xen-staging")


def git_show(repo: pathlib.Path, ref: str, path: str) -> str:
    r = subprocess.run(["git", "show", f"{ref}:{path}"], cwd=repo, capture_output=True, text=True, check=True)
    return r.stdout


def check_w20_1_01_0301_source() -> None:
    p301 = git_show(REPO, "v4.19.6-10", "0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch")
    assert "writeb(*(const uint8_t*)data, addr);" in p301
    assert "writel(*(const uint32_t*)data, addr);" in p301
    assert "writeq(*(const uint64_t*)data, addr);" in p301
    assert "addr + offset" not in p301
    assert "ASSERT_UNREACHABLE();" in p301

    stg_mm = (XEN_STAGING / "xen/arch/x86/mm.c").read_text()
    assert "write_mmio(addr + offset, data, len)" in stg_mm
    print("PASS SRC W20-1-01: 0301 in v4.19.6-10 omits '+ offset' in subpage_mmio_write_emulate() and hits ASSERT_UNREACHABLE() on >8-byte aligned stores; upstream staging uses write_mmio(addr + offset, ...).")


def check_w20_1_02_spec_and_pkgbuild() -> None:
    for ref in ("v4.19.6-10", "origin/main"):
        spec = git_show(REPO, ref, "xen.spec.in").splitlines()
        cfg_lines = [i for i, l in enumerate(spec, 1) if l.strip().startswith("./configure ")]
        pvshim_lines = [i for i, l in enumerate(spec, 1) if "--disable-pvshim" in l]
        ipxe_dis_lines = [i for i, l in enumerate(spec, 1) if "--disable-ipxe" in l]
        autoreconf_lines = [i for i, l in enumerate(spec, 1) if l.strip() == "autoreconf -i"]
        qemu64_lines = [i for i, l in enumerate(spec, 1) if "--with-system-qemu=/usr/bin/qemu-system-x86_64" in l]

        assert len(cfg_lines) == 1
        assert pvshim_lines and pvshim_lines[0] > cfg_lines[0]
        assert ipxe_dis_lines and ipxe_dis_lines[0] > cfg_lines[0]
        assert autoreconf_lines and autoreconf_lines[0] > cfg_lines[0]
        assert qemu64_lines and qemu64_lines[0] > cfg_lines[0]
        assert any("xen-shim" in l and not l.strip().startswith("#") for l in spec)

    ver_main = git_show(REPO, "origin/main", "version").strip()
    spec_main = git_show(REPO, "origin/main", "xen.spec.in")
    assert ver_main == "4.22.1"
    assert "%define hv_abi 4.19" in spec_main

    pb43 = git_show(REPO, "v4.19.6-10", "archlinux/PKGBUILD.in")
    m_patches = re.search(r"_patches=\((.*?)\)", pb43, re.S)
    m_md5 = re.search(r"md5sums=\((.*?)\)", pb43, re.S)
    assert m_patches and m_md5
    n_sources = 1 + len(m_patches.group(1).split())
    n_md5 = len(m_md5.group(1).split())
    assert n_sources == 9 and n_md5 == 8
    print("PASS SRC W20-1-02: xen.spec.in runs ./configure BEFORE Qubes CONFIG_EXTRA/autoreconf -i on both v4.19.6-10 and main; main has stale hv_abi 4.19 for Xen 4.22.1; v4.19.6-10 PKGBUILD.in has 9 sources vs 8 md5sums.")


def check_w20_1_03_pci_domid_wipe() -> None:
    pci_c = (XEN_QUBES / "tools/libs/light/libxl_pci.c").read_text()
    assert 'if (pci_info_xs_read(gc, new, "domid")) /* already assigned */' in pci_c
    assert 'pci_info_xs_remove(gc, pci, "domid");' in pci_c
    p0607 = git_show(REPO, "v4.19.6-10", "0607-libxl-add-pcidevs-to-stubdomain-earlier.patch")
    assert "libxl__add_pcis(egc, ao, dm_domid, guest_config, &sdss->multidev);" in p0607
    assert "if (stubdomid != 0 && starting)" in p0607
    print("PASS SRC W20-1-03: Confirmed libxl_pci.c:1873 unconditionally calls pci_info_xs_remove(..., \"domid\") on failure and 0607 attaches PCI devices to PV stubdom before HVM xc_test_assign_device().")


def check_w20_1_04_xsa511_and_scrub_debug() -> None:
    cfg43 = git_show(REPO, "v4.19.6-10", "config")
    cfgm = git_show(REPO, "origin/main", "config")
    assert "CONFIG_SCRUB_DEBUG=y" in cfg43
    assert "# CONFIG_DEBUG is not set" in cfg43
    assert "CONFIG_SCRUB_DEBUG=y" in cfgm

    r = subprocess.run(["git", "ls-tree", "-r", "--name-only", "v4.19.6-10"], cwd=REPO, capture_output=True, text=True, check=True)
    patches = r.stdout.splitlines()
    for xsa in ("509", "510", "511", "517", "518", "519", "520"):
        assert not any(f"xsa{xsa}" in p.lower() for p in patches)

    pa = (XEN_QUBES / "xen/common/page_alloc.c").read_text()
    assert "MEMF_no_tlbflush" in pa
    assert "BUG_ON(ptr[i] != SCRUB_PATTERN);" in pa
    assert "scrub_debug = true;" in pa

    flushtlb_h = (XEN_QUBES / "xen/arch/x86/include/asm/flushtlb.h").read_text()
    assert "invalidate_dcache_va_range" in flushtlb_h and "return -EOPNOTSUPP;" in flushtlb_h
    print("PASS SRC W20-1-04: Confirmed CONFIG_SCRUB_DEBUG=y in release config (both branches), XSA-511/509/510/517/518/519/520 absent from v4.19.6-10, and XSA-519 unreachable on x86_64.")


def check_w20_1_05_mwait_init_and_efi() -> None:
    hpet_c = (XEN_QUBES / "xen/arch/x86/hpet.c").read_text()
    mwait_c = (XEN_QUBES / "xen/arch/x86/cpu/mwait-idle.c").read_text()
    cpuidle_c = (XEN_QUBES / "xen/arch/x86/acpi/cpu_idle.c").read_text()
    assert "void __init hpet_broadcast_init(void)" in hpet_c
    assert "int mwait_idle_init(struct notifier_block *nfb, bool from_acpi)" in mwait_c
    assert "hpet_broadcast_init();" in mwait_c
    assert "ret = mwait_idle_init(&cpu_nfb, true);" in cpuidle_c
    assert "acpi_power->count + 1 /* NULL at end */ - 1 /* no C0 */" in mwait_c

    efi_boot = (XEN_QUBES / "xen/common/efi/boot.c").read_text()
    idx_l1tf = efi_boot.index("l1tf_safe_maddr =")
    idx_len0 = efi_boot.index("BAD EFI MEMORY DESCRIPTOR:")
    assert idx_l1tf < idx_len0
    print("PASS SRC W20-1-05: Confirmed 0627/0625 runtime set_cx_pminfo -> mwait_idle_init() calls __init hpet_broadcast_init() and zero-sizes state_table on count==0; 0620 updates l1tf_safe_maddr before len==0 check.")


def main() -> int:
    check_w20_1_01_0301_source()
    check_w20_1_02_spec_and_pkgbuild()
    check_w20_1_03_pci_domid_wipe()
    check_w20_1_04_xsa511_and_scrub_debug()
    check_w20_1_05_mwait_init_and_efi()
    print("ALL W20-1 PYTHON SOURCE INVARIANT CHECKS PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
