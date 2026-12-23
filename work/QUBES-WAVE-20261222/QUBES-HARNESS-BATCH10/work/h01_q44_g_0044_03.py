#!/usr/bin/env python3
import sys
import pathlib

TREES = {
    "r44": "<lanes>/qubeswave/trees/r44/qubes-core-qrexec",
    "r43": "<lanes>/qubeswave/trees/r43/qubes-core-qrexec",
}

def make_system_info():
    dom0_info = {
        "icon": "adminvm-black",
        "template_for_dispvms": False,
        "guivm": None,
        "default_dispvm": None,
        "type": "AdminVM",
        "tags": ["dom0-tag", "audiovm-dom0"],
        "uuid": "00000000-0000-0000-0000-000000000000",
        "power_state": "Running",
    }
    work_info = {
        "icon": "appvm-green",
        "template_for_dispvms": False,
        "guivm": "dom0",
        "default_dispvm": None,
        "type": "AppVM",
        "tags": ["work-tag"],
        "uuid": "11111111-1111-1111-1111-111111111111",
        "power_state": "Running",
    }
    return {
        "domains": {
            "dom0": dom0_info,
            "uuid:00000000-0000-0000-0000-000000000000": dom0_info,
            "work": work_info,
            "uuid:11111111-1111-1111-1111-111111111111": work_info,
        }
    }

def run_tree(tag, path):
    print(f"================ TREE: {tag} ({path}) ================")
    for mod in list(sys.modules):
        if mod == "qrexec" or mod.startswith("qrexec."):
            del sys.modules[mod]
    sys.path.insert(0, path)
    try:
        from qrexec.policy import parser
        from qrexec.exc import AccessDenied

        sysinfo = make_system_info()
        type_tok = parser.TypeVM("@type:AdminVM")
        tag_tok = parser.TagVM("@tag:dom0-tag")
        admin_tok = parser.AdminVM("@adminvm")

        for alias in ("dom0", "uuid:00000000-0000-0000-0000-000000000000", "@adminvm"):
            m_type = type_tok.match(alias, system_info=sysinfo)
            m_tag = tag_tok.match(alias, system_info=sysinfo)
            m_adm = admin_tok.match(alias, system_info=sysinfo)
            print(f"DIRECT_MATCH alias={alias!r:43s} | TypeVM={m_type} | TagVM={m_tag} | AdminVM={m_adm}")

        pol_type = parser.StringPolicy(policy="""
test.Svc * work @type:AdminVM deny
test.Svc * work * allow
""")
        pol_tag = parser.StringPolicy(policy="""
test.Svc * work @tag:dom0-tag deny
test.Svc * work * allow
""")
        pol_pos = parser.StringPolicy(policy="""
test.Svc * work @type:AdminVM allow
""")
        for pname, pol in [("TYPE_DENY_THEN_ALLOW", pol_type), ("TAG_DENY_THEN_ALLOW", pol_tag), ("TYPE_ALLOW_ONLY", pol_pos)]:
            for alias in ("dom0", "uuid:00000000-0000-0000-0000-000000000000", "@adminvm"):
                req = parser.Request("test.Svc", "+", "work", alias, system_info=sysinfo)
                try:
                    res = pol.evaluate(req)
                    print(f"{pname:20s} req_target={alias!r:43s} -> {type(res).__name__}(target={res.target!r})")
                except AccessDenied as e:
                    print(f"{pname:20s} req_target={alias!r:43s} -> AccessDenied({e})")

        shipped_hits = []
        for pfile in pathlib.Path(path).rglob("*.policy*"):
            txt = pfile.read_text(errors="replace")
            for ln, line in enumerate(txt.splitlines(), 1):
                if "@type:AdminVM" in line:
                    shipped_hits.append(f"{pfile.relative_to(path)}:{ln}: {line.strip()}")
        print(f"SHIPPED_POLICY_TYPE_ADMINVM_HITS: {len(shipped_hits)} {shipped_hits}")
    finally:
        sys.path.pop(0)

if __name__ == "__main__":
    for tag, p in TREES.items():
        run_tree(tag, p)
