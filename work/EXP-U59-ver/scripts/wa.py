#!/usr/bin/python3
import json
import time

import run as r

TPL = "e2e-exp-u59-ver-gwt"
DROPIN_DIR = "/etc/systemd/system/qubes-network-uplink@.service.d"
DROPIN = f"{DROPIN_DIR}/50_whonix-firewall-fail-closed.conf"
DROPIN_BODY = "[Unit]\nAfter=whonix-firewall.service\nConditionPathExists=!/run/anon-firewall/failed.status\n"

UPLINK_STATE = r"""
printf 'uplink=%s since=%s\n' "$(systemctl show -p ActiveState -p SubState -p ConditionResult --value qubes-network-uplink@eth0 | paste -sd' ')" "$(systemctl show -p ActiveEnterTimestampMonotonic --value qubes-network-uplink@eth0)"
printf 'whonix-firewall=%s\n' "$(systemctl show -p ActiveState -p Result --value whonix-firewall | paste -sd' ')"
ip -br addr show eth0; ip -4 route | grep default || echo 'no default route'
ls /run/anon-firewall/ 2>&1
"""


def wait_sdwdate(limit):
    t0 = time.time()
    while time.time() - t0 < limit:
        if r.vm(r.GW, "test -e /run/sdwdate/first_success", timeout=30)[0] == 0:
            return round(time.time() - t0, 1)
        time.sleep(5)
    return None


r.wait_tor = wait_sdwdate


PKGS = "whonix-firewall qubes-whonix qubes-core-agent qubes-core-agent-networking"
UPGRADE = f"""
versions() {{ dpkg-query -W -f '${{Package}} ${{Version}}\\n' {PKGS}; }}
echo '--- before'; versions
export DEBIAN_FRONTEND=noninteractive
timeout 900 apt-get -q update 2>&1 | tail -15; echo apt_update_rc=${{PIPESTATUS[0]}}
echo '--- candidates'; apt-cache policy {PKGS} | grep -E '^[a-z]|Installed|Candidate'
timeout 900 apt-get -q -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold install --only-upgrade {PKGS} 2>&1 | tail -15; echo apt_install_rc=${{PIPESTATUS[0]}}
echo '--- after'; versions
"""


def build_template():
    r.log(f"workaround: cloning whonix-gateway-18 to {TPL}")
    rc, out, err = r.run(["qvm-clone", "whonix-gateway-18", TPL], timeout=1200)
    r.log(f"qvm-clone rc={rc} {out.strip()} {err.strip()}")
    if rc != 0:
        raise RuntimeError("qvm-clone failed")
    r.wait_qrexec(TPL)
    rc, out, err = r.vm(TPL, "bash -s", inp=UPGRADE, timeout=2000)
    (r.LOGS / "C-template-upgrade.txt").write_text(out + err)
    r.log("template upgrade: " + " | ".join(l for l in out.splitlines() if "_rc=" in l or l.startswith(("whonix", "qubes"))))
    r.shutdown(TPL)


def add_dropin():
    r.wait_qrexec(TPL)
    script = (f"mkdir -p {DROPIN_DIR} && printf '%s' '{DROPIN_BODY}' > {DROPIN} && systemctl daemon-reload && "
              f"cat {DROPIN} && sha256sum {DROPIN} && systemctl cat qubes-network-uplink@eth0.service")
    rc, out, err = r.vm(TPL, "bash -s", inp=script, timeout=120)
    (r.LOGS / "B-template-dropin.txt").write_text(out + err)
    r.log(f"drop-in written rc={rc}")
    r.shutdown(TPL)


def restart_check(tag):
    before = r.vm(r.GW, "bash -s", inp=UPLINK_STATE)[1]
    t0 = time.time()
    rc, out, err = r.vm(r.GW, "systemctl restart whonix-firewall; echo restart_rc=$?", timeout=300)
    took = round(time.time() - t0, 1)
    time.sleep(10)
    after = r.vm(r.GW, "bash -s", inp=UPLINK_STATE)[1]
    journal = r.vm(r.GW, "journalctl -b -o short-monotonic --no-pager -u qubes-network-uplink@eth0 -u whonix-firewall | tail -25")[1]
    tor = "".join(r.vm(r.WS, "curl -s --max-time 45 --socks5-hostname 10.152.152.10:9050 "
                       "https://check.torproject.org/api/ip", user="user", timeout=70)[1:])
    res = {"tag": tag, "before": before, "restart": out + err, "restart_s": took, "after": after,
           "journal": journal, "ws_tor_check_after": tor}
    (r.LOGS / f"{tag}.json").write_text(json.dumps(res, indent=1))
    r.log(f"{tag}: restart {took}s; after: {after.strip()[:300]}; tor: {tor.strip()[:120]}")


def main():
    r.log("=== workaround arms start ===")
    build_template()
    r.shutdown(r.WS)
    r.shutdown(r.GW)
    rc, out, err = r.run(["qvm-prefs", r.GW, "template", TPL])
    r.log(f"gateway template -> {TPL} rc={rc} {err.strip()}")
    r.wait_qrexec(r.GW)
    wrapper = (r.SCRIPTS / "gw-nft-wrapper.sh").read_text()
    rc, out, _ = r.vm(r.GW, "mkdir -p /usr/local/sbin && cat > /usr/local/sbin/nft && chmod 755 /usr/local/sbin/nft && "
                            "sha256sum /usr/local/sbin/nft", inp=wrapper)
    r.log(f"wrapper re-installed rc={rc} {out.strip()}")
    results = {"C1-upgraded-wfw-and-lockdown-fail": r.arm("C1-upgraded-wfw-and-lockdown-fail", "whonix", 180)}
    r.shutdown(r.WS)
    r.shutdown(r.GW)
    add_dropin()
    results["B0-dropin-normal-boot"] = r.arm("B0-dropin-normal-boot", "none", 300)
    restart_check("B0r-dropin-runtime-restart")
    results["B1-dropin-wfw-and-lockdown-fail"] = r.arm("B1-dropin-wfw-and-lockdown-fail", "whonix", 120)
    rc, out, _ = r.vm(r.GW, f"rm -f /usr/local/sbin/nft {r.FLAGS['whonix']} {r.FLAGS['all']} {r.BAD_CONF}; sync; "
                            "ls -la /usr/local/sbin/ /rw/config/ | grep -E 'nft|u59v' || echo WRAPPER_AND_FLAGS_REMOVED")
    r.log("gateway fault files: " + out.strip())
    (r.LOGS / "summary-workaround.json").write_text(json.dumps({k: {"counts": v["counts"], "other_in": v["other_in"],
                                                                    "tor_bootstrap_s": v["tor_bootstrap_s"]}
                                                                for k, v in results.items()}, indent=1))
    (r.LOGS / "DONE-workaround").write_text(r.stamp() + "\n")
    r.log("=== workaround arms done ===")


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        r.log(f"ERROR-workaround {type(e).__name__}: {e}")
        (r.LOGS / "ERROR-workaround").write_text(f"{r.stamp()} {type(e).__name__}: {e}\n")
        raise
