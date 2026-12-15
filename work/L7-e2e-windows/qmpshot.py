import socket, json, sys
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); f = s.makefile("rw")
f.readline()
def cmd(c, **a):
    f.write(json.dumps({"execute": c, "arguments": a} if a else {"execute": c}) + "\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "return" in r or "error" in r: return r
cmd("qmp_capabilities")
if len(sys.argv) > 3 and sys.argv[3] == "keys":
    for k in sys.argv[4:]:
        print(cmd("human-monitor-command", **{"command-line": "sendkey " + k}))
else:
    print(cmd("screendump", filename=sys.argv[2], format="png"))
