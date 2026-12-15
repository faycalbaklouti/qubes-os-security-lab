#!/usr/bin/env python3
# C1 second review: freedomofpress/securedrop-workstation#2071
# Loads the real files/securedrop-submission-key.py at base and PR head with stubbed
# qubesadmin, and runs copy_pub_key_to_usb() against a fake qube whose run() executes
# the generated command line in a real /bin/sh, so the quoting is exercised for real.
import importlib.util, io, os, pathlib, subprocess, sys, types, contextlib, builtins

L = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/C1-review-fable")
R = L / "src/securedrop-workstation"
W = L / "work-sdw2071"; W.mkdir(exist_ok=True)
MEDIA = pathlib.Path(sys.argv[1])          # e.g. /media/c1-review-XXXX (created by the wrapper)

# --- stubs for dom0-only imports
def stub(name, **attrs):
    m = types.ModuleType(name); m.__dict__.update(attrs); sys.modules[name] = m; return m
class QubesException(Exception): pass
class QubesVM: pass
stub("qubesadmin", Qubes=object, vm=stub("qubesadmin.vm", QubesVM=QubesVM), exc=stub("qubesadmin.exc", QubesException=QubesException))
stub("securedrop_manage")
stub("securedrop_manage.products", get_installed_product=lambda: None)
stub("securedrop_manage.tails_import", get_submission_key_fingerprint=lambda *a, **k: None)
stub("securedrop_manage.usb", usb_autoattach_paused=contextlib.nullcontext)

class FakeVM:
    name = "vault"
    def __init__(self, selected: bytes):
        self.selected = selected; self.cmds = []
    def run_service_for_stdio(self, service):
        assert service == "qubes.SelectDirectory"
        return self.selected, b""
    def run(self, command, input=None, user=None):
        self.cmds.append(command)
        p = subprocess.run(["/bin/sh", "-c", command], input=input, capture_output=True)
        if p.returncode:
            raise subprocess.CalledProcessError(p.returncode, command)
        return p.stdout, p.stderr

def load(ref):
    src = subprocess.check_output(["git", "-C", str(R), "show", f"{ref}:files/securedrop-submission-key.py"])
    path = W / f"submission_key_{ref.replace('-', '_')}.py"; path.write_bytes(src)
    spec = importlib.util.spec_from_file_location(path.stem, path); mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod); return mod

pub = W / "sd-journalist.pub"; pub.write_text("-----BEGIN PGP PUBLIC KEY BLOCK-----\ntest\n")
print("heads:", subprocess.check_output(["git", "-C", str(R), "rev-parse", "gh-main", "pr-2071"], text=True).split())

CASES = [
    ("plain label",            "USBDISK", True),
    ("label with a space",     "USB DISK", True),
    ("label with apostrophe",  "it's mine", True),
    ("label with $ and ;",     "a;b $HOME `id`", True),
    ("non-ASCII label",        "CL\u00c9 USB", True),
    ("folder below the label", "USB DISK/sub dir", True),
]
results = {}
for ref in ("gh-main", "pr-2071"):
    mod = load(ref)
    mod.DOM0_PUB_KEY_PATH = pub
    for title, label, _ in CASES:
        d = MEDIA / label
        d.mkdir(parents=True, exist_ok=True)
        key = d / "SecureDrop.asc"
        if key.exists(): key.unlink()
        vm = FakeVM((str(d) + "\n").encode())
        calls = []
        def fake_run(argv, **kw):
            calls.append(argv)
            # real syntax check of the unmount command line, and a real run of its findmnt part
            subprocess.run(["/bin/sh", "-n", "-c", argv[2]], check=True)
            src = subprocess.run(["/bin/sh", "-c", argv[2].replace("udisksctl unmount -b", "echo")], capture_output=True, text=True)
            calls.append("findmnt->" + src.stdout.strip())
            return subprocess.CompletedProcess(argv, 0)
        out, err = io.StringIO(), io.StringIO()
        real_run, real_input = mod.subprocess.run, builtins.input
        try:
            builtins.input = lambda prompt="": "n"
            # only intercept the dom0-side qvm-run call
            mod.subprocess = types.SimpleNamespace(**{k: getattr(subprocess, k) for k in dir(subprocess) if not k.startswith("__")})
            mod.subprocess.run = lambda argv, **kw: fake_run(argv, **kw) if argv[0] == "qvm-run" else real_run(argv, **kw)
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                mod.copy_pub_key_to_usb(vm, overwrite=False)
            status = "exported" if key.exists() and key.read_text() == pub.read_text() else "NOT WRITTEN"
        except Exception as e:
            status = f"REFUSED ({type(e).__name__}: {e})"
        finally:
            builtins.input = real_input; mod.subprocess = subprocess
        msgs = [l for l in (out.getvalue() + err.getvalue()).splitlines() if "nmount" in l or "not on a USB" in l]
        results[(ref, title)] = status
        print(f"{ref:8s} {title:24s} {status}")
        for m in msgs: print(f"           message: {m!r}")
        for c in calls[1:2]: print(f"           {c}")
    # a folder outside /media must still be refused
    outside = W / "not media dir"; outside.mkdir(exist_ok=True)
    vm = FakeVM((str(outside) + "\n").encode()); builtins_input = builtins.input; builtins.input = lambda p="": "n"
    try:
        with contextlib.redirect_stdout(io.StringIO()):
            mod.copy_pub_key_to_usb(vm, overwrite=False)
        print(f"{ref:8s} outside /media           ACCEPTED (bad)")
    except Exception as e:
        print(f"{ref:8s} outside /media           refused ({e}); commands sent to the qube: {len(vm.cmds)}")
    finally:
        builtins.input = builtins_input
    # --overwrite protection still works with a quoted path
    d = MEDIA / "USB DISK"; vm = FakeVM((str(d) + "\n").encode())
    try:
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            mod.copy_pub_key_to_usb(vm, overwrite=False)
        print(f"{ref:8s} existing key, no --overwrite: overwritten (bad)" if ref != "gh-main" else f"{ref:8s} existing key, no --overwrite: n/a at base (path with space is refused before)")
    except Exception as e:
        print(f"{ref:8s} existing key, no --overwrite: refused ({str(e)[:60]}...)")
