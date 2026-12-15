# Which qubes-core-dom0 run 1 used

Run 1 did not record `rpm -q` in this directory (later runs write `core-dom0-version.txt`). It ran on the stock package `qubes-core-dom0-4.3.53-1.fc41`:

- Run 1 added its temporary rule and suspended dom0 at 16:20:22Z (`clocks.txt`, `events.log`); dom0 was asleep until the QMP wake-up at 16:27:55Z (`t4-s3-expire-1-L0.log`).
- The first patched RPM build finished at 16:22:51Z (`../../patch/logs/build-suspend-fix.log`), while the lab was asleep, and the package swap script was written at 16:28:47Z (`raw/l0/scripts/swap-core-dom0.sh` in the lane dir, file mtime).
- The first package swap in the lab is at 17:54:55Z (`raw/l0/chain.log`, line 46); the `rpm -q` printed just before it shows `qubes-core-dom0-4.3.53-1.fc41.noarch` with `qubes/api/internal.py` sha256 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308, the same as run 3c's `core-dom0-version.txt`.
