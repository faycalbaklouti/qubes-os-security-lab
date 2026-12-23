import sys, os, asyncio, subprocess, tempfile

def run_tree(rel):
    qrexec_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-qrexec"
    sys.path.insert(0, qrexec_path)
    from qrexec.policy import parser
    from qrexec.tools import qrexec_policy_exec
    from qrexec.exc import AccessDenied

    remote_uuid = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
    domains = {
        "dom0": {"name": "dom0", "uuid": "00000000-0000-0000-0000-000000000000", "type": "AdminVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": None, "icon": "adminvm-black"},
        "relay-vm": {"name": "relay-vm", "uuid": "11111111-1111-1111-1111-111111111111", "type": "AppVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "icon": "appvm-blue"},
        "remote-vm": {"name": "remote-vm", "uuid": remote_uuid, "type": "RemoteVM", "relayvm": "relay-vm", "transport_rpc": "qubesair.SSHProxy", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "icon": "remotevm-orange"},
        "vault": {"name": "vault", "uuid": "22222222-2222-2222-2222-222222222222", "type": "AppVM", "tags": [], "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0", "icon": "appvm-black"},
    }
    for d in list(domains.values()):
        domains["uuid:" + d["uuid"]] = d
    system_info = {"domains": domains}

    pol_text = (
        "qubes.Gpg2 * remote-vm vault allow\n"
        "qubes.OpenInVM * remote-vm @anyvm ask\n"
        "qubes.Echo * remote-vm remote-vm allow\n"
    )
    policy = parser.StringPolicy(policy={"__main__": pol_text})

    req1 = parser.Request(
        "qubes.Gpg2", "+", "relay-vm", "vault",
        system_info=system_info,
        requested_source=f"uuid:{remote_uuid}",
        allow_resolution_type=parser.AllowResolution,
    )
    print(f"TEST1 Request.source={req1.source!r} relayvm={req1.relayvm!r} requested_source={req1.requested_source!r}")
    res1 = policy.evaluate(req1)
    out1 = asyncio.run(res1.execute())
    print(f"TEST1 AllowResolution.execute -> {out1!r}")

    req2 = parser.Request(
        "qubes.Echo", "+", "relay-vm", "remote-vm",
        system_info=system_info,
        requested_source=f"uuid:{remote_uuid}",
        allow_resolution_type=parser.AllowResolution,
    )
    try:
        res2 = policy.evaluate(req2)
        out2 = asyncio.run(res2.execute())
        print(f"TEST2 LOOPBACK BYPASS (source={req2.source!r} target={res2.target!r}): ALLOWED -> {out2!r}")
    except AccessDenied as e:
        print(f"TEST2 LOOPBACK BLOCKED: {e}")

    req2_ctrl = parser.Request(
        "qubes.Echo", "+", "relay-vm", "remote-vm",
        system_info=system_info,
        requested_source="remote-vm",
        allow_resolution_type=parser.AllowResolution,
    )
    try:
        res2c = policy.evaluate(req2_ctrl)
        out2c = asyncio.run(res2c.execute())
        print(f"TEST2 CONTROL (canonical name): ALLOWED -> {out2c!r}")
    except AccessDenied as e:
        print(f"TEST2 CONTROL (canonical name): BLOCKED as expected -> {e}")

    req3 = parser.Request(
        "qubes.OpenInVM", "+", "relay-vm", "@default",
        system_info=system_info,
        requested_source=f"uuid:{remote_uuid}",
        ask_resolution_type=qrexec_policy_exec.AgentAskResolution,
    )
    res3 = policy.evaluate(req3)
    icons = {name: domains[name]["icon"] for name in domains if not name.startswith("uuid:")}
    print(f"TEST3 ASK source={res3.request.source!r} in_icons={res3.request.source in icons} targets={sorted(res3.targets_for_ask)}")

    if rel == "r44":
        sg2_path = "<lanes>/qubeswave/trees/r44/qubes-app-linux-split-gpg2"
        sys.path.insert(0, sg2_path)
        import configparser
        import splitgpg2
        with tempfile.TemporaryDirectory() as td:
            cfg_dir = os.path.join(td, "qubes-split-gpg2")
            os.makedirs(cfg_dir, exist_ok=True)
            cfg_file = os.path.join(cfg_dir, "qubes-split-gpg2.conf")
            with open(cfg_file, "w") as f:
                f.write("[DEFAULT]\nauto_accept = yes\nallow_keygen = yes\n[client:remote-vm]\nauto_accept = no\nallow_keygen = no\n")
            os.environ["XDG_CONFIG_HOME"] = td
            c_name = splitgpg2.load_config_files("remote-vm")
            c_uuid = splitgpg2.load_config_files(f"uuid:{remote_uuid}")
            print(f"TEST4 split-gpg2('remote-vm'): auto_accept={c_name['auto_accept']!r} allow_keygen={c_name['allow_keygen']!r}")
            print(f"TEST4 split-gpg2('uuid:{remote_uuid}'): auto_accept={c_uuid['auto_accept']!r} allow_keygen={c_uuid['allow_keygen']!r}")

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
