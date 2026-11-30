"""Scratch check (not committed): evaluate 85-admin-backup-restore.policy of two
revisions with the qrexec policy parser, for calls the paranoid restore
DisposableVM makes on a qube it just created."""
import pathlib
import subprocess
import sys
import tempfile

from qrexec.policy import parser

REPO = "/srv/qubes-lab/repos/qubes-core-admin"
POLICY = "qubes-rpc-policy/85-admin-backup-restore.policy"


def dom(type_, tags, n):
    return {"internal": None, "tags": tags, "type": type_,
            "template_for_dispvms": False, "default_dispvm": None,
            "icon": "", "label": "", "guivm": None, "relayvm": None,
            "transport_rpc": None, "power_state": "Running",
            "uuid": f"00000000-0000-0000-0000-00000000000{n}"}


SYSTEM_INFO = {"domains": {
    "dom0": dom("AdminVM", [], 0),
    "disp-backup-restore": dom("DispVM", ["backup-restore-mgmt"], 1),
    "restored": dom("AppVM", ["backup-restore-in-progress"], 2),
}}

# (service, argument, what a legitimate restore needs it for)
LEGIT = [
    ("admin.vm.property.Set", "+virt_mode", "HVM / standalone qubes"),
    ("admin.vm.property.Set", "+kernel", "qubes using their own kernel"),
    ("admin.vm.property.Set", "+provides_network", "sys-net, sys-firewall, VPN qubes"),
    ("admin.vm.property.Set", "+autostart", "qubes started at boot"),
    ("admin.vm.property.Set", "+template_for_dispvms", "disposable templates"),
    ("admin.vm.feature.Set", "+whonix-gw", "sys-whonix"),
    ("admin.vm.feature.Set", "+whonix-ws", "Whonix workstations"),
    ("admin.vm.feature.Set", "+internal", "internal qubes"),
    ("admin.vm.feature.Set", "+net.fake-ip", "qubes with a fake IP"),
    ("admin.vm.tag.Set", "+anon-gateway", "sys-whonix tag"),
    ("admin.vm.tag.Set", "+work", "ordinary user tag"),
]
PRIVILEGED_TAGS = [
    ("admin.vm.tag.Set", "+backup-restore-mgmt", "grants Create/List"),
    ("admin.vm.tag.Set", "+backup-restore-storage", "grants qubes.RestoreById"),
    ("admin.vm.tag.Set", "+backup-restore-in-progress", "target of the rules"),
]


def load(rev):
    tmp = pathlib.Path(tempfile.mkdtemp())
    text = subprocess.run(["git", "-C", REPO, "show", f"{rev}:{POLICY}"],
                          check=True, capture_output=True, text=True).stdout
    (tmp / "85-admin-backup-restore.policy").write_text(text)
    return parser.FilePolicy(policy_path=tmp)


def verdict(policy, service, arg):
    req = parser.Request(service, arg, "disp-backup-restore", "restored",
                         system_info=SYSTEM_INFO)
    try:
        res = policy.evaluate(req)
    except parser.AccessDenied:
        return "deny"
    return "allow" if isinstance(res, parser.AllowResolution) else type(res).__name__


before_rev, after_rev = sys.argv[1], sys.argv[2]
pols = {before_rev: load(before_rev), after_rev: load(after_rev)}
print(f"source=disp-backup-restore (tag backup-restore-mgmt), "
      f"target=restored (tag backup-restore-in-progress)")
print(f"{'call':54} {before_rev:>8} {after_rev:>8}  needed for")
legit_ok = {before_rev: True, after_rev: True}
for service, arg, why in LEGIT:
    v = {r: verdict(p, service, arg) for r, p in pols.items()}
    for r in v:
        legit_ok[r] &= v[r] == "allow"
    print(f"{service + ' ' + arg:54} {v[before_rev]:>8} {v[after_rev]:>8}  {why}")
print("privileged tags (policy verdict; qubesd decides at the Admin API):")
for service, arg, why in PRIVILEGED_TAGS:
    v = {r: verdict(p, service, arg) for r, p in pols.items()}
    print(f"{service + ' ' + arg:54} {v[before_rev]:>8} {v[after_rev]:>8}  {why}")
for r in (before_rev, after_rev):
    print(f"CHECK legitimate restore calls allowed by policy at {r}: "
          f"{'PASS' if legit_ok[r] else 'FAIL'}")

