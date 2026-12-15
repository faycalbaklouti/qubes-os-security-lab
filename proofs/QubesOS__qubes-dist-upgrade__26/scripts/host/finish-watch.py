#!/usr/bin/env python3
# Polls a lab's Initial Setup progress screen and clicks "Finish Installation" once its label turns from grey to dark.
#   finish-watch.py <lab>
import subprocess, sys, time
from PIL import Image
lab = sys.argv[1]; W = "/lab"
t0 = time.time(); last = None
while time.time() - t0 < 3300:
    p = f"{W}/shots/{lab}-fpoll.png"
    if subprocess.run([f"{W}/bin/ui.py", lab, "shot", p], capture_output=True).returncode == 0:
        im = Image.open(p).convert("RGB")
        dark = sum(1 for x in range(1135, 1265) for y in range(760, 783) if max(im.getpixel((x, y))) < 100)
        bar = sum(1 for x in range(204, 1274) if im.getpixel((x, 401))[2] > im.getpixel((x, 401))[0] + 60)
        state = (dark // 20, bar // 50)
        if state != last:
            print(f"{int(time.time()-t0)}s label_dark={dark} bar={bar*100//1070}%", flush=True); last = state
        if dark > 150:
            im.save(f"{W}/shots/{lab}-setup-finish-enabled.png")
            subprocess.run([f"{W}/bin/ui.py", lab, "click", "1198", "771"], capture_output=True)
            print(f"FINISH_CLICKED {lab} after {int(time.time()-t0)}s", flush=True)
            break
    time.sleep(15)
else:
    print("FINISH_WATCH_TIMEOUT", flush=True)
