#!/usr/bin/env python3
# C1 second review: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101
# 1) Jinja2 + PyYAML render of the real pillar files at base and PR head (no Salt)
# 2) writes variant .sls files + a dom0 command file for a render with real Salt in the lab dom0
import base64, io, subprocess, sys, tarfile, pathlib
import jinja2, yaml

L = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/C1-review-fable")
R = L / "src/qubes-mgmt-salt-dom0-virtual-machines"
W = L / "work-salt101"; W.mkdir(exist_ok=True)

CASES = {
    "sha512":   "$6$rounds=5000$abcdefgh$" + "A/b.C" * 17 + "x",
    "yescrypt": "$y$j9T$abcdefghijklmnop$" + "A/b.C" * 8 + "xyz",
    "locked2":  "!!",
    "locked1":  "!$6$abcdefgh$" + "A/b.C" * 17 + "x",
    "star":     "*",
    "empty":    "",
}
MD5_123456 = "$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11"

def show(ref, f):
    return subprocess.check_output(["git", "-C", str(R), "show", f"{ref}:pillar/qvm/{f}.sls"], text=True)

print("heads:", subprocess.check_output(["git", "-C", str(R), "rev-parse", "gh-main", "pr-101"], text=True).split())
print("== 1. Jinja2 %s + PyYAML %s (SafeLoader, the base class of Salt's loader); not Salt itself" % (jinja2.__version__, yaml.__version__))
tar_buf = io.BytesIO(); tar = tarfile.open(fileobj=tar_buf, mode="w:gz")
for f in ("sys-gui-vnc", "sys-gui-gpu"):
    for ref in ("gh-main", "pr-101"):
        src = show(ref, f)
        for name, h in CASES.items():
            salt = {
                "group.info": lambda g: {"members": ["user"]},
                "cmd.run": lambda c, h=h: f"user:{h}:19000:0:99999:7:::",
            }
            rendered = jinja2.Environment().from_string(src).render(salt=salt)
            try:
                data = yaml.load(rendered, Loader=yaml.SafeLoader)
                v = data["qvm"][f + "-vm"]["password-hash"]
                if v == h and h:
                    res = "OK   hash passed through unchanged"
                elif v == MD5_123456:
                    res = "WEAK password-hash is the md5crypt of '123456'"
                elif v == "!":
                    res = "OK   password locked ('!')"
                else:
                    res = f"DIFF value={v!r}"
            except Exception as e:
                res = "FAIL YAML error: " + str(e).splitlines()[0][:70]
            print(f"{f:12s} {ref:8s} {name:9s} {res}  expect len {len(h)} sha256 {__import__('hashlib').sha256(h.encode()).hexdigest()[:16]}")
            # variant for real Salt: same file, only the getent command is replaced by an echo of a fixed line
            variant = src.replace('salt[\'cmd.run\']("getent shadow " + user)',
                                  'salt[\'cmd.run\']("echo \'user:%s:19000:0:99999:7:::\'")' % h)
            assert variant != src
            b = variant.encode(); ti = tarfile.TarInfo(f"c1-salt101/{f}__{ref}__{name}.sls"); ti.size = len(b)
            tar.addfile(ti, io.BytesIO(b))
        # unmodified file too (real getent of the lab dom0 user)
        b = src.encode(); ti = tarfile.TarInfo(f"c1-salt101/{f}__{ref}__REAL.sls"); ti.size = len(b)
        tar.addfile(ti, io.BytesIO(b))
tar.close()
b64 = base64.encodebytes(tar_buf.getvalue()).decode()
cmd = ("rm -rf /tmp/c1-salt101 /tmp/c1-salt101.b64; cat > /tmp/c1-salt101.b64 <<'C1EOF'\n" + b64 + "C1EOF\n"
       "base64 -d /tmp/c1-salt101.b64 | tar -xz -C /tmp && rpm -q salt | head -1; "
       "for f in /tmp/c1-salt101/*.sls; do n=${f##*/}; "
       "sudo salt-call --local --out=json slsutil.renderer path=$f default_renderer='jinja|yaml' 2>/dev/null | "
       "python3 -c 'import json,sys,hashlib\ntry:\n v=[x for k,x in json.load(sys.stdin)[\"local\"][\"qvm\"].items() if k.endswith(\"-vm\")][0][\"password-hash\"]; print(sys.argv[1], \"=> type\", type(v).__name__, \"len\", len(v), \"first3\", repr(v[:3]), \"sha256\", hashlib.sha256(v.encode()).hexdigest()[:16])\nexcept Exception as e: print(sys.argv[1], \"=> RENDER ERROR\")' $n; done; "
       "rm -rf /tmp/c1-salt101 /tmp/c1-salt101.b64")
(L / "salt101-dom0-values.cmd").write_text(cmd)
print("dom0 command written:", L / "salt101-dom0-values.cmd", len(cmd), "bytes")
