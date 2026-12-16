# ioctl to query the module version

This is a follow up on https://github.com/v4l2loopback/v4l2loopback/discussions/617

afaui https://github.com/obsproject/obs-studio/pull/11906, my suggestion to use *sysfs* (`/sys/module/v4l2loopback/version`) to query the version won't play nicely with flatpak (which only grants access to `/dev/`)

so here's a brand-new ioctl `V4L2LOOPBACK_CTL_VERSION` that allows us to query the `V4L2LOOPBACK_VERSION_CODE` from the `/dev/v4l2loopback` device.

while there, I've also cleaned up the other ioctl's, to use `_IOW` and `_IOWR` rather than inventing our own ioctl numbers.
i think this should have been done like this from the beginning...

of course this is a breaking change!
the module itself has code in place so it keeps working with the legacy ioctl's (so applications built against the old `v4l2loopback.h` will continue to work with both older and new versions of the ioctls), but the public API now only has the new numbers (so applications built against the new `v4l2loopback.h` will not work with older versions of the module).

@stephematician i think this is an acceptable tradeoff, but i would like to have a second opinion.
