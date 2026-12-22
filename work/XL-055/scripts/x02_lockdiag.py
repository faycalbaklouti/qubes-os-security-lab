#!/usr/bin/env python3
import sys

path = sys.argv[1]
mode = sys.argv[2]
src = open(path).read()

helper = (
    "\nstatic void xl055_log_lock(const char *site, const struct pci_dev *pdev)\n"
    "{\n"
    "    const struct domain *d;\n"
    "    if ( !pdev || pdev->sbdf.dev < 4 || pdev->sbdf.dev > 6 )\n"
    "        return;\n"
    "    d = pdev->domain;\n"
    "    printk(XENLOG_WARNING\n"
    '           "XL055_LOCK site=%s sbdf=%pp dom=%d pcidevs=%d pci_lock=%d event_lock=%d\\n",\n'
    "           site, &pdev->sbdf, d ? (int)d->domain_id : -1,\n"
    "           pcidevs_locked(),\n"
    "           d ? !!rw_is_locked(&d->pci_lock) : -1,\n"
    "           d ? !!rw_is_write_locked(&d->event_lock) : -1);\n"
    "}\n"
)

assert "int msi_free_irq(" in src
src = src.replace(
    "int msi_free_irq(",
    helper + "\nint msi_free_irq(",
    1,
)

old_free = "    list_del(&entry->list);\n    xfree(entry);"
new_free = '    xl055_log_lock("msi_free_irq", entry->dev);\n' + old_free
assert src.count(old_free) == 1
src = src.replace(old_free, new_free, 1)

old_msi_add = "    list_add_tail(&entry->list, &dev->msi_list);\n\n    *desc = entry;"
new_msi_add = '    xl055_log_lock("msi_capability_init", dev);\n' + old_msi_add
assert src.count(old_msi_add) == 1
src = src.replace(old_msi_add, new_msi_add, 1)

old_msix_add = "        list_add_tail(&entry->list, &dev->msi_list);\n        *desc = entry;"
new_msix_add = '        xl055_log_lock("msix_capability_init", dev);\n' + old_msix_add
assert src.count(old_msix_add) == 1
src = src.replace(old_msix_add, new_msix_add, 1)

old_ic = "    if ( pdev->msix )\n    {\n        entry = find_msi_entry(pdev, -1, PCI_CAP_ID_MSIX);"
new_ic = '    xl055_log_lock("pci_msi_conf_write_intercept", pdev);\n' + old_ic
assert src.count(old_ic) == 1
src = src.replace(old_ic, new_ic, 1)

old_rst = "    list_for_each_entry_safe( entry, tmp, &pdev->msi_list, list )\n    {\n        unsigned int i = 0, nr = 1;"
new_rst = '    xl055_log_lock("pci_restore_msi_state", pdev);\n' + old_rst
assert src.count(old_rst) == 1
src = src.replace(old_rst, new_rst, 1)

if mode == "assert":
    old_find = "    list_for_each_entry( entry, &dev->msi_list, list )\n    {\n        if ( entry->msi_attrib.type == cap_id &&"
    new_find = (
        "    if ( dev && dev->domain && dev->domain->domain_id > 0 &&\n"
        "         dev->sbdf.dev >= 4 && dev->sbdf.dev <= 6 )\n"
        "    {\n"
        '        xl055_log_lock("find_msi_entry", dev);\n'
        "        ASSERT(rw_is_locked(&dev->domain->pci_lock) &&\n"
        "               rw_is_write_locked(&dev->domain->event_lock));\n"
        "    }\n"
    ) + old_find
    assert src.count(old_find) == 1
    src = src.replace(old_find, new_find, 1)

open(path, "w").write(src)
print(f"PATCHED {path} mode={mode}")
