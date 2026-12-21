# Installing the fixed Xen lab kit

Install only after a review by a model family other than Claude, which wrote the fix. The steps replace four files in `/srv/qubes-lab/xenlab/` and add one. The images, `keys/`, `src/`, `run/` and the `/usr/local/bin/xenlab` link stay as they are, and running kit VMs keep running.

Every file goes in by `mv` from a temporary name in the same directory. Don't use `cp` or an editor on `bin/xenlab`. Bash reads a script while it runs it, so a `xenlab` command that a lane is running at that moment would go on reading the new file at the old offset. After a rename, a running command keeps reading the old file.

Run everything on the lab host as `ubuntu`, the kit's owner.

## 1. Check the files to install

```
cd /srv/qubes-lab/xenlab-fix
sha256sum bin/xenlab build/mkimage.sh build/provision.sh README.md
```

Expected (the files that TESTS.md tested):

```
e9991b5770aa4ec9b2088286815edd01f7149f2610f1ca17fcc3258a31f6886b  bin/xenlab
9ec87e80e951d5bcb1de8f2299c394c903dd35650a9a3d1dafd74878e08c1b0d  build/mkimage.sh
b208bc80b58c05e6ddb32d8022c3d1edd40468d47c60faf99653f8c6ba124046  build/provision.sh
81ec470c3d05abcac707f333329ab2e4afb1e521bf79d9ea6e3ed030c70f28cb  README.md
```

Then make sure no image build runs, because steps 3 and 4 replace its scripts:

```
pgrep -fa 'process=xenlab-build-' || echo "no image build runs"
```

## 2. Write the image checksums (new file)

`xenlab start` records an image's sha512 from this file. It takes about 25 seconds.

```
cd /srv/qubes-lab/xenlab/images
sha512sum xen44.qcow2 xen43.qcow2 > .XENLAB.SHA512SUMS.new
cat .XENLAB.SHA512SUMS.new
mv -f .XENLAB.SHA512SUMS.new XENLAB.SHA512SUMS
```

On 21 Dec the sums were these. Different sums mean the images changed since then:

```
309abd80d4f67c8e0eb1a52818988670be89e122f176638331585f5c270fe9ce737263c8dfa5887c16c11da57569c466406f3b0d433c1fa136c737772c18d7da  xen44.qcow2
c06c02c8cddd95cc0430773e8b7b9929549690a312eb1a27a04ab6d0c1e62a85ea47548325615c5575267c2ef7d2551802538400fd1f4efe235aff31724c5825  xen43.qcow2
```

The original script ignores the file, so this step changes nothing for running lanes.

## 3. The build scripts and the README

```
K=/srv/qubes-lab/xenlab F=/srv/qubes-lab/xenlab-fix
for f in build/mkimage.sh build/provision.sh README.md; do
	cp -p "$F/$f" "$K/$f.new" && mv -f "$K/$f.new" "$K/$f"
done
```

## 4. The script, last

```
K=/srv/qubes-lab/xenlab F=/srv/qubes-lab/xenlab-fix
cp -p "$F/bin/xenlab" "$K/bin/.xenlab.new" && chmod 0755 "$K/bin/.xenlab.new" && mv -f "$K/bin/.xenlab.new" "$K/bin/xenlab"
```

## 5. Check the installed kit and the running VMs

```
cd /srv/qubes-lab/xenlab && sha256sum bin/xenlab build/mkimage.sh build/provision.sh README.md
ls -l /usr/local/bin/xenlab
xenlab list --running
```

The hashes must match step 1, and the link must still point to `/srv/qubes-lab/xenlab/bin/xenlab`. `list` must show every VM that ran before, with its port, and its last line now ends with the free disk and `ksm/run`. A VM that the original script started has no `run/NAME/boot`, which the new script handles.

For one running VM, these read-only commands must work. They change nothing in the VM, but pick one whose lane won't mind:

```
xenlab ssh NAME cat /proc/sys/kernel/random/boot_id < /dev/null
xenlab dmesg NAME | head -n 8
```

`dmesg` now starts with `--- /srv/qubes-lab/xenlab/run/NAME/info`. Don't run `stop` or `reboot` on a lane's VM to check the install. The tests ran those on VMs that the original script started.

## 6. What lanes will notice

- `ssh`, `copy`, `xtf`, `console` and `reboot` refuse a VM whose QEMU is gone, instead of reaching whatever now listens on its old port.
- `dmesg` starts with the VM's record, exits 1 when it couldn't read `xl dmesg`, and shows the serial log from 100 lines before a crash.
- `xtf` exit 255 comes with a line on stderr that says why.
- `start` and `reboot` stop waiting when Xen or dom0 crashes while booting.
- A VM whose Xen or dom0 crashed stays halted. Before, the chipset's watchdog reset it about a minute later, and it booted again clean. VMs started before the install keep the old behaviour.
- `start` refuses with less than 10 GB free on the lab host's root file system, and refuses a `BOOT_TIMEOUT` that isn't a whole number.
- `stop` waits for a start that holds the lock, for a few seconds at most.
- New: `xenlab console NAME`, `xenlab list --running`.

## Rollback

`/srv/qubes-lab/xenlab-fix/ORIG/` has the original files. Install them the same way, with `mv` from a temporary name, and the script last. The original script works on VMs that the new one started: the tests ran its `list`, `ssh`, `copy` and `dmesg` on them, and it ignores `run/NAME/boot` and the new lines in `run/NAME/info`. `images/XENLAB.SHA512SUMS` can stay.
