import io, os, subprocess, sys, types, importlib.machinery
sys.path.insert(0, "imgconverter")
import qubesimgconverter
class VM:
    def __init__(self, payload): self.payload = payload
    def run_service(self, name):
        assert name == "qubes.GetImageRGBA"
        return subprocess.Popen(["sh", "-c", "cat >/dev/null; cat " + self.payload], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
open("ok.raw","wb").write(b"4 2\n" + bytes(range(32)))
open("big.raw","wb").write(b"9000 9000\n")
open("short.raw","wb").write(b"4 2\n" + b"\0"*10)
open("fmt.raw","wb").write(b"\x89PNG\r\n")
fake = types.ModuleType("qubesadmin")
fake.Qubes = lambda: types.SimpleNamespace(domains={"ok": VM("ok.raw"), "big": VM("big.raw"), "short": VM("short.raw"), "fmt": VM("fmt.raw")})
sys.modules["qubesadmin"] = fake
loader = importlib.machinery.SourceFileLoader("wall", "ud-wall.py"); wall = types.ModuleType("wall"); loader.exec_module(wall)
os.environ.pop("XDG_CURRENT_DESKTOP", None)
for vm in ["ok", "big", "short", "fmt", "nosuch"]:
    sys.argv = ["qvm-set-wallpaper", vm, "/home/user/x.png", "-o", os.path.abspath(vm + ".out")]
    try: wall.main()
    except SystemExit as e: print(vm, "exit:", str(e.code)[:110])
print(subprocess.run(["gm", "identify", "ok.out"], capture_output=True, text=True).stdout.strip())
print("files:", sorted(f for f in os.listdir(".") if f.endswith(".out")))
