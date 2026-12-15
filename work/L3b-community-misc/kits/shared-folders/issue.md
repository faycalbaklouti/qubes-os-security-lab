Title: A client can get folders outside its share exported when the share contains a symlink

A client qube that was granted one folder can get a different folder on the server exported, without a prompt, if the granted folder contains a symlink that points elsewhere. For example, if `~/shared/docs` is a symlink to `~/Documents` and a client has an "always allow" grant for `~/shared`, the client can mount `~/shared/docs/private` and read and write `~/Documents/private`.

The cause: `ruddo.QueryFolderAuthorization` in dom0 checks that the requested folder is inside the granted one by comparing path strings (`contains()` uses `os.path.abspath`). `ruddo.ConnectToFolder` in the server qube then starts `qfsd` on that path, and the path is resolved through the symlink. The 9P side already refuses to create symlinks, and existing symlinks are served as symlinks, so this only works through the folder name the client sends at connect time.

A client with write access can also use a symlink that sits elsewhere in the share. It renames the symlink over a directory between dom0's check and its own attach. From there `..` walks above the symlink target too, because the `..` stop applies only to the original export root.

Reproducer (server qube, with a grant for `/home/user/shared` to `client`):

```sh
mkdir -p ~/outside/private && echo secret > ~/outside/private/key.txt
ln -s ~/outside ~/shared/link
# in the client qube:
qvm-mount-folder server /home/user/shared/link/private /mnt/x && cat /mnt/x/key.txt
```

Expected: refused, because `/home/user/outside` was never shared. Actual: `secret`.

Tested with the real `qfsd` (built from `0a2fd60` with p9 0.3.3) and the real dom0 Python in a Fedora 41 container. The qrexec hop was a stand-in script and nothing ran on a live Qubes system. A fix is in #PR.

Written with AI assistance.
