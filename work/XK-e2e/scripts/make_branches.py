import os, subprocess

LANE = "/srv/qubes-lab/runs/completion-20261212/XK-e2e"
WT = os.path.join(LANE, "wt-xen")
H2 = "/srv/qubes-lab/runs/completion-20261212/H2-public-fixes/kits"
H3 = "/srv/qubes-lab/runs/completion-20261212/H3-xen-boundary/kits"

env = os.environ.copy()
env["GIT_AUTHOR_NAME"] = "faycalbaklouti"
env["GIT_AUTHOR_EMAIL"] = "uugzozefng@proton.me"
env["GIT_COMMITTER_NAME"] = "faycalbaklouti"
env["GIT_COMMITTER_EMAIL"] = "uugzozefng@proton.me"

def git(*args, input_text=None):
    subprocess.run(["git", "-C", WT, "am", "--abort"], env=env, capture_output=True)
    return subprocess.run(["git", "-C", WT, *args], input=input_text, text=True, check=True, env=env, capture_output=True).stdout

def reset_base(branch):
    subprocess.run(["git", "-C", WT, "am", "--abort"], env=env, capture_output=True)
    subprocess.run(["git", "-C", WT, "reset", "--hard"], env=env, check=True, capture_output=True)
    subprocess.run(["git", "-C", WT, "checkout", "-B", branch, "fd1959f8f6f5"], env=env, check=True, capture_output=True)

# 1. mtrr
reset_base("xk/mtrr")
git("am", "--whitespace=error", f"{H2}/xen-hvm-mtrr-save/0001-x86-HVM-MTRR-save-all-variable-range-MTRRs-not-just-.patch")

# 2a. vtd1 alone
reset_base("xk/vtd1")
git("am", "--whitespace=error", f"{H2}/xen-vtd-fault-regs-rmrr/0001-VT-d-clear_fault_bits-should-walk-all-fault-recordin.patch")

# 2b. vtd2 alone (with MISRA 20.7 + CODING_STYLE fix)
reset_base("xk/vtd2")
dmar_h = os.path.join(WT, "xen/drivers/passthrough/vtd/dmar.h")
with open(dmar_h, "r") as f:
    txt = f.read()
old = """#define for_each_rmrr_device(rmrr, bdf, idx)            \\
    list_for_each_entry(rmrr, &acpi_rmrr_units, list)   \\
        /* assume there never is a bdf == 0 */          \\
        for (idx = 0; (bdf = rmrr->scope.devices[idx]) && \\
                 idx < rmrr->scope.devices_cnt; idx++)"""
new = """#define for_each_rmrr_device(rmrr, bdf, idx)            \\
    list_for_each_entry(rmrr, &acpi_rmrr_units, list)   \\
        /* assume there never is a bdf == 0 */          \\
        for ( (idx) = 0; (idx) < (rmrr)->scope.devices_cnt && \\
              ((bdf) = (rmrr)->scope.devices[idx]); (idx)++ )"""
assert old in txt, "old macro not found in dmar.h"
with open(dmar_h, "w") as f:
    f.write(txt.replace(old, new, 1))
msg_vtd2 = """VT-d: check the index before reading the RMRR device scope array

for_each_rmrr_device() reads rmrr->scope.devices[idx] before checking
idx against rmrr->scope.devices_cnt, so every walk that reaches the end
of a scope reads one element past the end of the array.  The value is
not used, as the bound check that follows then ends the loop, but the
access is still outside the allocation.

Check the bound first, and parenthesize the macro parameters.

Fixes: 7d621b2b1205 ("x86: Fix the dom0 booting hang when VT-d is enabled.")
"""
git("add", "xen/drivers/passthrough/vtd/dmar.h")
git("commit", "-F", "-", input_text=msg_vtd2)

# 2c. vtd stacked (1/2 + 2/2)
reset_base("xk/vtd")
git("cherry-pick", "xk/vtd1", "xk/vtd2")

# 3. hypfs
reset_base("xk/hypfs")
git("am", "--whitespace=error", f"{H2}/xen-hypfs-path-buffer/0001-hypfs-don-t-share-the-path-buffer-between-concurrent.patch")

# 4. qmp
reset_base("xk/qmp")
git("am", "--whitespace=error", f"{H2}/xen-libxl-qmp-early-reply/0001-libxl-reject-QMP-replies-to-commands-not-yet-sent.patch")

# 5. vchan
reset_base("xk/vchan")
git("am", "--whitespace=error", f"{H2}/xen-vchan-socket-proxy-eagain/0001-tools-vchan-socket-proxy-don-t-shrink-the-input-buff.patch")

# 6. vpic (subject x86/vPIC: + Fixes without trailing dot)
reset_base("xk/vpic")
git("am", "--whitespace=error", f"{H3}/01-vpic-poll-lock/0001-x86-vpic-clear-the-poll-flag-with-the-vPIC-lock-held.patch")
msg_vpic = git("log", "-1", "--format=%B")
msg_vpic = msg_vpic.replace("x86/vpic: clear the poll flag with the vPIC lock held",
                            "x86/vPIC: clear the poll flag with the vPIC lock held")
msg_vpic = msg_vpic.replace('Fixes: 00a70f44a68c ("[HVM] Update VPIC device model for new interrupt delivery code.")',
                            'Fixes: 00a70f44a68c ("[HVM] Update VPIC device model for new interrupt delivery code")')
git("commit", "--amend", "-F", "-", input_text=msg_vpic)

# 7. vcpu-time (move 3rd hunk to xen/arch/x86/time.c + fix Fixes hash c2e285ea0e6d)
reset_base("xk/vcpu-time")
for relpath, target in [
    ("xen/arch/x86/domain.c", "        rc = 0;\n        v->arch.time_info_guest = area.addr.h;\n\n        force_update_vcpu_system_time(v);"),
    ("xen/arch/x86/x86_64/domain.c", "        rc = 0;\n        guest_from_compat_handle(v->arch.time_info_guest, area.addr.h);\n\n        force_update_vcpu_system_time(v);"),
]:
    p = os.path.join(WT, relpath)
    with open(p, "r") as f:
        t = f.read()
    assert target in t, f"target not found in {relpath}"
    rep = target.replace("        force_update_vcpu_system_time(v);",
                         "        if ( v == current )\n            force_update_vcpu_system_time(v);")
    with open(p, "w") as f:
        f.write(t.replace(target, rep, 1))

time_c = os.path.join(WT, "xen/arch/x86/time.c")
with open(time_c, "r") as f:
    t = f.read()
old_time = """    struct guest_memory_policy policy = { .nested_guest_mode = false };

    if ( map )"""
new_time = """    struct guest_memory_policy policy = { .nested_guest_mode = false };

    if ( v != current )
        return true;

    if ( map )"""
assert old_time in t, "old_time not found in time.c"
with open(time_c, "w") as f:
    f.write(t.replace(old_time, new_time, 1))

msg_time = """x86: don't update secondary system time for a remote vCPU

VCPUOP_register_vcpu_time_memory_area (native and compat) and the
vcpu_info case of map_guest_area() call force_update_vcpu_system_time()
for the vCPU named by the caller, which need not be the current one.
That reaches update_secondary_system_time(), which loads
v->arch.time_guest_area.map and writes through it with no lock held, or
copies into time_info_guest in current's address space.

For the current vCPU this is safe because the area can only be replaced
or unmapped by the vCPU itself or while it is paused. For a remote vCPU
nothing keeps time_guest_area.map in place: the remote vCPU, or a third
vCPU that has paused it, can unmap the area via
VCPUOP_register_vcpu_time_phys_area between the pointer load and the
final store. map_guest_area() pauses only the subject vCPU and holds the
domain lock only across the pointer swap, so neither excludes a remote
writer. The write then hits a page whose page and writable-type
references were already dropped, or faults on the unmapped global vmap
in debug builds.

Guard force_update_vcpu_system_time() with v == current in the unlocked
VCPUOP_register_vcpu_time_memory_area paths, and skip
update_secondary_system_time() when v != current so VCPUOP_register_vcpu_info
still populates primary vcpu_info.time for a paused remote vCPU. The
remote vCPU updates its secondary time area when it is next scheduled.

Fixes: c2e285ea0e6d ("x86: update GADDR based secondary time area")
"""
git("add", "xen/arch/x86/domain.c", "xen/arch/x86/x86_64/domain.c", "xen/arch/x86/time.c")
git("commit", "-F", "-", input_text=msg_time)

# 8. gnttab (fix 753cb68e6530 in body and Fixes:)
reset_base("xk/gnttab")
git("am", "--whitespace=error", f"{H3}/03-gnttab-eperm/0001-gnttab-cope-with-EPERM-from-check_get_page_from_gfn.patch")
msg_gnt = git("log", "-1", "--format=%B").replace("753cb68e653f", "753cb68e6530")
git("commit", "--amend", "-F", "-", input_text=msg_gnt)

# 9. msix (add missing Fixes: tags)
reset_base("xk/msix")
git("am", "--whitespace=error", f"{H3}/04-msix-desc-rcu/0001-x86-msi-free-MSI-descriptors-via-RCU.patch")
msg_msix = git("log", "-1", "--format=%B").rstrip() + '\n\nFixes: a35137373aa9 ("x86: allow guest to set/clear MSI-X mask bit (try 2)")\nFixes: 43147e03e8f4 ("x86/MSI-X: cleanup")\n'
git("commit", "--amend", "-F", "-", input_text=msg_msix)

reset_base("xk/base")
print("All branches created cleanly:")
for b in ["xk/base", "xk/mtrr", "xk/vtd1", "xk/vtd2", "xk/vtd", "xk/hypfs", "xk/qmp", "xk/vchan", "xk/vpic", "xk/vcpu-time", "xk/gnttab", "xk/msix"]:
    out = subprocess.run(["git", "-C", WT, "log", "-1", "--oneline", b], text=True, check=True, capture_output=True).stdout.strip()
    print(" ", b, out)
