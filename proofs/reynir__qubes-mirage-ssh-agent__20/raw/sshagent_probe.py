#!/usr/bin/env python3
"""End-to-end probe for reynir/qubes-mirage-ssh-agent#20 from Qubes 4.3 client qube."""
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
    rsafile = os.path.join(td, "id_rsa")
    subprocess.check_call(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-C", "e2e-ed25519", "-f", keyfile])
    subprocess.check_call(["ssh-keygen", "-q", "-t", "rsa", "-b", "2048", "-N", "", "-C", "e2e-rsa", "-f", rsafile])

    rc0, out0 = run(["ssh-add", "-l"], env=env)
    print(f"1_initial_ssh_add_l: rc={rc0} out={out0!r}")

    rc_add1, out_add1 = run(["ssh-add", keyfile], env=env)
    print(f"2a_ssh_add_ed25519: rc={rc_add1} out={out_add1!r}")
    rc_add2, out_add2 = run(["ssh-add", rsafile], env=env)
    print(f"2b_ssh_add_rsa2048: rc={rc_add2} out={out_add2!r}")

    # Remove private keys from disk so signing MUST happen inside the Mirage unikernel!
    os.unlink(keyfile)
    os.unlink(rsafile)

    rc_list1, out_list1 = run(["ssh-add", "-l"], env=env)
    print(f"3_after_add_ssh_add_l: rc={rc_list1} out={out_list1!r}")

    msgfile = os.path.join(td, "msg.txt")
    with open(msgfile, "w") as f:
        f.write("qubes-mirage-ssh-agent-e2e-proof\n")
    # -U strictly forces ssh-agent signing
    rc_sign, out_sign = run(["ssh-keygen", "-Y", "sign", "-U", "-f", keyfile + ".pub", "-n", "file", msgfile], env=env)
    print(f"4_ssh_keygen_sign_agent_only: rc={rc_sign} out={out_sign!r}")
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
    else:
        print("5_ssh_keygen_verify_sig: SKIPPED(sign failed)")

    # Oversized SSH-agent frame (> 256 KiB: header 0x10000000 = 256 MiB) over qrexec
    p_big = subprocess.Popen(
        ["/usr/bin/qrexec-client-vm", target_vm, "qubes.SshAgent"],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE
    )
    try:
        out_b, _ = p_big.communicate(input=struct.pack("!I", 256 * 1024 * 1024) + b"\x0b" * 16384, timeout=8)
        print(f"6_oversized_256MiB_frame_q43: rc={p_big.returncode} stdout_len={len(out_b)}")
    except subprocess.TimeoutExpired:
        p_big.kill()
        print("6_oversized_256MiB_frame_q43: TIMEOUT")

    rc_list2, out_list2 = run(["ssh-add", "-l"], env=env)
    print(f"7_post_oversize_ssh_add_l: rc={rc_list2} out={out_list2!r}")

    rc_del, out_del = run(["ssh-add", "-d", rsafile + ".pub"], env=env)
    print(f"8_regression_ssh_add_d_rsa: rc={rc_del} out={out_del!r}")
