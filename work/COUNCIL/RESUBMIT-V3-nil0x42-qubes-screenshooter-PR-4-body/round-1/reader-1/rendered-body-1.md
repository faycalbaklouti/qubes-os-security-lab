If ImageMagick is missing from dom0, or `mogrify` fails, both scripts still send the screenshot to the qube and report "Screenshot sent". The active-window script (Print shortcut) also sends it when `xwininfo` is missing. The image retains the label-colored border and the qube name in the title bar. Without ImageMagick, the image also retains metadata. The README says Qubes 4.2 dom0 needs both packages installed separately.

If `xwininfo` or any ImageMagick call fails, the script now reports what failed, says nothing was sent and exits without moving the file. 

[collapsed: Testing and verification]

[collapsed: No xwininfo (Print shortcut) and no ImageMagick (chosen qube): master, then this branch]

Related to #3

Written with AI assistance: AI wrote the patch and this text, ran the tests on Qubes OS 4.3.2, and nothing was checked by hand.
