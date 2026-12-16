# qvm-convert-img: a file name starting with "-" is read as an option (tracker note, not submitted)

What breaks: `qvm-convert-img -dash.png out.png` in an app qube fails with `qimg-convert-client: error: the following arguments are required: DST` and converts nothing. The wrapper passes its arguments straight to `qimg-convert-client`, which parses them with argparse, so a leading `-` is read as an option. The file-manager action is not affected in practice, because the Nautilus extension and `qvm-actions.sh` pass absolute paths.

How to see it: in a qube with qubes-img-converter 1.2.19, `cp some.png ./-dash.png; qvm-convert-img -dash.png dash-out.png`.

Patch (not submitted; non-security submissions are stopped, and it was split out of QubesOS/qubes-app-linux-img-converter#27 so that PR fixes one problem):

```diff
--- a/qvm-convert-img
+++ b/qvm-convert-img
@@ -13,4 +13,4 @@
 exec /usr/lib/qubes/qrexec-client-vm '@dispvm' qubes.GetImageRGBA \
-	/usr/lib/qubes/qimg-convert-client "$@"
+	/usr/lib/qubes/qimg-convert-client -- "$@"
```

Test result: live run of 12 Dec on Qubes OS 4.3.2, Fedora 44 qube: stock `case2 (-dash.png): FAILED (dash-out.png not created)`, patched `case2 (-dash.png): converted PNG image data, 8 x 8` (tracker c7ffea27, proofs/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir/live-e2e.log). That run installed the script by hand, not a built package.

Priority: bug:low, no security impact (same qube, needs the user to type the name).
