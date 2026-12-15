#!/usr/bin/python3
"""EXP-U7: evaluate the shipped qrexec policy for every (service, source, target).

Read-only: loads a copy of /etc/qubes/policy.d (lab-added files left out),
asks qubesd for system_info, adds two synthetic unnamed disposables (one of
them marked internal, like a waiting preloaded disposable) and prints every
combination that is not denied.
"""
import copy
import json
import os
import pathlib
import shutil
import sys
import tempfile

from qrexec import utils
from qrexec.policy import parser
from qrexec.exc import AccessDenied

EXCLUDE_PREFIXES = ("10-lab", "29-e2e", "30-qrx", "30-qubesctl")


class JAsk(parser.AskResolution):
    async def execute(self):
        pass


class JAllow(parser.AllowResolution):
    async def execute(self):
        pass


def main():
    extra_services = sys.argv[1:]
    tmp = pathlib.Path(tempfile.mkdtemp(prefix="u7pol"))
    try:
        src = pathlib.Path("/etc/qubes/policy.d")
        used = []
        for f in sorted(src.iterdir()):
            if f.name.startswith(EXCLUDE_PREFIXES):
                continue
            if f.is_dir():
                shutil.copytree(f, tmp / f.name)
            else:
                shutil.copy(f, tmp / f.name)
                used.append(f.name)
        policy = parser.FilePolicy(policy_path=[tmp])
    finally:
        pass
    info = utils.get_system_info()
    dom = info["domains"]
    names = [n for n in dom if not n.startswith("uuid:")]
    dvm = None
    for cand in ("default-dvm",):
        if cand in dom:
            dvm = cand
    # synthetic unnamed disposables (used + waiting preload)
    if dvm:
        for name, internal in (("disp1234", None), ("disp5678", "1")):
            if name in dom:
                continue
            e = copy.deepcopy(dom[dvm])
            e["type"] = "DispVM"
            e["template_for_dispvms"] = False
            e["default_dispvm"] = dvm
            e["internal"] = internal
            e["uuid"] = "00000000-0000-0000-0000-00000000%s" % name[4:]
            e["name"] = name
            e["tags"] = list(e["tags"]) + ["disp-created-by-untrusted"]
            dom[name] = e
            dom["uuid:" + e["uuid"]] = e
            names.append(name)

    services = set(extra_services)
    for r in policy.rules:
        services.add(r.service if r.service else "*")
    for d in ("/etc/qubes-rpc",):
        for n in os.listdir(d):
            if n != "policy":
                services.add(n)
    services.discard("*")

    def klass(n):
        return dom[n]["type"]

    # representative sources: every non-dom0 qube
    sources = [n for n in names if klass(n) != "AdminVM"]
    targets = ["@default", "dom0", "@dispvm"] + [
        "@dispvm:" + n for n in names if dom[n].get("template_for_dispvms")
    ] + [n for n in names if klass(n) != "AdminVM"]

    results = {}
    counts = {"allow": 0, "ask": 0, "deny": 0}
    for service in sorted(services):
        svc, _, arg = service.partition("+")
        for source in sources:
            for target in targets:
                if target == source:
                    continue
                try:
                    req = parser.Request(
                        svc,
                        "+" + arg,
                        source,
                        target,
                        system_info=info,
                        allow_resolution_type=JAllow,
                        ask_resolution_type=JAsk,
                    )
                    res = policy.evaluate(req)
                except AccessDenied:
                    counts["deny"] += 1
                    continue
                except Exception as e:  # pylint: disable=broad-except
                    counts["deny"] += 1
                    results.setdefault(service, {}).setdefault(
                        "error:" + type(e).__name__, []
                    ).append((source, target))
                    continue
                if isinstance(res, parser.AllowResolution):
                    counts["allow"] += 1
                    key = "allow->%s%s" % (
                        res.target,
                        (" user=" + res.user) if res.user else "",
                    )
                else:
                    counts["ask"] += 1
                    key = "ask"
                results.setdefault(service, {}).setdefault(key, []).append(
                    (source, target)
                )
    shutil.rmtree(tmp)
    out = {
        "policy_files": used,
        "qubes": {n: {k: dom[n].get(k) for k in ("type", "tags", "default_dispvm", "internal", "template_for_dispvms")} for n in names},
        "services_evaluated": sorted(services),
        "sources": sources,
        "targets": targets,
        "counts": counts,
        "non_deny": {
            s: {k: v for k, v in sorted(d.items())} for s, d in sorted(results.items())
        },
    }
    json.dump(out, sys.stdout, indent=0, sort_keys=True)


if __name__ == "__main__":
    main()
