"""Evaluate every Admin API call that a paranoid-mode restore makes from the
restore DisposableVM against 85-admin-backup-restore.policy, using the real
qrexec policy parser. Usage: policy_eval.py <policy file>"""
import sys

from qrexec.exc import AccessDenied
from qrexec.policy.parser import Request, StringPolicy


def dom(vmtype, tags=(), tfd=False):
    return {"tags": list(tags), "type": vmtype, "default_dispvm": "default-dvm",
            "template_for_dispvms": tfd, "power_state": "Halted",
            "uuid": "00000000-0000-0000-0000-%012d" % (abs(hash(vmtype)) % 10**12)}


SYSTEM_INFO = {"domains": {
    "dom0": dom("AdminVM"),
    "disp-backup-restore": dom("DispVM", ["backup-restore-mgmt"]),
    "backupvm": dom("AppVM", ["backup-restore-storage"]),
    "restored-vm": dom("AppVM", ["backup-restore-in-progress",
                                 "created-by-disp-backup-restore"]),
    "restored-disp": dom("DispVM", ["backup-restore-in-progress",
                                    "created-by-disp-backup-restore"]),
    "fedora-dvm": dom("AppVM", tfd=True),
    "work": dom("AppVM"),
}}
SRC = "disp-backup-restore"

# (service, argument, target, where in the client code)
CALLS = [
    ("admin.vm.List", "+", "dom0", "app.domains (restore_info_verify, add_new_vm)"),
    ("admin.vm.property.Get", "+provides_network", "work", "restore_info_verify netvm check"),
    ("admin.vm.property.Get", "+template_for_dispvms", "fedora-dvm", "restore_info_verify template check"),
    ("admin.property.Get", "+default_template", "dom0", "restore_info_verify, template missing"),
    ("admin.property.Get", "+default_dispvm", "dom0", "restore_info_verify, DispVM template missing"),
    ("admin.vm.Create.AppVM", "+fedora", "dom0", "_restore_vms_metadata add_new_vm"),
    ("admin.vm.Create.TemplateVM", "+", "dom0", "_restore_vms_metadata add_new_vm"),
    ("admin.vm.Create.StandaloneVM", "+", "dom0", "_restore_vms_metadata add_new_vm"),
    ("admin.vm.Create.DispVM", "+fedora-dvm", "dom0", "_restore_vms_metadata add_new_vm (named DispVM)"),
    ("admin.vm.CreateInPool.AppVM", "+fedora", "dom0", "add_new_vm with --pool"),
    ("admin.vm.CreateInPool.DispVM", "+fedora-dvm", "dom0", "add_new_vm with --pool (named DispVM)"),
    ("admin.vm.property.Set", "+label", "restored-vm", "_restore_property"),
    ("admin.vm.feature.Set", "+menu-items", "restored-vm", "features, appmenus list"),
    ("admin.vm.tag.Set", "+some-tag", "restored-vm", "tags.add"),
    ("admin.vm.tag.Get", "+some-tag", "restored-vm", "'tag not in new_vm.tags' after tags.add failed"),
    ("admin.vm.firewall.Set", "+", "restored-vm", "core3 handle_firewall_xml"),
    ("admin.vm.notes.Set", "+", "restored-vm", "core3 handle_notes_txt"),
    ("admin.vm.volume.List", "+", "restored-vm", "vm.volumes"),
    ("admin.vm.volume.Info", "+private", "restored-vm", "volume.save_on_stop"),
    ("admin.vm.volume.Import", "+private", "restored-vm", "_handle_volume_data"),
    ("admin.vm.volume.ImportWithSize", "+private", "restored-vm", "_handle_volume_data"),
    ("admin.vm.property.Set", "+netvm", "restored-disp", "property on restored named DispVM"),
    ("qubes.RestoreById", "+backup-id", "backupvm", "_start_retrieval_process"),
    # not allowed on purpose, must stay denied
    ("admin.vm.device.pci.Assign", "+dom0+00_1f.3", "restored-vm", "device assignments (expected DENY)"),
    ("admin.vm.tag.Get", "+some-tag", "work", "tag.Get on a non-restored qube (expected DENY)"),
    ("admin.vm.notes.Set", "+", "work", "notes.Set on a non-restored qube (expected DENY)"),
    ("admin.property.Get", "+default_netvm", "dom0", "never called by restore (expected DENY)"),
    ("admin.vm.Create.AdminVM", "+", "dom0", "(expected DENY)"),
]

policy = StringPolicy(policy={"__main__": open(sys.argv[1]).read()})
for service, arg, target, where in CALLS:
    req = Request(service, arg, SRC, target, system_info=SYSTEM_INFO)
    try:
        res = policy.evaluate(req)
        verdict = "ALLOW -> " + str(getattr(res, "target", "?"))
    except AccessDenied:
        verdict = "DENY"
    print("%-34s %-22s %-14s %-12s %s" % (service, arg, target, verdict, where))
