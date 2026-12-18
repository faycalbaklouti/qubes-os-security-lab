REPLACE "The test lab: a real Qubes OS 4.3.2 running on a cloud server" WITH "The test lab: Qubes OS 4.3.2 on a cloud server" because the installation details establish that the lab runs real Qubes packages.
DELETE "This page says what it is, what it can show, and what it cannot." because the section headings already say this.
DELETE " (`sys-whonix` runs `whonix-firewall 3:18.9-1`, `onion-grater 3:14.1-1`, `sdwdate 3:28.5-1`, `qubes-whonix 1:25.0-1`)" because the `sys-whonix` row in the package table lists all four versions.
DELETE " (see the note below the package table)" because the note appears above the package table and the sentence already identifies the missing updates.
REPLACE "One cloud server, an `m8i.4xlarge` instance" WITH "One `m8i.4xlarge` cloud instance" because the title already identifies the host as a cloud server.
REPLACE "As a virtual machine under QEMU/KVM with nested virtualisation" WITH "As a QEMU/KVM guest with nested virtualisation" because both phrases describe the same setup.
REPLACE "so the primary VM is never put at risk" WITH "to protect the primary VM" because the shorter phrase explains why the tests use isolated clones.
REPLACE "Verified package versions on the live system. The newest record of the `dom0` packages is" WITH "The latest live `dom0` package checks are in" because the traces establish where the versions were verified.
DELETE "The `qubes-guid` of `qubes-gui-daemon-4.3.20-1.fc41` and the binaries of `qubes-db-4.3.4-1.fc41` were run from temporary directories, not installed." because the next paragraph gives both package versions, the temporary-directory runs and their trace links.
REPLACE "and this lab has not installed them. No live test in this repository ran with those packages installed, except that" WITH "but no live test in this repository used them as installed packages." because the following sentence describes a temporary binary run, not an exception to the installation status.
REPLACE "did the same temporary-directory run for" WITH "repeated that run for" because the preceding sentence already specifies the temporary directory.
REPLACE "The four system qubes that were already running" WITH "The four running system qubes" because the preceding sentence establishes the time of the restore.
REPLACE "keep the lab-built daemon until they are next restarted." WITH "keep the lab-built daemon until their next restart." because the shorter wording preserves the restart condition.
REPLACE "acquires an exclusive `flock` on a lock file next to the console socket before calling" WITH "takes an exclusive `flock` on a file beside the console socket before calling" because `flock` already identifies the file's purpose.
REPLACE "to stay well below the Linux 4,096-byte canonical TTY line limit" WITH "to stay below Linux's 4,096-byte canonical TTY line limit" because the stated chunk size makes the margin clear.
REPLACE "Packet captures are taken with `tcpdump` inside `sys-net` (`eth0`)." WITH "`tcpdump` captures packets in `sys-net` (`eth0`)." because the active verb removes unnecessary words.
REPLACE "The scripts in [`scripts/`](../scripts/):" WITH "In [`scripts/`](../scripts/):" because the table already labels the script column.
REPLACE "The scripts use fixed paths of the lab host and are published to show how the lab was built. They are not a turnkey installer." WITH "The scripts document the lab setup and use fixed host paths. They are not a turnkey installer." because this keeps both the purpose and the portability limit.
REPLACE "That setting belongs to the lab only; it is not what Qubes ships." WITH "Qubes does not ship this lab setting." because both clauses make the same distinction.
REPLACE "physical Wi-Fi cards, physical USB controllers" WITH "physical Wi-Fi cards and USB controllers" because both examples share the same hardware qualifier.
