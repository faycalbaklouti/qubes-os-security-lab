<!-- https://github.com/rustybird/qubes-split-dm-crypt/issues/1 -->
# Support for keyfiles and automounting

Hello, I'm not sure what the current state of this project is, but I figured I may as well ask anyway. Will there be support for keyfiles and automounting on startup? For example, I want to start my vault VM every time I turn on the computer, and attach drive like in this script. Previously, I used a 3 line script in dom0 that'd start vault VM on startup and assign drive, then an rc.local file that'd open the LUKS device and mount it. Of course it was a little hacky..

If you are busy right now, perhaps I'll work on it myself. Would you accept PRs, if they're well written?
