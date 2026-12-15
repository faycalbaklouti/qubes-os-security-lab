import sys
p = sys.argv[1]
s = open(p).read()
a = 'LABEL="qubes-devices-check-export"\n'
assert s.count(a) == 1
s = s.replace(a, a + """# A detached loop device has no backing file; let udev-block-add-change
# remove it from the exported devices
ACTION=="change", ENV{DEVTYPE}=="disk", TEST!="loop/backing_file", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1", GOTO="qubes-ignore-devices-end"
""", 1)
open(p, "w").write(s)
