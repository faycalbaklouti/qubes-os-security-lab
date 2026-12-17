Title: [low priority] Don't send the screenshot if border or EXIF stripping fails

If `xwininfo` or ImageMagick is missing, or `mogrify` fails, both scripts still move the screenshot to the qube. The image then keeps the window border, so the title bar with the qube name and the label color end up in the shared file, and the "Screenshot sent" notification tells the user all went well.

The README asks Qubes 4.2+ users to install `xwininfo` and `ImageMagick`, so anyone who skipped that step gets unstripped screenshots without noticing. Refs #3: the reporter checked ImageMagick but didn't say whether `xwininfo` is installed. Without it the crop silently does nothing; `rpm -q xwininfo` in dom0 tells.

With this change the scripts check the exit status of `xwininfo` and each `mogrify` call. On failure they show a notification and stop before `qvm-move-to-vm`. When the tools are installed, nothing changes.

Tested in a real Qubes OS 4.3.2 dom0 (Xfce, xfce4-screenshooter 1.11.1, xfwm4 4.18.0, xwininfo and ImageMagick <public-ip> from Fedora 41 added and removed with dnf) with a window of a test qube. The active-window script was started exactly like the README's Print shortcut (`xfce4-screenshooter -m -w -o .../send-screenshot-to-active-vm`); the chosen-vm script got a test PNG carrying a comment, and the qube was picked in its zenity list.

| dom0 packages | Before | After |
|---|---|---|
| `xwininfo` + ImageMagick | 379x160 image sent (border cropped), comment stripped | same |
| no `xwininfo` | 387x188 image sent with title bar "[qube] ..." and border, "Screenshot sent" | nothing sent, "Could not get window geometry, screenshot not sent" |
| no ImageMagick | 387x188 image with border sent; chosen-vm image sent with its comment | nothing sent, failure notification |

Before, without `xwininfo`, the qube receives the window with its title bar (the received file opened in the qube):

![before: received screenshot with title bar](<IMG_URL:out/B-no-xwininfo-stock-active-received-opened-in-qube.png>)

After, nothing is sent and dom0 says why:

![after: failure notification](<IMG_URL:out/B-no-xwininfo-patched-active-desktop.png>)

Whole-screen recording of the run without `xwininfo`, upstream then patched (the captions show the scripted steps; there are no mouse clicks):

<VIDEO:qubes-screenshooter-without-xwininfo-before-and-after-patch.webm>

Written with AI assistance.
