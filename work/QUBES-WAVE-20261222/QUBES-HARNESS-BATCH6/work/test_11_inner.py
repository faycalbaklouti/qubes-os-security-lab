import os
import subprocess
import sys

WORK = os.path.dirname(os.path.abspath(__file__))

def run_case(rel, script_path, force_undetectable):
    subprocess.run(["ip", "netns", "del", "appvm-ns"], stderr=subprocess.DEVNULL)
    subprocess.run(["ip", "netns", "del", "vif99.0-nat"], stderr=subprocess.DEVNULL)
    subprocess.run(["ip", "link", "del", "vif99.0"], stderr=subprocess.DEVNULL)

    subprocess.check_call(["ip", "netns", "add", "appvm-ns"])
    subprocess.check_call([
        "ip", "link", "add", "vif99.0", "address", "fe:ff:ff:ff:ff:ff",
        "type", "veth", "peer", "name", "eth0", "address", "00:16:3e:5e:6c:00",
    ])
    subprocess.check_call(["ip", "link", "set", "eth0", "netns", "appvm-ns"])
    subprocess.check_call(["ip", "-n", "appvm-ns", "link", "set", "lo", "up"])
    subprocess.check_call(["ip", "-n", "appvm-ns", "link", "set", "eth0", "up"])
    subprocess.check_call(["ip", "-n", "appvm-ns", "addr", "add", "192.168.50.10/24", "dev", "eth0"])

    subprocess.check_call(["sysctl", "-qw", "net.ipv4.conf.default.rp_filter=0"])
    subprocess.check_call(["sysctl", "-qw", "net.ipv4.conf.all.rp_filter=0"])

    with open(script_path) as sf:
        script_txt = sf.read()
    if force_undetectable:
        script_txt = script_txt.replace("undetectable_netvm_ips=", "undetectable_netvm_ips=1", 1)
    tmp_script = os.path.join(WORK, f"_tmp_vif_nat_{rel}_{int(force_undetectable)}.sh")
    with open(tmp_script, "w") as tf:
        tf.write(script_txt)

    bash_cmd = (
        "set -e; command=online; vif=vif99.0; "
        "appvm_ip=192.168.50.10; appvm_gw_ip=192.168.50.1; "
        "netvm_ip=10.137.0.88; netvm_gw_ip=10.137.0.1; "
        "netvm_dns1_ip=10.139.1.1; netvm_dns2_ip=10.139.1.2; "
        f"source {tmp_script}"
    )
    subprocess.check_call(["/bin/bash", "-c", bash_cmd])
    os.unlink(tmp_script)
    subprocess.check_call(["ip", "link", "set", "dev", "vif99.0", "group", "2", "up"])
    for iface in ("all", "vif99.0", "vif99.0-p"):
        subprocess.check_call(["ip", "netns", "exec", "vif99.0-nat", "sh", "-c", f"echo 0 > /proc/sys/net/ipv4/conf/{iface}/rp_filter"])

    arp_ignore = subprocess.check_output(
        ["ip", "netns", "exec", "vif99.0-nat", "cat", "/proc/sys/net/ipv4/conf/vif99.0/arp_ignore"],
        text=True,
    ).strip()

    out = subprocess.check_output(
        ["ip", "netns", "exec", "appvm-ns", "python3", "-B", os.path.join(WORK, "test_11_probe.py")],
        text=True,
    ).strip()
    label = "undetectable_netvm_ips=1" if force_undetectable else "stock_default"
    print(f"[{rel}] ({label}, arp_ignore={arp_ignore}): {out}")

def main():
    rel = sys.argv[1]
    script_path = sys.argv[2]
    os.makedirs("/run/netns", exist_ok=True)
    subprocess.check_call(["mount", "-t", "tmpfs", "tmpfs", "/run/netns"])
    subprocess.check_call(["ip", "link", "set", "lo", "up"])
    run_case(rel, script_path, False)
    run_case(rel, script_path, True)

if __name__ == "__main__":
    main()
