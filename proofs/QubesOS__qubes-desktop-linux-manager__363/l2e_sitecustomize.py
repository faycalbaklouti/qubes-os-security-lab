# Lab hook for a throwaway template (stands in for a compromised template):
# when qubes-vm-update's agent entrypoint starts, print the progress lines
# listed in /etc/l2e-progress on stderr, then exit with 100 ("no updates").
import os, sys, time
if sys.argv and sys.argv[0].endswith("entrypoint.py") and os.path.exists("/etc/l2e-progress"):
    for line in open("/etc/l2e-progress").read().split("\n"):
        if line == "<EOF>":
            break
        sys.stderr.write(line + "\n"); sys.stderr.flush()
        time.sleep(0.4)
    os._exit(100)
