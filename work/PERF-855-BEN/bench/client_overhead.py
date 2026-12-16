
import subprocess, time, statistics, json
def t(cmd, n=10):
    for _ in range(3): subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    s=[]
    for _ in range(n):
        t0=time.monotonic(); subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); s.append((time.monotonic()-t0)*1000)
    return {"median": round(statistics.median(s),1), "min": round(min(s),1), "max": round(max(s),1)}
res = {
 "python3 -c pass": t(["python3","-c","pass"]),
 "python3 -c import qubesadmin.tools.qvm_device": t(["python3","-c","import qubesadmin.tools.qvm_device"]),
 "qvm-ls --raw-list": t(["qvm-ls","--raw-list"]),
 "qvm-block ls": t(["qvm-block","ls"]),
 "qvm-usb ls": t(["qvm-usb","ls"]),
}
print(json.dumps(res, indent=1))
json.dump(res, open("/root/e2e/PERF-855-BEN/results/client-overhead.json","w"), indent=1)
