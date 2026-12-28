#!/usr/bin/python3
"""Resolve a qvc.Webcam call with qrexec's own policy parser, with and without
the rule that dom0 writes into /run/qubes/policy.d during an attach.

usage: policy-order-check.py QREXEC_CHECKOUT 90-default-video-companion.policy
Real: qrexec.policy.parser.FilePolicy, which sorts the files of all policy
directories by name. Faked: the two qubes (a receiver and a sender).
"""
import pathlib
import sys
import tempfile
from types import MappingProxyType

sys.path.insert(0, sys.argv[1])
from qrexec.policy import parser  # noqa: E402  pylint: disable=wrong-import-position

DEFAULT_POLICY = pathlib.Path(sys.argv[2]).read_text(encoding="ascii")
RECEIVER_UUID = "11111111-1111-1111-1111-111111111111"
SENDER_UUID = "22222222-2222-2222-2222-222222222222"


def system_info():
    domains = {}
    for name, uuid, kind in (
        ("dom0", "00000000-0000-0000-0000-000000000000", "AdminVM"),
        ("work", RECEIVER_UUID, "AppVM"),
        ("sys-usb", SENDER_UUID, "AppVM"),
    ):
        entry = MappingProxyType({
            "name": name, "uuid": uuid, "type": kind, "tags": (),
            "default_dispvm": None, "template_for_dispvms": False,
            "power_state": "Running",
        })
        domains[name] = domains["uuid:" + uuid] = entry
    return MappingProxyType({"domains": MappingProxyType(domains)})


def resolve(runtime_files, etc_files):
    with tempfile.TemporaryDirectory() as tmp:
        run_dir, etc_dir = pathlib.Path(tmp, "run"), pathlib.Path(tmp, "etc")
        run_dir.mkdir()
        etc_dir.mkdir()
        for directory, files in ((run_dir, runtime_files), (etc_dir, etc_files)):
            for name, text in files.items():
                (directory / name).write_text(text, encoding="ascii")
        policy = parser.FilePolicy(policy_path=[run_dir, etc_dir])
        request = parser.Request(
            "qvc.Webcam", "+dev-video0", "work", "sys-usb",
            system_info=system_info(),
        )
        try:
            return type(policy.evaluate(request)).__name__
        except parser.AccessDenied as err:
            return "AccessDenied (%s)" % str(err).rsplit("/", 1)[-1]


default = {"90-default-video-companion.policy": DEFAULT_POLICY}
rule = {"10-qvc-example.policy": "qvc.Webcam +dev-video0 uuid:%s uuid:%s allow\n"
        % (RECEIVER_UUID, SENDER_UUID)}
user_deny = {"30-user.policy": "qvc.Webcam * work sys-usb deny\n"}
print("default policy only:             ", resolve({}, default))
print("rule file + default policy:      ", resolve(rule, default))
print("user deny + default policy:      ", resolve({}, {**user_deny, **default}))
print("rule file + user deny + default: ", resolve(rule, {**user_deny, **default}))
