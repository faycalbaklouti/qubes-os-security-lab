import json
import os
import subprocess
import sys
import time
from PIL import Image, ImageStat
from Xlib import X, display


def measure_root_brightness():
    xdisp = display.Display()
    root = xdisp.screen().root
    geom = root.get_geometry()
    raw = root.get_image(0, 0, geom.width, geom.height, X.ZPixmap, 0xFFFFFFFF).data
    img = Image.frombytes("RGB", (geom.width, geom.height), raw, "raw", "BGRX")
    mean_luma = round(ImageStat.Stat(img.convert("L")).mean[0], 2)
    xdisp.close()
    return f"{geom.width}x{geom.height}", mean_luma


def screensaver_status():
    proc = subprocess.run(["xfce4-screensaver-command", "--query"], capture_output=True, text=True)
    return (proc.stdout + proc.stderr).strip()


def running_pids(proc_name):
    proc = subprocess.run(["pgrep", "-x", proc_name], capture_output=True, text=True)
    return [line.strip() for line in proc.stdout.splitlines() if line.strip()]


def run_screensaver_compositor_qa(out_json):
    record = {
        "host": os.uname().nodename,
        "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
        "started_temporary_screensaver": False,
        "ss_before": running_pids("xfce4-screensaver"),
        "wm_before": running_pids("xfwm4"),
    }
    try:
        if not record["ss_before"]:
            subprocess.Popen(["xfce4-screensaver"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            record["started_temporary_screensaver"] = True
            time.sleep(2.5)
        record["unlocked_brightness"] = measure_root_brightness()
        subprocess.run(["xfce4-screensaver-command", "--lock"], check=True)
        time.sleep(3.5)
        record["locked_status"] = screensaver_status()
        record["locked_brightness"] = measure_root_brightness()

        subprocess.Popen(["xfwm4", "--replace"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        time.sleep(4.0)
        record["after_replace_wm_pids"] = running_pids("xfwm4")
        record["after_replace_status"] = screensaver_status()
        record["after_replace_brightness"] = measure_root_brightness()
    finally:
        if record["started_temporary_screensaver"]:
            subprocess.run(["pkill", "-x", "xfce4-screensaver"], stderr=subprocess.DEVNULL)
            time.sleep(1.0)
        else:
            subprocess.run(["xfce4-screensaver-command", "--deactivate"], stderr=subprocess.DEVNULL)
            time.sleep(1.0)
        record["ss_after"] = running_pids("xfce4-screensaver")
        record["wm_after"] = running_pids("xfwm4")
        record["restored_brightness"] = measure_root_brightness()

    with open(out_json, "w") as fp:
        json.dump(record, fp, indent=2)
    print(json.dumps(record, indent=2), flush=True)


if __name__ == "__main__":
    run_screensaver_compositor_qa(sys.argv[1])
