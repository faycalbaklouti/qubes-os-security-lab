# Installing the fixed Xen lab kit (rounds 1 and 2)

Install only after a review by a model family other than Claude, which wrote both rounds. The live kit in `/srv/qubes-lab/xenlab/` still runs the original script (`bin/xenlab` sha256 `996e562e...`), because round 1 was never installed. These steps put in round 1 and round 2 together, from `/srv/qubes-lab/xenlab-fix2/`. They replace four files and add one. The images, `keys/`, `src/`, `run/` and the `/usr/local/bin/xenlab` link stay as they are, and running kit VMs keep running.

Every file goes in by `mv` from a temporary name in the same folder. Don't use `cp` or an editor on `bin/xenlab`: bash reads a script while it runs it, so a `xenlab` command that a lane runs at that moment would read the new file at the old offset. After a rename, a running command keeps reading the old file.

Run everything on the lab host as `ubuntu`, the kit's owner.

## 1. Check the files to install

```
cd /srv/qubes-lab/xenlab-fix2
sha256sum bin/xenlab build/mkimage.sh build/provision.sh README.md
```

Expected (the files that TESTS.md tested):

```
dc4dd0aecd296c6f65c84c20dc0ea0b73a0eb11881d820c803115b1710aa04f7  bin/xenlab
6f020ce1252b4442f99abdb28c0f1536525ff1ea8443351a2a907e7740bc8173  build/mkimage.sh
b208bc80b58c05e6ddb32d8022c3d1edd40468d47c60faf99653f8c6ba124046  build/provision.sh
f532154be9ebec6404afd9b7a313fb82995bbe4ba133300b4e0e7e9cc438208e  README.md
```

Then make sure no image build runs, because step 3 replaces its scripts:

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

On 21 Dec the sums were these (the images date from 08:39 UTC that day). Different sums mean the images changed since then:

```
309abd80d4f67c8e0eb1a52818988670be89e122f176638331585f5c270fe9ce737263c8dfa5887c16c11da57569c466406f3b0d433c1fa136c737772c18d7da  xen44.qcow2
c06c02c8cddd95cc0430773e8b7b9929549690a312eb1a27a04ab6d0c1e62a85ea47548325615c5575267c2ef7d2551802538400fd1f4efe235aff31724c5825  xen43.qcow2
```

The original script ignores the file, so this step changes nothing for running lanes.

## 3. The build scripts and the README

```
K=/srv/qubes-lab/xenlab F=/srv/qubes-lab/xenlab-fix2
for f in build/mkimage.sh build/provision.sh README.md; do
	cp -p "$F/$f" "$K/$f.new" && mv -f "$K/$f.new" "$K/$f"
done
```

## 4. The script, last

```
K=/srv/qubes-lab/xenlab F=/srv/qubes-lab/xenlab-fix2
cp -p "$F/bin/xenlab" "$K/bin/.xenlab.new" && chmod 0755 "$K/bin/.xenlab.new" && mv -f "$K/bin/.xenlab.new" "$K/bin/xenlab"
```

The original `start` opens `run/.lock` with `>` and the new `start` and `stop` with `>>`. Both lock the same file, so a start of the old script and a start or stop of the new one stay serialized during the switch.

## 5. Check the installed kit and a running VM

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

`dmesg` now starts with `--- /srv/qubes-lab/xenlab/run/NAME/info`. Don't run `stop` or `reboot` on a lane's VM to check the install. The tests ran `list`, `ssh`, `xtf`, `dmesg` and `stop` of the new script on VMs that the original script started (TESTS.md, phase V3).

## 6. What lanes will notice

From round 1:

- `ssh`, `copy`, `xtf`, `console` and `reboot` refuse a VM whose QEMU is gone, instead of reaching whatever now listens on its old port.
- `dmesg` starts with the VM's record, exits 1 when it couldn't read `xl dmesg`, and shows the serial log from 100 lines before a crash.
- `xtf` exit 255 comes with a line on stderr that says why.
- `start` and `reboot` stop waiting when Xen or dom0 crashes while booting.
- A VM whose Xen or dom0 crashed stays halted. Before, the chipset's watchdog reset it about a minute later, and it booted again clean. VMs started before the install keep the old behaviour.
- `start` refuses with less than 10 GB free on the lab host's root file system, and refuses a `BOOT_TIMEOUT` that isn't a whole number.
- `stop` waits for a start that holds the lock, for a few seconds at most.
- New: `xenlab console NAME`, `xenlab list --running`.

From round 2:

- After a failed `reboot`, `list` shows the build the VM rebooted into, and `run/NAME/boot` has an empty `boot_id` until a boot answers again.
- `start` and `reboot` also stop waiting when GRUB loads Xen a second time (a reset), and when dom0 prints `Kernel panic - not syncing`. A crash text that a guest prints (`(dN) ...`) no longer ends a wait.
- A start whose VM was stopped and started again by someone else exits 1 with "QEMU exited" instead of reporting the other start's VM as its own.
- `dmesg` warns when `xl dmesg` answers although the serial log has a crash line since the last start or reboot.

## Rollback

`/srv/qubes-lab/xenlab-fix/ORIG/` has the original files (sha256 of `bin/xenlab`: `996e562e...`). Install them the same way, with `mv` from a temporary name, and the script last. The original script works on VMs that the new one started: round 1's tests ran its `list`, `ssh`, `copy` and `dmesg` on them, and it ignores `run/NAME/boot` and the new lines in `run/NAME/info`. `images/XENLAB.SHA512SUMS` and `images/.XENLAB.SHA512SUMS.lock` can stay. To go back to round 1 only, use `/srv/qubes-lab/xenlab-fix2/ORIG/`. Round 1's `list` and `dmesg` read the record that round 2 writes after a failed reboot (TESTS.md, phase V1).
