DELETE ", outside the AEM directories" because it explains AEM's directory layout to the package maintainer while naming /usr/lib and /var/lib already states where the mount and write land.
DELETE "The sealing service builds its mount and file paths from that suffix." because it explains normal AEM behaviour to the package maintainer and repeats what Actual behavior and the trace already show.
DELETE "No workaround is needed beyond keeping the label the installer sets." because it is filler reassurance stating the obvious when reproducing the bug already requires changing the label as root.
DELETE "See `trace-stock.txt` for the stock boot." because it adds a second pointer to the same proof page with an unlinked filename already listed there, right above the stock-boot trace fold.
