
import sys, tempfile
from pathlib import Path

variant, root_pkg = sys.argv[1], sys.argv[2]
sys.path.insert(0, root_pkg)
from qrexec.policy.admin import PolicyAdmin
import qrexec.policy.parser as P

print("=== variant:", variant, "| parser:", P.__file__)


def call(api, svc, arg, payload):
    try:
        api.handle_request(svc, arg, payload)
        return "OK (accepted, written)"
    except RecursionError as e:
        return "RecursionError: " + str(e)[:60]
    except Exception as e:  # scratch check: show every outcome
        return type(e).__name__ + ": " + str(e)


with tempfile.TemporaryDirectory() as d:
    root = Path(d).resolve()
    pol = root / "policy.d"
    pol.mkdir()
    (pol / "include").mkdir()
    secret = root / "dom0_secret.txt"
    secret.write_text("TOKEN_1 TOKEN_2 SECRET_TOKEN_3\n")
    api = PolicyAdmin(pol)

    print("A  one request, policy file includes outside file directly:")
    print("   ", call(api, "policy.Replace", "30-a", ("new\n!include %s\n" % secret).encode()))
    print("    30-a.policy written:", (pol / "30-a.policy").exists())

    print("B1 request 1, include file (referenced by nothing) that includes the outside file:")
    print("   ", call(api, "policy.include.Replace", "evil", ("new\n!include %s\n" % secret).encode()))
    print("    include/evil written:", (pol / "include/evil").exists())
    print("B2 request 2, policy file that includes include/evil:")
    r = call(api, "policy.Replace", "30-b", b"new\n!include include/evil\n")
    print("   ", r)
    print("    outside file content in the error returned to the caller:", "SECRET_TOKEN_3" in r or "TOKEN_1" in r)
    print("    30-b.policy written:", (pol / "30-b.policy").exists())

    outdir = root / "outside.d"
    outdir.mkdir()
    (outdir / "10-x.policy").write_text("LEAK_A LEAK_B LEAK_C\n")
    print("C1 request 1, unreferenced include file with !include-dir of an outside directory:")
    print("   ", call(api, "policy.include.Replace", "evildir", ("new\n!include-dir %s\n" % outdir).encode()))
    print("C2 request 2, policy file that includes include/evildir:")
    r = call(api, "policy.Replace", "30-c", b"new\n!include include/evildir\n")
    print("   ", r)
    print("    outside dir content in the error:", "LEAK_" in r)

    print("D  one request, policy file that includes itself:")
    print("   ", call(api, "policy.Replace", "30-d", b"new\n!include 30-d.policy\n"))
    print("E  one request, !include-dir . :")
    print("   ", call(api, "policy.Replace", "30-e", b"new\n!include-dir .\n"))

    # clean the planted include files so the next checks start from a sane dir
    for n in ("include/evil", "include/evildir"):
        if (pol / n).exists():
            (pol / n).unlink()

    extpol = root / "external.policy"
    extpol.write_text("rpc.External * * * deny\n")
    (pol / "20-local.policy").write_text("!include %s\nrpc.Local * * * deny\n" % extpol)
    cur = (pol / "20-local.policy").read_bytes()
    print("F1 local admin file with an outside include, re-saved unchanged through the API:")
    print("   ", call(api, "policy.Replace", "20-local", b"any\n" + cur))
    print("F2 unrelated file saved while 20-local.policy has an outside include:")
    print("   ", call(api, "policy.Replace", "50-other", b"new\nrpc.Other * * * ask\n"))
    print("F3 remove an unrelated file:")
    print("   ", call(api, "policy.Remove", "50-other", b"any"))
