import sys

LINES = {
    "long": (3000, lambda i: "S1-%05d " % i + "A" * 3940 + "\n"),
    "short": (300, lambda i: "S2-SEQ-%04d-END\n" % i),
    "bulk": (200000, lambda i: "S1-BULK-%06d\n" % i),
    "slow": (150, lambda i: "S2-SLOW-%04d\n" % i),
}

if len(sys.argv) != 2 or sys.argv[1] not in LINES:
    sys.exit("usage: gen06.py long|short|bulk|slow")
count, line = LINES[sys.argv[1]]
for i in range(count):
    sys.stdout.write(line(i))
