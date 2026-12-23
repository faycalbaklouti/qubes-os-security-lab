import subprocess, time, pathlib, statistics, hashlib

r44 = pathlib.Path("<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes-rpc/qubes.GetRandomizedTime")
r43 = pathlib.Path("<lanes>/qubeswave/trees/r43/qubes-core-admin/qubes-rpc/qubes.GetRandomizedTime")
print("r44 vs r43 sha256 match:", hashlib.sha256(r44.read_bytes()).hexdigest() == hashlib.sha256(r43.read_bytes()).hexdigest())

N = 400
t0_mono = time.monotonic()
t0_wall = time.time()
adjusted = []
raw_secs = []
for i in range(N):
    dt = time.monotonic() - t0_mono
    out = subprocess.check_output(["bash", str(r44)], text=True).strip()
    sec = int(out.split(".")[0])
    raw_secs.append(sec)
    adjusted.append(sec - dt)
elapsed = time.monotonic() - t0_mono
lo, hi = min(adjusted), max(adjusted)
midrange = (lo + hi) / 2.0
mean_est = statistics.mean(adjusted)
true_t0_int = int(t0_wall)
err_mid = midrange - t0_wall
err_mean = mean_est - t0_wall
print(f"Samples N={N} in {elapsed:.2f}s")
print(f"True start wall clock t0 = {t0_wall:.3f} (int={true_t0_int})")
print(f"Adjusted min={lo:.3f}, max={hi:.3f}, span={hi-lo:.3f} (expected <= 360.0)")
print(f"Midrange estimate = {midrange:.3f} (error vs true t0 = {err_mid:+.3f}s)")
print(f"Sample mean       = {mean_est:.3f} (error vs true t0 = {err_mean:+.3f}s)")
print(f"Recovered integer UTC second = {round(midrange)} vs actual {true_t0_int} (diff={round(midrange)-true_t0_int}s)")
