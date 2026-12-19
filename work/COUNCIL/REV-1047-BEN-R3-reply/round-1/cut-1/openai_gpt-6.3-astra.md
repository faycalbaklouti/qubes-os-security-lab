REPLACE "The other commits and the final tree are unchanged." WITH "Other commits and the final tree are unchanged." because the article adds no information.
REPLACE "The description has a new table with" WITH "The new table in the description has" because it puts the requested table first.
REPLACE "Only the PCI listing has a cache, and its first run after a restart is 60-130 ms slower than later ones." WITH "Only the PCI listing uses a cache. Its first run after a restart takes 60-130 ms longer." because the comparison with later runs is implicit.
REPLACE "The rest is the running qubes: on main `qvm-block ls` goes from 2.0 s at 8 qubes to 7.6 s at 30, on this branch from 0.37 s to 0.89 s." WITH "From 8 to 30 running qubes, `qvm-block ls` goes from 2.0 s to 7.6 s on main and 0.37 s to 0.89 s on this branch." because the timings show the effect of the qube count directly.
REPLACE "listing the USB storage devices of sys-usb" WITH "listing sys-usb's USB storage devices" because the possessive is shorter.
REPLACE "One caveat on #9902: at 30 running qubes," WITH "For #9902, at 30 running qubes," because the following sentences explain the caveat.
REPLACE "But the longest concurrent `qvm-ls` call during attach and detach was about 3.2 s on both builds" WITH "But during attach and detach, the longest `qvm-ls` call took about 3.2 s on both builds" because “during” already establishes concurrency.
REPLACE "Do you still want #9902 closed by this PR?" WITH "Should this PR still close #9902?" because it asks the same question directly.
