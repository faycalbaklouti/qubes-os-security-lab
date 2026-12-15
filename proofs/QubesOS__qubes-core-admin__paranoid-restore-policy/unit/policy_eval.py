import sys

from qrexec.policy import parser

SYSTEM_INFO = {
    "domains": {
        "dom0": {"tags": [], "type": "AdminVM", "default_dispvm": None,
                 "template_for_dispvms": False, "power_state": "Running",
                 "uuid": "00000000-0000-0000-0000-000000000000"},
        "disp-backup-restore": {"tags": ["backup-restore-mgmt"],
                 "type": "DispVM", "default_dispvm": None,
                 "template_for_dispvms": False, "power_state": "Running",
                 "uuid": "11111111-1111-1111-1111-111111111111"},
        "restored": {"tags": ["backup-restore-in-progress"], "type": "AppVM",
                 "default_dispvm": None, "template_for_dispvms": False,
                 "power_state": "Halted",
                 "uuid": "22222222-2222-2222-2222-222222222222"},
        "work": {"tags": [], "type": "AppVM", "default_dispvm": None,
                 "template_for_dispvms": False, "power_state": "Halted",
                 "uuid": "33333333-3333-3333-3333-333333333333"},
    }
}

CALLS = [
    ("admin.property.Get", "+default_template", "dom0"),
    ("admin.property.Get", "+default_dispvm", "dom0"),
    ("admin.property.Get", "+default_netvm", "dom0"),
    ("admin.property.Get", "+default_kernel", "dom0"),
    ("admin.property.Set", "+default_template", "dom0"),
    ("admin.property.Get", "+default_template", "work"),
    ("admin.vm.property.Get", "+provides_network", "work"),
    ("admin.vm.Create.AppVM", "+fedora-44-xfce", "dom0"),
    ("admin.vm.Create.DispVM", "+default-dvm", "dom0"),
    ("admin.vm.notes.Set", "+", "restored"),
    ("admin.vm.tag.Get", "+work-tag", "restored"),
    ("admin.vm.tag.Set", "+work-tag", "restored"),
    ("admin.vm.property.Set", "+netvm", "restored"),
    ("admin.vm.property.Set", "+netvm", "work"),
]


def verdict(policy_text, service, arg, target):
    policy = parser.StringPolicy(policy={"__main__": policy_text})
    request = parser.Request(
        service, arg, "disp-backup-restore",
        "@adminvm" if target == "dom0" else target,
        system_info=SYSTEM_INFO,
    )
    try:
        resolution = policy.evaluate(request)
    except parser.AccessDenied:
        return "denied"
    return type(resolution).__name__.replace("Resolution", "").lower()


before = open(sys.argv[1]).read()
after = open(sys.argv[2]).read()
print("%-24s %-20s %-10s %-8s %-8s" % ("call", "argument", "target", "before", "after"))
for service, arg, target in CALLS:
    print("%-24s %-20s %-10s %-8s %-8s" % (
        service, arg, target,
        verdict(before, service, arg, target),
        verdict(after, service, arg, target)))
