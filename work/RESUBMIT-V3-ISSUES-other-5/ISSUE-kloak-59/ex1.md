Title: wlroots layer-shell rejects width=0 without left/right anchors
URL: https://github.com/Whonix/kloak/issues/13

### Description

On distros that use https://github.com/swaywm/wlroots/commit/8dec751a6d84335fb04288b8efab6dd5c90288d3,
using `width=0` without setting both left and right anchors triggers a validation error in layer-shell surfaces.

Some distributions (e.g. Debian) appear to use wlroots versions where this behavior is not present, likely due applied patches. On other systems, this leads to a runtime failure.

### Observed behavior

Affected applications fail to initialize layer-shell surfaces when width is set to 0 without left/right anchors.

```console
$ sudo -E ./kloak
zwlr_layer_surface_v1#14: error 1: width 0 requested without setting left and right anchors
FATAL ERROR: No wl_keyboard object from compositor!
```

### Fixes

This can be resolved by explicitly setting the missing anchors in the affected client code.
The change is minimal and preserves existing behavior on environments where this was previously accepted.

### Notes

This was observed while packaging kloak for Nixpkgs.
