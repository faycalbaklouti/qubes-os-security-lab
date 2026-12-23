import sys, subprocess
from pathlib import Path

def run_tree(rel):
    qrexec_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-qrexec"
    policy_path = Path(f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin/qubes-rpc-policy/90-default.policy")
    sys.path.insert(0, qrexec_path)
    from qrexec.policy import parser
    from qrexec.exc import AccessDenied

    raw_policy = policy_path.read_text()
    extracted = [
        line for line in raw_policy.splitlines()
        if line.startswith("qubes.Notifications") or line.startswith("qubes.UpdatesProxy")
    ]
    print("Shipped 90-default.policy lines:")
    for l in extracted:
        print(" ", l)

    policy = parser.StringPolicy(policy={'__main__': "\n".join(extracted)})
    domains = {
        "dom0": {"name": "dom0", "uuid": "00000000-0000-0000-0000-000000000000", "type": "AdminVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": None, "internal": False},
        "work": {"name": "work", "uuid": "11111111-1111-1111-1111-111111111111", "type": "AppVM", "tags": [], "default_dispvm": "default-dvm", "template_for_dispvms": False, "guivm": "dom0", "internal": False},
        "vault": {"name": "vault", "uuid": "22222222-2222-2222-2222-222222222222", "type": "AppVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "internal": False},
        "disp-preload": {"name": "disp-preload", "uuid": "33333333-3333-3333-3333-333333333333", "type": "DispVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "internal": True},
        "anon-whonix": {"name": "anon-whonix", "uuid": "44444444-4444-4444-4444-444444444444", "type": "AppVM", "tags": ["anon-vm"], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "internal": False},
        "fedora-44": {"name": "fedora-44", "uuid": "55555555-5555-5555-5555-555555555555", "type": "TemplateVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "internal": False},
        "sys-net": {"name": "sys-net", "uuid": "66666666-6666-6666-6666-666666666666", "type": "AppVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "internal": False},
        "sys-whonix": {"name": "sys-whonix", "uuid": "77777777-7777-7777-7777-777777777777", "type": "AppVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "internal": False},
    }
    for d in list(domains.values()):
        domains["uuid:" + d["uuid"]] = d
    system_info = {"domains": domains}

    probes = [
        ("work", "qubes.Notifications", "no-such-qube-xyz"),
        ("work", "qubes.Notifications", "uuid:99999999-9999-9999-9999-999999999999"),
        ("work", "qubes.Notifications", "vault"),
        ("work", "qubes.Notifications", "uuid:22222222-2222-2222-2222-222222222222"),
        ("work", "qubes.Notifications", "disp-preload"),
        ("anon-whonix", "qubes.Notifications", "no-such-qube-xyz"),
        ("anon-whonix", "qubes.Notifications", "vault"),
        ("fedora-44", "qubes.UpdatesProxy", "no-such-qube-xyz"),
        ("fedora-44", "qubes.UpdatesProxy", "vault"),
    ]
    for src, svc, tgt in probes:
        req = parser.Request(svc, "+", src, tgt, system_info=system_info)
        try:
            res = policy.evaluate(req)
            print(f"  {src:12s} {svc:20s} tgt={tgt:42s} -> normalized={str(req.target):14s} -> ALLOW(target={res.target}, notify={res.notify})")
        except AccessDenied as e:
            print(f"  {src:12s} {svc:20s} tgt={tgt:42s} -> normalized={str(req.target):14s} -> DENY(notify={e.notify}, msg={e})")

if __name__ == "__main__":
    if len(sys.argv) == 2:
        run_tree(sys.argv[1])
    else:
        for rel in ("r44", "r43"):
            print(f"\n================ TREE: {rel} ================")
            r = subprocess.run([sys.executable, __file__, rel], capture_output=True, text=True)
            print(r.stdout, end="")
            if r.stderr:
                print("STDERR:", r.stderr, end="")
