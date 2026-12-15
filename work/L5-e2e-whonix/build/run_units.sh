#!/bin/bash
set -u
cd /l5/build

# 1. whonix-firewall#22
{
  echo "$ head_sha=ce33b36f30ed5fabb7cab658104e68d33573d8d4"
  echo "$ bash -n trees/head/whonix-firewall/usr/bin/whonix-workstation-firewall && echo syntax-ok"
  bash -n trees/head/whonix-firewall/usr/bin/whonix-workstation-firewall && echo syntax-ok
  echo "$ cd trees/head/whonix-firewall && CI=true GITHUB_ACTIONS=true DRONE=true bash tests/test_firewall_dry_run.sh && CI=true GITHUB_ACTIONS=true DRONE=true bash tests/test_reloadfirewall_errexit.sh"
  (cd trees/head/whonix-firewall && CI=true GITHUB_ACTIONS=true DRONE=true bash tests/test_firewall_dry_run.sh && CI=true GITHUB_ACTIONS=true DRONE=true bash tests/test_reloadfirewall_errexit.sh)
} > /l5/logs/unit_whonix-firewall.log 2>&1

# 4. privleap#12
{
  echo "$ head_sha=643255e82a77467a41b7dd6b390fceb066862595"
  python3 - << "PY"
import importlib.util, os, tempfile

def load_pl(path):
    spec = importlib.util.spec_from_file_location("plmod", path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m

for tag in ("base", "head"):
    m = load_pl(f"trees/{tag}/privleap/usr/lib/python3/dist-packages/privleap/privleap.py")
    with tempfile.TemporaryDirectory() as td:
        c1 = os.path.join(td, "1.conf")
        open(c1, "w").write("[action:a1]\nCommand=/bin/true\nAuthorizedUsers=root\nStreamStdin=true\n\n[action:a2]\nCommand=/bin/cat\nAuthorizedUsers=root\n")
        obj = m.PrivleapCommon()
        err1 = obj.parse_config_file(c1)
        act_dict = getattr(obj, "action_dict", None) or getattr(obj, "actions", None) or obj.__dict__
        print(f"{tag} multi-section err={err1!r} parsed={act_dict}")
        c2 = os.path.join(td, "2.conf")
        open(c2, "w").write("[action:dup]\nCommand=/bin/cat\nAuthorizedUsers=root\nStreamStdin=false\nStreamStdin=true\n")
        obj2 = m.PrivleapCommon()
        err2 = obj2.parse_config_file(c2)
        print(f"{tag} duplicate-StreamStdin err={err2!r}")
PY
} > /l5/logs/unit_privleap.log 2>&1

# 5. tor-control-panel#7
{
  echo "$ head_sha=7d03d4939c58025b560c9d8c13d405c05b858ff0"
  echo "$ bash -n trees/head/tor-control-panel/usr/libexec/tor-control-panel/tcp-write-torrc && echo bash-n-ok"
  bash -n trees/head/tor-control-panel/usr/libexec/tor-control-panel/tcp-write-torrc && echo bash-n-ok
  python3 - << "PY"
import importlib.util
for tag in ("base", "head"):
    p = f"trees/{tag}/tor-control-panel/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py"
    spec = importlib.util.spec_from_file_location(f"tcpl_{tag}", p)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    cases = {
        "valid_obfs4": "ClientTransportPlugin obfs4 " + m.tcpl_bridge_transport_dict["obfs4"] + "\n",
        "valid_snowflake": "ClientTransportPlugin snowflake " + m.tcpl_bridge_transport_dict["snowflake"] + "\n",
        "short_plugin": "ClientTransportPlugin obfs4\n",
        "injected_exec": "ClientTransportPlugin snowflake exec /tmp/evil --arg\n",
    }
    for name, content in cases.items():
        r = m.tcpl_parse_torrc(content)
        err = r if isinstance(r, str) else "ACCEPTED"
        print(f"{tag} {name}: {err}")
PY
} > /l5/logs/unit_tor-control-panel.log 2>&1

# 9. qubes-core-admin-addon-whonix#32
{
  echo "$ head_sha=94a3dc3df92456281ad5876870fd11b782f996b9"
  cd trees/head/qubes-core-admin-addon-whonix
  PYTHONPATH=.:test-packages python3 -m unittest discover -v
} > /l5/logs/unit_qubes-core-admin-addon-whonix.log 2>&1
