Title: Don't send the screenshot if border or EXIF stripping fails

If `xwininfo` or ImageMagick is missing, or `mogrify` fails, both scripts still move the screenshot to the qube. The image then keeps the window border, so the title bar with the qube name and the label color end up in the shared file. Nothing tells the user that stripping didn't happen.

The README asks Qubes 4.2 users to install `xwininfo` and `ImageMagick`, so anyone who skipped that step gets unstripped screenshots without noticing. This may also be what #3 ran into: their `rpm -q` list shows ImageMagick but not `xwininfo`, and without `xwininfo` the crop silently does nothing.

With this change the scripts check the exit status of `xwininfo` and each `mogrify` call. On failure they show a notification and stop before `qvm-move-to-vm`. When the tools are installed, nothing changes.

Tested on Fedora 41 (same packages as Qubes 4.3 dom0: xfce4-screenshooter 1.11.1, xfwm4 4.18.0, ImageMagick <public-ip>) under Xvfb with a real xfwm4 and `xfce4-screenshooter -w -o send-screenshot-to-active-vm`. `qvm-move-to-vm`, `qvm-run` and `notify-send` were stubs that record their arguments. I haven't tested it in a real dom0.

| Setup | Before | After |
|---|---|---|
| all tools installed | 379x134 image sent (border cropped) | same |
| ImageMagick removed | 389x168 image sent, with border and metadata | nothing sent, notification shown |
| `xwininfo` removed | 389x168 image sent, with border | nothing sent, notification shown |

Written with AI assistance.
