#!/usr/bin/env python3
import os
import subprocess

K618 = "./w17/w17-1-kbackends/linux-6.18.y"
KMAIN = "./w17/w17-1-kbackends/mainline-src"
KQUBES = "./linux-src/linux-6.18.66-qubes"
QKERNEL_REPO = "./repos/qubes-linux-kernel"
QUTILS_REPO = "./repos/qubes-linux-utils"


def read_file(path):
    with open(path, "r", errors="replace") as fh:
        return fh.read()


def git_show(repo, spec):
    r = subprocess.run(
        ["git", "-C", repo, "show", spec],
        check=True,
        text=True,
        capture_output=True,
    )
    return r.stdout


def must_contain(text, needle, label):
    if needle not in text:
        raise AssertionError(f"MISSING [{label}]: {needle!r}")


def must_not_contain(text, needle, label):
    if needle in text:
        raise AssertionError(f"UNEXPECTED [{label}]: {needle!r}")


def check_kernel_trees():
    for name, root in [("linux-6.18.71", K618), ("linux-6.18.66-qubes", KQUBES), ("mainline", KMAIN)]:
        evtchn = read_file(os.path.join(root, "drivers/xen/evtchn.c"))
        evbase = read_file(os.path.join(root, "drivers/xen/events/events_base.c"))
        bind_static_idx = evtchn.index("case IOCTL_EVTCHN_BIND_STATIC:")
        next_case_idx = evtchn.index("case IOCTL_EVTCHN_NOTIFY:", bind_static_idx)
        bind_static_block = evtchn[bind_static_idx:next_case_idx]
        must_not_contain(bind_static_block, "restrict_domid", f"{name} W20-2-01 no restrict_domid in BIND_STATIC")
        must_contain(evtchn, "rc = evtchn_make_refcounted(port, is_static);", f"{name} W20-2-01 evtchn_make_refcounted call")
        must_contain(evbase, "info->refcnt = -1;", f"{name} W20-2-01 refcnt init -1")
        must_contain(evbase, "WARN_ON(info->refcnt != -1);\n\n\tinfo->refcnt = 1;", f"{name} W20-2-01 refcnt clobber")
        must_contain(evbase, "retval = request_irq(irq, handler, irqflags, devname, dev_id);\n\tif (retval != 0) {\n\t\tunbind_from_irq(irq);", f"{name} W20-2-01 unbind_from_irq on request_irq error")

        gntalloc = read_file(os.path.join(root, "drivers/xen/gntalloc.c"))
        must_contain(
            gntalloc,
            "next = list_entry(gref->next_gref.next,\n\t\t\t\t\t  struct gntalloc_gref, next_gref);",
            f"{name} W20-2-02 gntalloc_vma_close walks next_gref",
        )
        must_contain(
            gntalloc,
            "gref = list_entry(gref->next_file.next,\n\t\t\t\tstruct gntalloc_gref, next_file);",
            f"{name} W20-2-02 gntalloc_mmap walks next_file",
        )
        must_contain(
            gntalloc,
            "gref_size -= (op->count - i);",
            f"{name} W20-2-02 add_grefs undo off-by-one",
        )
        must_contain(
            gntalloc,
            "if (gref->gref_id) {\n\t\tif (gref->page)\n\t\t\tgnttab_end_foreign_access(gref->gref_id, gref->page);",
            f"{name} W20-2-02 __del_gref skips page free when gref_id==0",
        )

        gntdev = read_file(os.path.join(root, "drivers/xen/gntdev.c"))
        gntdev_h = read_file(os.path.join(root, "drivers/xen/gntdev-common.h"))
        must_contain(gntdev_h, "struct gntab_unmap_queue_data unmap_data;", f"{name} W20-2-03 single embedded unmap_data")
        must_contain(gntdev, "gnttab_unmap_refs_async(&map->unmap_data);", f"{name} W20-2-03 async reuse")
        must_contain(gntdev, "op.index = map->index << PAGE_SHIFT;", f"{name} W20-2-05 signed int shift")
        must_contain(gntdev, "unpin_user_pages_dirty_lock(batch->pages, batch->nr_pages, batch->writeable);", f"{name} W20-2-06 shared batch->writeable")

        dmabuf = read_file(os.path.join(root, "drivers/xen/gntdev-dmabuf.c"))
        must_contain(dmabuf, "gntdev_add_map(priv, map);", f"{name} W20-2-04 dmabuf_exp adds map to priv->maps")
        must_contain(dmabuf, "dmabuf_exp_remove_map(gntdev_dmabuf->u.exp.priv,\n\t\t\t      gntdev_dmabuf->u.exp.map);", f"{name} W20-2-04 dmabuf_exp_ops_release removes map")

        scsiback = read_file(os.path.join(root, "drivers/xen/xen-scsiback.c"))
        must_contain(scsiback, "if (tpg->param_alias[len - 1] == '\\n')", f"{name} W20-2-07 alias len-1 underflow")
        must_contain(scsiback, "if (ret < 0) {\n\t\tkfree(tpg);\n\t\treturn NULL;\n\t}", f"{name} W20-2-07 make_tpg NULL return")
        must_contain(scsiback, "scsiback_drop_nexus(tpg);\n\t/*\n\t * Deregister the se_tpg from TCM.\n\t */\n\tcore_tpg_deregister(se_tpg);", f"{name} W20-2-07 drop_tpg ignores drop_nexus error")

        print(f"[PASS] {name}: all W20-2-01..W20-2-07 upstream source invariants present")

    gtab = read_file(os.path.join(K618, "drivers/xen/grant-table.c"))
    must_contain(gtab, "void gnttab_unmap_refs_async(struct gntab_unmap_queue_data* item)\n{\n\tINIT_DELAYED_WORK(&item->gnttab_work, gnttab_unmap_work);", "6.18.71 gnttab_unmap_refs_async INIT_DELAYED_WORK")
    print("[PASS] drivers/xen/grant-table.c INIT_DELAYED_WORK inside gnttab_unmap_refs_async verified")


def check_qubes_kernel_and_u2mfn():
    cfg_qubes_618 = git_show(QKERNEL_REPO, "origin/stable-6.18:config-qubes")
    cfg_base_618 = git_show(QKERNEL_REPO, "origin/stable-6.18:config-base")
    cfg_base_main = git_show(QKERNEL_REPO, "origin/main:config-base")
    mod_sign_618 = git_show(QKERNEL_REPO, "origin/stable-6.18:mod-sign.sh")
    spec_618 = git_show(QKERNEL_REPO, "origin/stable-6.18:kernel.spec.in")
    spec_main = git_show(QKERNEL_REPO, "origin/main:kernel.spec.in")

    must_contain(cfg_qubes_618, "CONFIG_XEN_GNTDEV_DMABUF=y", "config-qubes enables gntdev-dmabuf")
    must_contain(cfg_qubes_618, "# CONFIG_KEXEC is not set", "config-qubes disables KEXEC")
    must_contain(cfg_base_618, "CONFIG_KEXEC_FILE=y", "config-base leaves KEXEC_FILE=y")
    must_contain(cfg_base_618, "# CONFIG_KEXEC_SIG_FORCE is not set", "config-base leaves KEXEC_SIG_FORCE unset")
    must_contain(cfg_base_618, "CONFIG_XEN_SCSI_BACKEND=m", "config-base builds xen-scsiback=m")
    must_contain(cfg_base_618, 'CONFIG_MODULE_SIG_HASH="sha512"', "config-base sha512 module sig")
    must_contain(mod_sign_618, "./scripts/sign-file sha256", "mod-sign.sh hardcodes sha256")
    must_contain(cfg_base_618, "CONFIG_RANDOM_KMALLOC_CACHES=y", "stable-6.18 has RANDOM_KMALLOC_CACHES=y")
    must_not_contain(cfg_base_main, "CONFIG_RANDOM_KMALLOC_CACHES=y", "main 7.3.9 dropped RANDOM_KMALLOC_CACHES=y")
    must_contain(cfg_base_main, "CONFIG_MODULE_SIG_KEY_TYPE_MLDSA_87=y", "main 7.3.9 switches module signing key to ML-DSA-87")
    must_contain(spec_618, "M=%_builddir/u2mfn modules", "stable-6.18 still builds u2mfn.ko")
    must_not_contain(spec_main, "u2mfn", "main removed u2mfn")

    u2mfn_c = git_show(QUTILS_REPO, "97271bab41f588b0c9dc8cbcf3ff70bd775e1ec3:kernel-modules/u2mfn/u2mfn.c")
    must_contain(u2mfn_c, "__free_page(f->private_data);", "u2mfn __free_page bug (dedup W11-1-07)")
    must_contain(u2mfn_c, "apply_to_page_range(current->mm, data, PAGE_SIZE, u2mfn_get_mfn, &mfn);", "u2mfn unchecked apply_to_page_range")
    print("[PASS] Qubes kernel configs, spec, mod-sign.sh, and legacy u2mfn assertions passed")


if __name__ == "__main__":
    check_kernel_trees()
    check_qubes_kernel_and_u2mfn()
    print("ALL W20-2 STATIC SOURCE ASSERTIONS PASSED")
