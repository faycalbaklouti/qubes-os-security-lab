#!/usr/bin/python3
import copy
import json
import os
import pathlib
import shutil
import sys
import tempfile

from qrexec import utils
from qrexec.exc import AccessDenied
from qrexec.policy import parser

EXCLUDE_PREFIXES = ("10-lab", "29-e2e", "30-qrx", "30-qubesctl")


class JAsk(parser.AskResolution):
    async def execute(self):
        pass


class JAllow(parser.AllowResolution):
    async def execute(self):
        pass


def main():
    extra_services = sys.argv[1:]
    tmp = pathlib.Path(tempfile.mkdtemp(prefix="u37pol"))
    used = []
    try:
        src = pathlib.Path("/etc/qubes/policy.d")
        for f in sorted(src.iterdir()):
            if f.name.startswith(EXCLUDE_PREFIXES):
                continue
            if f.is_dir():
                shutil.copytree(f, tmp / f.name)
            else:
                shutil.copy(f, tmp / f.name)
                used.append(f.name)
        policy = parser.FilePolicy(policy_path=[tmp])

        info = utils.get_system_info()
        dom = info["domains"]
        names = [n for n in dom if not n.startswith("uuid:")]

        if "sd-viewer" in dom:
            for name, internal, extra_tags in (
                ("disp-sim-sdv-active", None, ["disp-created-by-sd-app"]),
                ("disp-sim-sdv-preload", "1", []),
            ):
                if name in dom:
                    continue
                e = copy.deepcopy(dom["sd-viewer"])
                e["type"] = "DispVM"
                e["template"] = "sd-viewer"
                e["template_for_dispvms"] = False
                e["default_dispvm"] = None
                e["internal"] = internal
                e["uuid"] = "00000000-0000-0000-0000-00000000" + (
                    "3701" if internal is None else "3702"
                )
                e["name"] = name
                e["tags"] = list(e["tags"]) + extra_tags
                dom[name] = e
                dom["uuid:" + e["uuid"]] = e
                names.append(name)

        services = set(extra_services)
        for r in policy.rules:
            services.add(r.service if r.service else "*")
        for d in ("/etc/qubes-rpc",):
            if os.path.isdir(d):
                for n in os.listdir(d):
                    if n != "policy":
                        services.add(n)
        services.discard("*")

        def klass(n):
            return dom[n]["type"]

        sources = [n for n in names if klass(n) != "AdminVM"]
        targets = (
            ["@default", "dom0", "@dispvm"]
            + ["@dispvm:" + n for n in names if dom[n].get("template_for_dispvms")]
            + [n for n in names if klass(n) != "AdminVM"]
        )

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
                    except Exception as e:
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
                        tfa = sorted(str(x) for x in getattr(res, "targets_for_ask", []))
                        sd_tfa = [x for x in tfa if "sd-" in x or "disp-" in x]
                        key = "ask(def=%s,n=%d,sd=%s)" % (
                            res.default_target,
                            len(tfa),
                            ",".join(sd_tfa),
                        )
                    results.setdefault(service, {}).setdefault(key, []).append(
                        (source, target)
                    )

        out = {
            "policy_files": used,
            "qubes": {
                n: {
                    k: dom[n].get(k)
                    for k in (
                        "type",
                        "tags",
                        "template",
                        "default_dispvm",
                        "internal",
                        "template_for_dispvms",
                    )
                }
                for n in sorted(names)
            },
            "services_evaluated": sorted(services),
            "sources": sorted(sources),
            "targets": targets,
            "counts": counts,
            "non_deny": {
                s: {k: v for k, v in sorted(d.items())}
                for s, d in sorted(results.items())
            },
        }
        json.dump(out, sys.stdout, indent=1, sort_keys=True)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
