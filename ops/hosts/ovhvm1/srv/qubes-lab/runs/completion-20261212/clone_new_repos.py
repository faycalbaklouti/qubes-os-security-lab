
import subprocess, os, concurrent.futures as cf, time
names = ['openqa-tests-qubesos', 'qubes-python-pytest-asyncio', 'qubes-pytest', 'qubes-doc', 'linux-next', 'qubes-vhost-frontend', 'rust-vmm-xen', 'vhost', 'rust-vmm', 'qubes-continuous-integration', 'xen', 'qubes-vmm-xen-stubdom-legacy', 'qubes-lvm2', 'qubes-lorax', 'qubes-dnf', 'qubes-libdnf', 'qubes-libsolv', 'qubes-libcomps', 'qubes-librepo', 'qubes-python-daemon', 'qubes-python-lockfile', 'qubes-python-u2flib-host', 'qubes-python-quamash', 'qubes-python-xcffib', 'qubes-python-cffi', 'qubes-infrastructure-mirrors', 'tests-hw-setup', 'qubes-libwnck3', 'qubes-system76-firmware', 'qubes-dracut', 'qubes-gentoo', 'qubes-builder', 'qubes-g2g-report', 'qubes-openssh', 'qubes-template-configs', 'qubes-rpm', 'qubes-xorg-x11-drv-intel', 'qubes-xorg-x11-drv-amdgpu', 'qubes-windows-tools-cross', 'qubes-plymouth', 'qubes-builder-gentoo', 'qubes-gui-agent-wayland', 'qubes-tpm2-tss', 'qubes-builder-github', 'qubes-nautilus', 'qubes-zlib', 'qubes-efitools', 'qubes-alsa-utils', 'qubes-alsa-sof-firmware', 'qubes-alsa-lib', 'qubes-builder-windows', 'qubes-vmm-xen-win-pvdrivers-xeniface', 'qubes-xdotool', 'qubes-tpm2-tools', 'qubes-linux-repo-archlinux', 'qubes-vmm-xen-win-pvdrivers-xenbus']
def one(n):
    dst = ("/srv/qubes-lab/forks/" if n == "linux-next" else "/srv/qubes-lab/repos/") + n
    if os.path.exists(dst): return n, "exists", ""
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    args = ["git", "clone", "--quiet"] + (["--filter=blob:none"] if n == "linux-next" else []) + ["https://github.com/QubesOS/%s.git" % n, dst]
    p = subprocess.run(args, capture_output=True, text=True, timeout=5400)
    head = subprocess.run(["git", "-C", dst, "rev-parse", "--abbrev-ref", "origin/HEAD"], capture_output=True, text=True).stdout.strip() if p.returncode == 0 else ""
    return n, "ok" if p.returncode == 0 else "failed", head or p.stderr.strip()[-200:]
with cf.ThreadPoolExecutor(6) as ex, open("/srv/qubes-lab/runs/completion-20261212/clone-new-repos-20261217.tsv", "w") as out:
    for n, st, info in ex.map(one, names):
        out.write("%s\t%s\t%s\n" % (n, st, info)); out.flush()
print("CLONE-DONE", time.strftime("%H:%MZ", time.gmtime()))
