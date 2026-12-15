#!/usr/bin/env python3
import pathlib
import subprocess
import sys
import tarfile

DIR = pathlib.Path("/root/e2e/EXP-U12")
VM = "e2e-u12-vm"


def run(cmd, **kw):
    print("+", " ".join(cmd), flush=True)
    return subprocess.run(cmd, check=True, text=True, **kw)


def main():
    print("=== DOM0 HOST ENVIRONMENT (BARE-METAL QUBES OS 4.3.2) ===", flush=True)
    print("hostname:", subprocess.check_output(["hostname"], text=True).strip())
    print("boot_id:", pathlib.Path("/proc/sys/kernel/random/boot_id").read_text().strip())
    print("kernel:", subprocess.check_output(["uname", "-r"], text=True).strip())
    ksm = pathlib.Path("/sys/kernel/mm/ksm/run")
    print("ksm_run:", ksm.read_text().strip() if ksm.exists() else "absent (KSM disabled in dom0 kernel)")
    xl_info = subprocess.check_output(["xl", "info"], text=True)
    for line in xl_info.splitlines():
        if any(k in line for k in ("xen_version", "total_memory", "free_memory")):
            print(line)
    print("qubes-release:", pathlib.Path("/etc/qubes-release").read_text().strip(), flush=True)

    # Remove stale throwaway VM if any
    subprocess.run(["qvm-kill", VM], stderr=subprocess.DEVNULL)
    subprocess.run(["qvm-remove", "-f", VM], stderr=subprocess.DEVNULL)

    try:
        run(["qvm-create", "--template", "fedora-44-xfce", "--label", "red",
             "--property", "netvm=", "--property", "memory=1200", "--property", "maxmem=1200", VM])
        run(["qvm-start", VM])

        tar_path = DIR / "stage.tar"
        with tarfile.open(tar_path, "w") as tf:
            for item in (DIR / "stage").iterdir():
                tf.add(item, arcname=item.name)

        with open(tar_path, "rb") as f:
            subprocess.run(
                ["qvm-run", "--no-gui", "--pass-io", VM, "mkdir -p /tmp/u12-stage && tar -xf - -C /tmp/u12-stage"],
                stdin=f,
                check=True,
            )

        # Connect dom0 qubes-guid to the throwaway VM so its Xorg + Xfce WaitForSession starts
        xfce_pid = subprocess.check_output(["pgrep", "-n", "xfce4-session"], text=True).strip()
        env_bytes = pathlib.Path(f"/proc/{xfce_pid}/environ").read_bytes().split(b"\0")
        xauth = next(e.decode().split("=", 1)[1] for e in env_bytes if e.startswith(b"XAUTHORITY="))
        domid = subprocess.check_output(["xl", "domid", VM], text=True).strip()
        run(["su", "-", "user", "-c", f"DISPLAY=:0 XAUTHORITY={xauth} /usr/bin/qubes-guid -d {domid} -N {VM} -c 0xcc0000 -l 1"])

        # Run inside the real WaitForSession Xfce graphical session (identical to qubes.OpenInVM)
        p = subprocess.run(
            ["qvm-run", "--pass-io", "--service", VM, "qubes.VMShell+WaitForSession"],
            input="python3 /tmp/u12-stage/guest_live_tests.py\n",
            text=True,
            check=True,
        )
    finally:
        print("=== CLEANING UP THROWAWAY APPVM ===", flush=True)
        subprocess.run(["qvm-shutdown", "--wait", "--timeout", "30", VM], check=False)
        subprocess.run(["qvm-kill", VM], stderr=subprocess.DEVNULL)
        subprocess.run(["qvm-remove", "-f", VM], check=False)


if __name__ == "__main__":
    main()
