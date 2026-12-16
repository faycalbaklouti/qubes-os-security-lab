Small documentation update for Qubes 4.2 as its dom0 doesn't seem to ship with ImageMagick or xwininfo anymore.

Not having these packages installed will cause the script to silently fail-open (screenshot will be taken and sent to the target qube but not stripped as designed).
