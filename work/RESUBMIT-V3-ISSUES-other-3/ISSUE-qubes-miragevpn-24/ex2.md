<!-- source: https://github.com/robur-coop/qubes-miragevpn/issues/16 -->
# Code update failure

Dear Robur team,

I tried to get back to an issue I had with a previous version, the tunnel being closed by some crypto issue some times after the tunnel has been established. So I first tried to update the unikernel to recent releases and got to [https://github.com/palainp/qubes-miragevpn/tree/update-mirage4.8](https://github.com/palainp/qubes-miragevpn/tree/update-mirage4.8).

So far the unikernel compiles fine and starts up to the point it fails, somewhere even before printing `Logs.debug (fun m -> m "Start the unikernel");` from `start` with debug logging activated.

The last line I have in the logs is `[2025-01-07 16:13:06] 2025-01-07T15:13:06-00:00: [INFO] [blkfront] Blkfront info: sector_size=512 sectors=8192 max_indirect_segments=256` which suggests it correctly plugged the disk, but nothing more :( If I start a client VM, I can see that the unikernel get some Qubes.DB informations (so it's not dead), but the client VM fails to start afterward.

I'll try to dig into that branch, but maybe an eagle eye can spot something :)
