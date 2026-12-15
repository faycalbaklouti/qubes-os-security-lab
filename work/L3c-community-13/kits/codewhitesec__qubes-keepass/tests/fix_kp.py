import sys, os
os.chdir(sys.argv[1])
p = "qubes-keepass-dom0.sh"
s = open(p).read()
old = """    local ID=$(xprop -root _NET_ACTIVE_WINDOW)
    echo ${ID##* }
"""
new = """    # i3 prints "window id # 0x1400003", xfwm4 "window id # 0x1400003, 0x0"
    local ID=$(xprop -root _NET_ACTIVE_WINDOW)
    ID=${ID#*# }
    echo ${ID%%,*}
"""
assert s.count(old) == 1
open(p, "w").write(s.replace(old, new))
