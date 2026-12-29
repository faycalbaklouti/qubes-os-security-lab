#!/usr/bin/env python3
import os
import shutil
import stat
import subprocess
import sys
import tempfile

WORKDIR = "./w18-3-split-converters"
SPLIT_SSH_SCRIPT = "./repos/qubes-app-linux-split-ssh/src/split-ssh"


def test_split_ssh_enroll_defects():
    tmp = tempfile.mkdtemp(prefix="test_enroll_", dir=WORKDIR)
    try:
        fake_home = os.path.join(tmp, "home")
        fake_bin = os.path.join(tmp, "bin")
        sock_dir = os.path.join(tmp, "run_split_ssh")
        os.makedirs(fake_home, mode=0o755)
        os.makedirs(fake_bin, mode=0o755)
        os.makedirs(sock_dir, mode=0o700)

        patched_script = os.path.join(tmp, "split-ssh-under-test")
        src_txt = open(SPLIT_SSH_SCRIPT, encoding="utf-8").read()
        src_txt = src_txt.replace('sock="/run/split-ssh/${agent}.sock"', f'sock="{sock_dir}/${{agent}}.sock"')
        with open(patched_script, "w", encoding="utf-8") as f:
            f.write(src_txt)
        os.chmod(patched_script, 0o755)

        ssh_add_log = os.path.join(tmp, "ssh_add.log")
        with open(os.path.join(fake_bin, "sudo"), "w", encoding="utf-8") as f:
            f.write(
                "#!/bin/sh\n"
                "agent_unit=\"$3\"\n"
                "agent_name=\"${agent_unit#*@}\"\n"
                "agent_name=\"${agent_name%.service}\"\n"
                f"python3 -c 'import socket,os,sys; s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1]); s.listen(1)' \"{sock_dir}/$agent_name.sock\"\n"
            )
        os.chmod(os.path.join(fake_bin, "sudo"), 0o755)

        with open(os.path.join(fake_bin, "ssh-add"), "w", encoding="utf-8") as f:
            f.write(f"#!/bin/sh\nprintf '%s\\n' \"$*\" >> {ssh_add_log!r}\n")
        os.chmod(os.path.join(fake_bin, "ssh-add"), 0o755)

        env = dict(os.environ, HOME=fake_home, PATH=fake_bin + ":" + os.environ.get("PATH", ""))

        r_missing_arg = subprocess.run(
            ["/bin/sh", patched_script, "enroll", "work"],
            capture_output=True, text=True, env=env,
        )
        print(f"[SSSH enroll missing-arg] rc={r_missing_arg.returncode} stderr={r_missing_arg.stderr.strip()!r}")
        assert r_missing_arg.returncode != 0 and "parameter not set" in r_missing_arg.stderr

        key_src = os.path.join(fake_home, "id_ed25519")
        subprocess.run(["ssh-keygen", "-t", "ed25519", "-N", "", "-f", key_src, "-q"], check=True)
        with open(key_src + ".ssh-add-option", "w", encoding="utf-8") as f:
            f.write("-c\n")

        old_umask = os.umask(0o022)
        try:
            r_ans_n = subprocess.run(
                ["/bin/sh", patched_script, "enroll", "work", key_src],
                input="n\n", capture_output=True, text=True, env=env,
            )
        finally:
            os.umask(old_umask)

        enrolled_dir = os.path.join(fake_home, ".ssh", "identities.d", "work")
        dir_mode = stat.S_IMODE(os.stat(enrolled_dir).st_mode)
        opt_copied = os.path.exists(os.path.join(enrolled_dir, "id_ed25519.ssh-add-option"))
        ssh_add_calls = open(ssh_add_log, encoding="utf-8").read().strip().splitlines()
        parent_ident_dir = os.path.join(fake_home, ".ssh", "identities.d")
        parent_mode = stat.S_IMODE(os.stat(parent_ident_dir).st_mode)
        print(
            f"[SSSH enroll defects] rc={r_ans_n.returncode} "
            f"parent_mode={oct(parent_mode)} dir_mode={oct(dir_mode)} "
            f"opt_copied={opt_copied} orig_still_present={os.path.exists(key_src)} ssh_add_calls={ssh_add_calls}"
        )
        assert r_ans_n.returncode == 0
        assert not opt_copied, "Expected .ssh-add-option to be omitted by enroll cp"
        assert all(not call.startswith("-c ") for call in ssh_add_calls)
        assert dir_mode == 0o755 and parent_mode == 0o755
        assert os.path.exists(key_src)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def main():
    env = dict(os.environ, DISPLAY="")
    suites = [
        os.path.join(WORKDIR, "test_split_gpg2_setkeydesc.py"),
        os.path.join(WORKDIR, "test_split_gpg1_and_ssh.py"),
        os.path.join(WORKDIR, "test_u2f_and_converters.py"),
    ]
    for sc in suites:
        print(f"=== Running {os.path.basename(sc)} ===")
        res = subprocess.run([sys.executable, sc], capture_output=True, text=True, timeout=30, env=env)
        sys.stdout.write(res.stdout)
        assert res.returncode == 0, f"{sc} failed ({res.returncode}): {res.stderr}"

    print("=== Running test_split_ssh_enroll_defects ===")
    test_split_ssh_enroll_defects()
    print("\nALL W18-3 VERIFICATION CHECKS PASSED (EXIT 0)")


if __name__ == "__main__":
    main()
