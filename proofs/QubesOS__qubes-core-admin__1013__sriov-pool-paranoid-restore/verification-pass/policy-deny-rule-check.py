#!/usr/bin/python3
# Read-only: evaluate the paranoid-restore policy with the qrexec policy parser.
# Part 1 uses the shipped file, with and without one deny line placed before it.
# Part 2 uses the policy that is installed on this system.
import subprocess
import qrexec.policy.parser as qp

SHIPPED = "/etc/qubes/policy.d/85-admin-backup-restore.policy"
DENY = "admin.vm.feature.Set +sriov-pool @tag:backup-restore-mgmt @anyvm deny\n"
print("# " + subprocess.run("echo host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ); rpm -q qubes-core-qrexec-dom0; sha256sum " + SHIPPED, shell=True, capture_output=True, text=True).stdout.strip().replace("\n", "\n# "))
sys_info = {"domains": {
    "dom0": {"tags": [], "type": "AdminVM", "default_dispvm": None, "template_for_dispvms": False},
    "restore-mgmt": {"tags": ["backup-restore-mgmt"], "type": "DispVM", "default_dispvm": None, "template_for_dispvms": False},
    "restored": {"tags": ["backup-restore-in-progress"], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False},
}}
CALLS = [("admin.vm.feature.Set", "sriov-pool"), ("admin.vm.feature.Set", "menu-items"),
         ("admin.vm.property.Set", "template_for_dispvms")]

def run(label, policy):
    for svc, arg in CALLS:
        req = qp.Request(svc, "+" + arg, "restore-mgmt", "restored", system_info=sys_info)
        try:
            res = policy.evaluate(req)
            print("%-17s %s+%s: %s (%s:%s)" % (label, svc, arg, type(res).__name__, res.rule.filepath, res.rule.lineno))
        except Exception as err:
            print("%-17s %s+%s: %s: %s" % (label, svc, arg, type(err).__name__, err))

shipped = open(SHIPPED).read()
run("shipped policy", qp.StringPolicy(policy={"__main__": shipped}))
run("deny line first", qp.StringPolicy(policy={"__main__": DENY + shipped}))
run("installed policy", qp.FilePolicy())
