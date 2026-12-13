import sys, time
for l in sys.stdin:
    print("%.6f %s" % (time.time(), l), end="", flush=True)
