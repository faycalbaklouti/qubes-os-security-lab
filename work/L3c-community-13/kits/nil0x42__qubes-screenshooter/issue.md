No new issue. The PR references the existing open issue nil0x42/qubes-screenshooter#3
("stripping EXIF info & window borders", 2026-05-31), whose reporter lists ImageMagick but not
xwininfo. Missing xwininfo reproduces "borders not stripped" exactly (see logs/pre-fix-noxwininfo.log).
A separate comment on #3 is not needed; the PR text explains the likely cause and the check to run
(`rpm -q xwininfo`).
