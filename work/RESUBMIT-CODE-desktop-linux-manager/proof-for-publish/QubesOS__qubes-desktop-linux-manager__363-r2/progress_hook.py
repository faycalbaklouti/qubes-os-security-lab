import os
import sys
import time

if sys.argv and sys.argv[0].endswith("entrypoint.py") and os.path.exists("/etc/progress-script"):
    for line in open("/etc/progress-script").read().split("\n"):
        if line == "<EOF>":
            break
        sys.stderr.write(line + "\n")
        sys.stderr.flush()
        time.sleep(0.4)
    os._exit(100)
