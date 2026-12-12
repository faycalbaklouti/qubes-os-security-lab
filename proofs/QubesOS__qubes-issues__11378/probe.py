# Runs the real qubes-rpc-dom0/policy.RegisterArgument of the checkout in $REPO
# the way qrexec runs it (env vars + argument on stdin), against the real
# /etc/qubes/policy.d of this throwaway container, then parses the policy.
import os, pathlib, subprocess, sys, shutil
repo = pathlib.Path(os.environ["REPO"])
pd = pathlib.Path("/etc/qubes/policy.d")
cases = [
    ("valid call, umask 0077", "sys-usb", "work", "u2f.Authenticate", b"KH1", 0o077),
    ("service with '+'", "sys-usb", "work", "u2f.Authenticate+injected", b"KH2", 0o022),
    ("service '*'", "sys-usb", "work", "*", b"KH3", 0o022),
    ("target @anyvm", "sys-usb", "@anyvm", "u2f.Authenticate", b"KH4", 0o022),
    ("target dom0", "sys-usb", "dom0", "u2f.Authenticate", b"KH5", 0o022),
    ("empty service", "sys-usb", "work", "", b"KH6", 0o022),
]
sys.path.insert(0, str(repo))
from qrexec.policy.parser import FilePolicy
for name, be, fe, svc, arg, um in cases:
    shutil.rmtree(pd, ignore_errors=True); pd.mkdir(parents=True)
    (pd / "90-default.policy").write_text("* * @anyvm @anyvm deny\n")
    env = {k: v for k, v in os.environ.items() if not k.startswith("QREXEC_")}
    env.update(QREXEC_REMOTE_DOMAIN=be, QREXEC_REQUESTED_TARGET=fe,
               QREXEC_SERVICE_ARGUMENT=svc, PYTHONPATH=str(repo))
    p = subprocess.run([sys.executable, str(repo / "qubes-rpc-dom0/policy.RegisterArgument")],
                       input=arg, env=env, capture_output=True,
                       preexec_fn=lambda um=um: os.umask(um))
    f = pd / "60-registered-arguments.policy"
    print(f"--- {name}: backend={be!r} target={fe!r} service={svc!r} umask={um:04o}")
    print(f"exit={p.returncode}")
    if f.exists():
        print(f"file mode={oct(f.stat().st_mode & 0o777)} content={f.read_text()!r}")
        try:
            FilePolicy(policy_path=pd)
            print("policy parses: OK")
        except Exception as e:
            print(f"policy parse: {type(e).__name__}: {e}")
    else:
        print("file not created")
