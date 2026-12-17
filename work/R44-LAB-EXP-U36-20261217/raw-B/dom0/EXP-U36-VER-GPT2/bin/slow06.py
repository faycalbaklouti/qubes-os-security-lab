import sys
import time

if len(sys.argv) != 3:
    sys.exit("usage: slow06.py FILE SECONDS_BETWEEN_LINES")
with open(sys.argv[1]) as lines:
    for line in lines:
        sys.stdout.write(line)
        sys.stdout.flush()
        time.sleep(float(sys.argv[2]))
