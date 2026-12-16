#!/usr/bin/python3
"""Summarize the qubes-air scenarios of a policy-matrix JSON file.

The input is the output of the policy matrix tool: a list of scenarios, each
with the qubes it looked at ("focus_sources") and, per qrexec service, the
calls from those qubes that the policy did not deny ("non_deny"). The input
also lists the other qubes of the test machine, so it is not published; this
script prints only service names and the kinds of decision.
"""
import json
import sys


def main(path):
    with open(path) as f:
        scenarios = json.load(f)
    for scenario in scenarios:
        name = scenario["scenario"]
        if not name.startswith("qubes_air"):
            continue
        non_deny = scenario["non_deny"]
        print(f"== {name}")
        print("qubes looked at: " + ", ".join(scenario["focus_sources"]))
        api = sorted(s for s in non_deny if s.startswith(("admin.", "policy.")))
        print("admin.* or policy.* calls not denied: " + (", ".join(api) if api else "none"))
        for service in sorted(s for s in non_deny if s.startswith("qubesair.")):
            kinds = sorted({kind.split("->")[0] for kind in non_deny[service]})
            print(f"  {service}: {', '.join(kinds)}")
        print()


if __name__ == "__main__":
    main(sys.argv[1])
