#!/usr/bin/python3
"""dm01.py: VT-d remapping entries for a two-vector MSI, requested by sys-usb's stub domain.

Runs in dom0.  The probe in sys-usb's stub domain maps single MSIs on the xHCI until no free entry
is left below the highest used one, maps two more, then dom0's AHCI (00:1f.2) takes the next
entry.  The probe frees the two and asks for a two-vector MSI on the xHCI.  The remapping table is
dumped (xl debug-key V) after every step.
"""
import re
import subprocess
import time

XHCI_DEVFN = 0x88
XHCI_SID = "0088"
AHCI_BDF = "0000:00:1f.2"
AHCI_SID = "00fa"


def run(cmd):
    return subprocess.run(cmd, shell=True, capture_output=True, text=True).stdout


def probe(cmd):
    out = run(f"bash /root/lab/dmcmd.sh sys-usb-dm {cmd}").strip()
    print(out, flush=True)
    rc = re.search(r"rc=(-?\d+)", out)
    pirq = re.search(r"pirq=(-?\d+)", out)
    return (int(rc.group(1)) if rc else None, int(pirq.group(1)) if pirq else None)


def entries(label):
    run("xl dmesg -c >/dev/null; xl debug-key V")
    time.sleep(2)
    found = {}
    for m in re.finditer(r"[RP]:\s+([0-9a-f]{4}):\s+\d+\s+\d+\s+([0-9a-f]{4})\s+([0-9a-f]{2})\s",
                         run("xl dmesg")):
        found[int(m.group(1), 16)] = (m.group(2), m.group(3))
    print(f"--- remapping entries {label}: {len(found)} present, highest "
          f"{max(found):#06x}" if found else f"--- remapping entries {label}: none parsed",
          flush=True)
    return found


def show(table, idxs):
    for i in idxs:
        sid, vec = table.get(i, ("----", "--"))
        print(f"    entry {i:#06x}: SID {sid} vector {vec}", flush=True)


def main():
    target = int(run("xl domid sys-usb").strip())
    print(f"target sys-usb = d{target}, its device model = d{run('xl domid sys-usb-dm').strip()}")
    run("qvm-run --pass-io -u root sys-usb 'echo $(lspci -D -n -d 1033:0194 | cut -d\" \" -f1)"
        " > /sys/bus/pci/drivers/xhci_hcd/unbind'")
    run(f"echo {AHCI_BDF} > /sys/bus/pci/drivers/ahci/unbind")
    start = entries("at the start (sys-usb's xHCI driver and dom0's AHCI driver unbound)")
    holes = [i for i in range(max(start) + 1) if i not in start]
    print(f"free entries below the highest one: {[hex(h) for h in holes]}")
    fillers = []
    for _ in holes:
        rc, pirq = probe(f"map {target} 0 -1 0 {XHCI_DEVFN:#x} 1")
        if rc == 0:
            fillers.append(pirq)
    filled = entries("after filling those entries with single MSIs on the xHCI")
    _, pirq_a = probe(f"map {target} 0 -1 0 {XHCI_DEVFN:#x} 1")
    _, pirq_b = probe(f"map {target} 0 -1 0 {XHCI_DEVFN:#x} 1")
    pair_table = entries("after two more single MSIs on the xHCI")
    pair = sorted(set(pair_table) - set(filled))
    print(f"entries of the two single MSIs: {[hex(i) for i in pair]}")
    run(f"echo {AHCI_BDF} > /sys/bus/pci/drivers/ahci/bind")
    time.sleep(3)
    victim_table = entries("after dom0 binds its AHCI driver")
    victim = sorted(i for i in set(victim_table) - set(pair_table)
                    if victim_table[i][0] == AHCI_SID)
    print(f"dom0 AHCI entries: {[hex(i) for i in victim]}")
    show(victim_table, pair + victim)
    probe(f"unmap {target} {pirq_a}")
    probe(f"unmap {target} {pirq_b}")
    entries("after the probe frees the two single MSIs")
    rc, pirq_m = probe(f"map {target} 4 -1 0 {XHCI_DEVFN:#x} 2")
    after = entries("after the probe maps a two-vector MSI on the xHCI")
    print("dom0 AHCI entry and its neighbours, before and after the two-vector MSI:")
    for i in sorted(set(pair) | set(victim)):
        print(f"    entry {i:#06x}: before SID {victim_table.get(i, ('----', '--'))[0]} vector "
              f"{victim_table.get(i, ('----', '--'))[1]}, after SID "
              f"{after.get(i, ('----', '--'))[0]} vector {after.get(i, ('----', '--'))[1]}")
    taken = [i for i in victim if after.get(i, ("", ""))[0] == XHCI_SID]
    print("VERDICT: " + ("AHCI_ENTRY_OVERWRITTEN" if taken else "AHCI_ENTRY_KEPT"), flush=True)
    if rc == 0:
        probe(f"unmap {target} {pirq_m}")
    for pirq in fillers:
        probe(f"unmap {target} {pirq}")
    run(f"echo {AHCI_BDF} > /sys/bus/pci/drivers/ahci/unbind; echo {AHCI_BDF} > /sys/bus/pci/drivers/ahci/bind")
    entries("after cleanup and a fresh bind of dom0's AHCI")


if __name__ == "__main__":
    main()
