#!/usr/bin/env python3
"""End-to-end probe for reynir/qubes-mirage-ssh-agent#20 from client qube."""
import os
import struct
import subprocess
import sys
import tempfile

target_vm = sys.argv[1]
sock_path = "/var/run/mirage-ssh-agent/qrexec.sock"

def run(cmd, env=None, timeout=10):
    p = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=timeout)
    return p.returncode, (p.stdout + p.stderr).strip()

env = os.environ.copy()
env["SSH_AUTH_SOCK"] = sock_path

with tempfile.TemporaryDirectory() as td:
    keyfile = os.path.join(td, "id_ed25519")
    subprocess.check_call(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-C", "e2e-l6-key", "-f", keyfile])

    rc_list0, out_list0 = run(["ssh-add", "-l"], env=env)
    print(f"1_initial_ssh_add_l: rc={rc_list0} out={out_list0!r}")

    rc_add, out_add = run(["ssh-add", keyfile], env=env)
    print(f"2_ssh_add_ed25519: rc={rc_add} out={out_add!r}")

    rc_list1, out_list1 = run(["ssh-add", "-l"], env=env)
    print(f"3_after_add_ssh_add_l: rc={rc_list1} out={out_list1!r}")

    msgfile = os.path.join(td, "msg.txt")
    with open(msgfile, "w") as f:
        f.write("qubes-mirage-ssh-agent-e2e-proof\n")
    rc_sign, out_sign = run(["ssh-keygen", "-Y", "sign", "-f", keyfile + ".pub", "-n", "file", msgfile], env=env)
    print(f"4_ssh_keygen_sign_via_agent: rc={rc_sign} out={out_sign!r}")
    if rc_sign == 0 and os.path.exists(msgfile + ".sig"):
        allowed = os.path.join(td, "allowed_signers")
        pub = open(keyfile + ".pub").read().strip()
        with open(allowed, "w") as f:
            f.write(f"tester {pub}\n")
        p = subprocess.run(
            ["ssh-keygen", "-Y", "verify", "-f", allowed, "-I", "tester", "-n", "file", "-s", msgfile + ".sig"],
            input=open(msgfile).read(), text=True, capture_output=True
        )
        print(f"5_ssh_keygen_verify_sig: rc={p.returncode} out={(p.stdout+p.stderr).strip()!r}")

    # Probe oversized SSH-agent frame (> 256 KiB: header 0x10000000 = 256 MiB)
    p_big = subprocess.Popen(
        ["/usr/bin/qrexec-client-vm", target_vm, "qubes.SshAgent"],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE
    )
    try:
        out_b, err_b = p_big.communicate(input=struct.pack("!I", 256 * 1024 * 1024) + b"\x0b" * 4096, timeout=8)
        print(f"6_oversized_256MiB_frame: rc={p_big.returncode} stdout_len={len(out_b)}")
    except subprocess.TimeoutExpired:
        p_big.kill()
        print("6_oversized_256MiB_frame: TIMEOUT")

    # Verify agent survived and still holds our key!
    rc_list2, out_list2 = run(["ssh-add", "-l"], env=env)
    print(f"7_post_oversize_ssh_add_l: rc={rc_list2} out={out_list2!r}")
