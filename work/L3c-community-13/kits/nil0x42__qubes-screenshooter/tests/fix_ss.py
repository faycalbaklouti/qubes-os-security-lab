import sys, os
os.chdir(sys.argv[1])
def sub(p, a, b):
    s = open(p).read()
    assert s.count(a) == 1, (p, a)
    open(p, "w").write(s.replace(a, b))
helper_old = "use warnings;\n\n"
helper_new = ("use warnings;\n\n"
              "# tell the user why nothing was sent, then stop\n"
              "sub fail {\n"
              "    system 'notify-send', 'Qubes Screenshot', $_[0];\n"
              "    die \"$_[0]\\n\";\n"
              "}\n\n")
crop_old = '    system "mogrify -crop ${w}x${h}+${x}+${y} ${filepath}";\n'
crop_new = ("    system('mogrify', '-crop', \"${w}x${h}+${x}+${y}\", $filepath) == 0\n"
            "        or fail 'Could not strip window border, screenshot not sent';\n")
strip_old = '    system "mogrify -strip ${filepath}";\n'
strip_new = ("    system('mogrify', '-strip', $filepath) == 0\n"
             "        or fail 'Could not strip EXIF info, screenshot not sent';\n")
for p in ("send-screenshot-to-active-vm", "send-screenshot-to-chosen-vm"):
    sub(p, helper_old, helper_new)
    sub(p, strip_old, strip_new)
sub("send-screenshot-to-active-vm", crop_old, crop_new)
geo_old = '    $_ = `xwininfo -id "$+{id}" -stats`;\n'
geo_new = geo_old + "    $? == 0 or fail 'Could not get window geometry, screenshot not sent';\n"
sub("send-screenshot-to-active-vm", geo_old, geo_new)
