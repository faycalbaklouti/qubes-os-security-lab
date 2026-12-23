import sys, subprocess

def run_tree(rel):
    qrexec_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-qrexec"
    sys.path.insert(0, qrexec_path)
    from qrexec.policy import parser

    domains = {
        "dom0": {"name": "dom0", "uuid": "00000000-0000-0000-0000-000000000000", "type": "AdminVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": None, "internal": False},
        "work": {"name": "work", "uuid": "11111111-1111-1111-1111-111111111111", "type": "AppVM", "tags": [], "default_dispvm": "default-dvm", "template_for_dispvms": False, "guivm": "sys-gui", "internal": False},
        "vault": {"name": "vault", "uuid": "22222222-2222-2222-2222-222222222222", "type": "AppVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "internal": False},
        "sandbox": {"name": "sandbox", "uuid": "33333333-3333-3333-3333-333333333333", "type": "AppVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "internal": False},
        "default-dvm": {"name": "default-dvm", "uuid": "44444444-4444-4444-4444-444444444444", "type": "AppVM", "tags": [], "default_dispvm": "default-dvm", "template_for_dispvms": True, "guivm": "dom0", "internal": False},
        "sys-gui": {"name": "sys-gui", "uuid": "55555555-5555-5555-5555-555555555555", "type": "AppVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": None, "internal": False},
    }
    for d in list(domains.values()):
        domains["uuid:" + d["uuid"]] = d
    system_info = {"domains": domains}

    p1 = parser.StringPolicy(policy={'__main__': (
        "qubes.Filecopy * work @dispvm:default-dvm deny\n"
        "qubes.Filecopy * @anyvm @anyvm ask\n"
    )})
    r1 = p1.evaluate(parser.Request("qubes.Filecopy", "+", "work", "@default", system_info=system_info))
    a1 = r1.handle_user_response(True, "@dispvm:default-dvm")
    print(f"SUB1a (@dispvm:default-dvm deny): in_targets={'@dispvm:default-dvm' in r1.targets_for_ask} -> handle_user_response -> {type(a1).__name__}(target={a1.target!r})")

    p1b = parser.StringPolicy(policy={'__main__': (
        "svc.Test * work @adminvm deny\n"
        "svc.Test * work * ask\n"
    )})
    r1b = p1b.evaluate(parser.Request("svc.Test", "+", "work", "@default", system_info=system_info))
    a1b = r1b.handle_user_response(True, "dom0")
    print(f"SUB1b (@adminvm deny vs * ask): dom0_in_targets={'dom0' in r1b.targets_for_ask} -> handle_user_response -> {type(a1b).__name__}(target={a1b.target!r})")

    p1c = parser.StringPolicy(policy={'__main__': (
        "svc.Test * work dom0 deny\n"
        "svc.Test * work @adminvm ask\n"
        "svc.Test * work @anyvm ask\n"
    )})
    r1c = p1c.evaluate(parser.Request("svc.Test", "+", "work", "@default", system_info=system_info))
    a1c = r1c.handle_user_response(True, "dom0")
    print(f"SUB1c (dom0 deny vs @adminvm ask): dom0_in_targets={'dom0' in r1c.targets_for_ask} -> handle_user_response -> {type(a1c).__name__}(target={a1c.target!r})")

    p2 = parser.StringPolicy(policy={'__main__': (
        "svc.Test * work @dispvm:deleted-dvm deny\n"
        "svc.Test * work @anyvm ask\n"
    )})
    try:
        p2.evaluate(parser.Request("svc.Test", "+", "work", "@default", system_info=system_info))
        print("SUB2 (deleted @dispvm): NO ERROR")
    except Exception as e:
        print(f"SUB2 (deleted @dispvm): RAISED {type(e).__name__}: {e}")

    p3a = parser.StringPolicy(policy={'__main__': (
        "svc.Test * work vault allow user=nobody autostart=no\n"
        "svc.Test * work @anyvm ask\n"
    )})
    r3a = p3a.evaluate(parser.Request("svc.Test", "+", "work", "@default", system_info=system_info))
    a3a = r3a.handle_user_response(True, "vault")
    print(f"SUB3a (user=nobody autostart=no loss): vault_in_targets={'vault' in r3a.targets_for_ask} -> AllowResolution(target={a3a.target!r}, user={a3a.user!r}, autostart={a3a.autostart!r})")

    p3b = parser.StringPolicy(policy={'__main__': (
        "svc.Test * work vault allow target=sandbox\n"
        "svc.Test * work @anyvm ask\n"
    )})
    r3b = p3b.evaluate(parser.Request("svc.Test", "+", "work", "@default", system_info=system_info))
    a3b = r3b.handle_user_response(True, "vault")
    print(f"SUB3b (target=sandbox redirect loss): vault_in_targets={'vault' in r3b.targets_for_ask} -> AllowResolution(target={a3b.target!r})")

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
