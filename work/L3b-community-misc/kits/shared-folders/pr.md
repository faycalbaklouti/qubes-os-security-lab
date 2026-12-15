Title: ConnectToFolder: refuse paths that go through a symlink

Fixes #ISSUE. A client granted one folder can get a folder outside it exported when the share contains a symlink, because dom0 compares path strings and `qfsd` then follows the symlink.

`ruddo.ConnectToFolder` now does `cd -P` into the requested folder and refuses it when `pwd -P` differs from the requested path. It then runs `qfsd 0 1 .`, so a rename after the check cannot change which directory is served. The dom0 side and the RPC protocol are unchanged, so only the server qube's package needs updating.

Trade-off: a folder whose path contains a symlink anywhere (say `/home/user/data` linking to `/mnt/disk/data`) can no longer be shared under that name. Sharing the real path still works. I chose this over teaching dom0 to send back the granted root because it is a single-file change and also covers a client that holds two overlapping grants.

Tested in a Fedora 41 container with the real `qfsd` (built from `0a2fd60`, p9 0.3.3), the real dom0 Python behind a stand-in qrexec hop, and a small 9P2000.L client:

| Case | master | this PR |
|---|---|---|
| mount the granted folder or a real subfolder, list, read, write | works | works |
| request `shared/link/private` (link points outside) | outside folder exported | refused |
| client renames an existing symlink over `shared/proj`, then attaches | outside folder exported | checked directory served |
| 400 reconnects while `proj` flips between dir and symlink | 30 escapes | 0 escapes |

Not tested on a live Qubes system.

Written with AI assistance.
