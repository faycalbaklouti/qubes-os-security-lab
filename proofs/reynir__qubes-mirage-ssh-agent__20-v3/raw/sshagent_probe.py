#!/usr/bin/env python3
import os
import struct
import subprocess
import sys
import tempfile

target_vm = sys.argv[1]
env = dict(os.environ, SSH_AUTH_SOCK="/var/run/mirage-ssh-agent/qrexec.sock")


def run(cmd, **kw):
    p = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=20, **kw)
    return p.returncode, (p.stdout + p.stderr).strip()


def identities_with_argument(arg):
    p = subprocess.run(
        ["/usr/bin/qrexec-client-vm", target_vm, "qubes.SshAgent+" + arg],
        input=struct.pack("!IB", 1, 11), capture_output=True, timeout=20)
    reply = p.stdout
    if len(reply) >= 9 and reply[4] == 12:
        return p.returncode, "IDENTITIES_ANSWER keys=%d" % struct.unpack("!I", reply[5:9])[0]
    return p.returncode, "reply=%r" % reply[:16]


with tempfile.TemporaryDirectory() as td:
    ed, rsa = os.path.join(td, "id_ed25519"), os.path.join(td, "id_rsa")
    subprocess.check_call(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-C", "e2e-ed25519", "-f", ed])
    subprocess.check_call(["ssh-keygen", "-q", "-t", "rsa", "-b", "2048", "-N", "", "-C", "e2e-rsa", "-f", rsa])

    print("1_initial_ssh_add_l: rc=%d out=%r" % run(["ssh-add", "-l"]))
    print("2a_ssh_add_ed25519: rc=%d out=%r" % run(["ssh-add", ed]))
    print("2b_ssh_add_rsa2048: rc=%d out=%r" % run(["ssh-add", rsa]))
    os.unlink(ed)
    os.unlink(rsa)
    print("3_after_add_ssh_add_l: rc=%d out=%r" % run(["ssh-add", "-l"]))

    msg = os.path.join(td, "msg.txt")
    with open(msg, "w") as f:
        f.write("qubes-mirage-ssh-agent-e2e-proof\n")
    rc, out = run(["ssh-keygen", "-Y", "sign", "-U", "-f", ed + ".pub", "-n", "file", msg])
    print("4_ssh_keygen_sign_agent_only: rc=%d out=%r" % (rc, out))
    if rc == 0:
        allowed = os.path.join(td, "allowed_signers")
        with open(ed + ".pub") as pub, open(allowed, "w") as f:
            f.write("tester " + pub.read().strip() + "\n")
        with open(msg) as m:
            print("5_ssh_keygen_verify_sig: rc=%d out=%r" % run(
                ["ssh-keygen", "-Y", "verify", "-f", allowed, "-I", "tester", "-n", "file", "-s", msg + ".sig"],
                stdin=m))
    else:
        print("5_ssh_keygen_verify_sig: SKIPPED(sign failed)")

    print("6_list_with_argument_qubes.SshAgent+foo: rc=%d %s" % identities_with_argument("foo"))
    print("7_ssh_add_d_rsa: rc=%d out=%r" % run(["ssh-add", "-d", rsa + ".pub"]))
    print("8_final_ssh_add_l: rc=%d out=%r" % run(["ssh-add", "-l"]))
