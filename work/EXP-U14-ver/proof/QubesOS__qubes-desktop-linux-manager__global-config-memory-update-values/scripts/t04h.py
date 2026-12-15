#!/usr/bin/python3
"""No-GUI check of the installed QMemManHelper on a COPY of the real qmemman.conf
(lane EXP-U14-ver). Evidence tier: real installed class in a harness, not the GUI.

usage: t04h.py <copy-of-qmemman.conf>
"""
import configparser
import sys

from qubes_config.global_config.basics_handler import QMemManHelper

path = sys.argv[1]
QMemManHelper.QMEMMAN_CONFIG_PATH = path
helper = QMemManHelper()


def show(label):
    with open(path, encoding="utf-8") as fh:
        lines = [ln.rstrip("\n") for ln in fh if ln.strip()]
    print(f"  {label}: last lines of the copy: {lines[-4:]}")
    cp = configparser.ConfigParser()
    try:
        cp.read(path)
        print("      configparser: parses OK", dict(cp["global"]) if cp.has_section("global") else {})
    except configparser.Error as ex:
        print(f"      configparser: {type(ex).__name__}: {str(ex).splitlines()[0]}")


show("before")
try:
    print("  get_values() ->", helper.get_values())
except Exception as ex:  # pylint: disable=broad-except
    print(f"  get_values() raised {type(ex).__name__}: {ex}")
try:
    helper.save_values({"vm-min-mem": 250, "dom0-mem-boost": 400})
    print("  save_values({'vm-min-mem': 250, 'dom0-mem-boost': 400}) returned")
except Exception as ex:  # pylint: disable=broad-except
    print(f"  save_values() raised {type(ex).__name__}: {ex}")
show("after save_values")
