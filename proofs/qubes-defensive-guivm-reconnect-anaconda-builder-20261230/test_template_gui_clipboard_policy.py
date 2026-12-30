#!/usr/bin/python3
"""Renders qvm/template-gui.jinja for a GUI qube and asks the real qrexec
policy parser the clipboard paste questions that qubes-guid sends.

usage: PYTHONPATH=<qubes-core-qrexec> test_template_gui_clipboard_policy.py \
           <qubes-mgmt-salt-dom0-virtual-machines> <qubes-gui-daemon>
"""
import pathlib
import sys
import tempfile

import jinja2
import yaml

from qrexec.policy import parser

GUIVM = "sys-gui"

SYSTEM_INFO = {
    "domains": {
        name: {
            "tags": tags,
            "type": kind,
            "default_dispvm": "default-dvm",
            "template_for_dispvms": False,
            "power_state": "Running",
            "uuid": uuid,
        }
        for name, tags, kind, uuid in (
            ("dom0", [], "AdminVM", "00000000-0000-0000-0000-000000000000"),
            (GUIVM, [], "AppVM", "00000000-0000-0000-0000-000000000001"),
            ("work", ["guivm-" + GUIVM], "AppVM",
             "00000000-0000-0000-0000-000000000002"),
            ("default-dvm", [], "AppVM",
             "00000000-0000-0000-0000-000000000003"),
        )
    }
}


def rendered_gui_policy(salt_tree):
    env = jinja2.Environment(loader=jinja2.FileSystemLoader(salt_tree))
    env.globals["salt"] = {"pillar.get": lambda key, default=None: default}
    template = env.from_string(
        '{% from "qvm/template-gui.jinja" import gui_common %}'
        '{{ gui_common("' + GUIVM + '") }}'
    )
    states = yaml.safe_load(template.render())
    for entry in states[GUIVM + "-rpc"]["file.managed"]:
        if "contents" in entry:
            return entry["contents"]
    raise SystemExit("no policy contents in the rendered state")


def main():
    salt_tree, gui_daemon_tree = map(pathlib.Path, sys.argv[1:3])
    failures = 0

    with tempfile.TemporaryDirectory() as policy_dir:
        policy_dir = pathlib.Path(policy_dir)
        (policy_dir / ("50-gui-" + GUIVM + ".policy")).write_text(
            rendered_gui_policy(salt_tree)
        )
        (policy_dir / "90-default-gui-daemon.policy").write_text(
            (gui_daemon_tree / "common" / "90-default-gui-daemon.policy")
            .read_text()
        )
        policy = parser.FilePolicy(policy_path=policy_dir)

        def decision(argument):
            request = parser.Request(
                "qubes.ClipboardPaste", argument, GUIVM, "work",
                system_info=SYSTEM_INFO,
            )
            try:
                resolution = policy.evaluate(request)
            except Exception as err:  # pylint: disable=broad-except
                return type(err).__name__, None
            return type(resolution).__name__, resolution.rule.filepath.name

    for argument, expected in (
        ("+", ("AllowResolution", "50-gui-" + GUIVM + ".policy")),
        ("+text", ("AllowResolution", "50-gui-" + GUIVM + ".policy")),
        ("+image", ("AllowResolution", "50-gui-" + GUIVM + ".policy")),
        # the rules stay narrow: any other argument still reaches the default
        ("+other", ("AskResolution", "90-default-gui-daemon.policy")),
    ):
        got = decision(argument)
        verdict = "PASS" if got == expected else "FAIL"
        failures += got != expected
        print(
            "[%s] qubes.ClipboardPaste%s %s -> work: %s by %s"
            % (verdict, argument, GUIVM, got[0], got[1])
        )
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
