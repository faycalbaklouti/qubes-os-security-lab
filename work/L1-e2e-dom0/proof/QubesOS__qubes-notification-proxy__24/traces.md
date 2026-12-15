<details><summary>Build: how the tested packages were made</summary>

```
# fc44 RPMs built the way Fedora/Qubes build them: rpmbuild of rust-notification-emitter.spec.in in a
# fedora:44 container with rust-packaging (system crates; Rust 1.100.0) and qubes-utils-devel/libs 4.3.19
# from yum.qubes-os.org r4.3 vm fc44.
# Build workarounds for Fedora 44 crate packaging (not related to this project): the spec's
# "BuildRequires: qubes-utils-devel" line was dropped from the crate subpackage (installed by hand instead), and
# empty README.md files were created for crates whose packaged sources lack the README.md that their
# lib.rs include_str!()s (endi, hashbrown, ordered-stream, toml_*, winnow, zbus*). cargo test: 7 passed.
# The PR targets main (1.2.0); the template has release4.3's 1.1.2. The PR commit was cherry-picked onto
# tag v1.1.2-r4.3 (857e8adc) without conflicts:
#   bp24 = v1.1.2-r4.3 + cherry-pick of ba5b801d  -> dc12156c5c62c89ea23b7e481287046a0ab350ae
before: official qubes-notification-agent-1.1.2-1.fc44 (signed, as installed in fedora-44-xfce)
        /usr/bin/qubes-notification-proxy-client sha256 59453e84cb62b24c23acee952e48b44c045f9271a192024dc8ecd665c9d72191
after:  qubes-notification-agent-1.1.2-1.l1notifbp24.fc44.x86_64.rpm  sha256 d9279d813211df3e363e7f29b233c19ca4868deb50678851b3685ddaceeb76ec
        /usr/bin/qubes-notification-proxy-client sha256 35e73c4e5c7b678ab2e0107377d1841aaeca2e18927f1ac6f1d81682b3f0bd81
# install: throwaway template clones of fedora-44-xfce; e2e-l1-ntpl keeps the official agent, e2e-l1-ntplp gets
# rpm -Uvh --oldpackage qubes-notification-agent-1.1.2-1.l1notifbp24.fc44.x86_64.rpm; one AppVM on each.
```

</details>

<details><summary>Setup: versions and stock file hashes</summary>

```
[11:26:04] === notification-proxy#24 run; lock held by pid 876633
[11:26:04] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 
[11:26:04] dom0: qubes-notification-daemon-1.1.2-1.fc41.x86_64 xfce4-notifyd-0.9.6-1.fc41.x86_64
```

</details>

<details><summary>Before run: qube</summary>

```
[11:26:20] ##### ARM before: qube e2e-l1-nstock, template e2e-l1-ntpl: qubes-notification-agent-1.1.2-1.fc44.x86_64 59453e84cb62b24c 
[11:26:20] [before] agent before the test: active 664 0 
[11:26:21] [before] $ gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify e2e 0 '' 'L1 test 1 (before)' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
      Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Remote peer disconnected
      rc=1
[11:26:22] [before] $ gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify e2e 0 '' 'L1 test 2 (before)' 'plain notification right after' '[]' '{}' 8000
      Error: GDBus.Error:org.freedesktop.DBus.Error.NameHasNoOwner: Could not activate remote peer 'org.freedesktop.Notifications': activation request failed: unit is invalid
      rc=1
[11:26:27] [before] agent journal in e2e-l1-nstock:
      Message sent to server
      12 bytes read!
      thread 'main' (666) panicked at src/bin/notification-proxy-client.rs:356:63:
      not yet implemented
      note: run with `RUST_BACKTRACE=1` environment variable to display a backtrace
      qubes-notification-agent.service: Scheduled restart job, restart counter is at 1.
      Starting qubes-notification-agent.service...
      Started qubes-notification-agent.service.
[11:26:28] [before] agent after: active 940 1 
[11:26:30] [before] regression: normal notification 3 s later
      (uint32 2,)
      rc=0
```

</details>

<details><summary>After run: qube</summary>

```
[11:27:02] ##### ARM after: qube e2e-l1-npr, template e2e-l1-ntplp: qubes-notification-agent-1.1.2-1.l1notifbp24.fc44.x86_64 35e73c4e5c7b678a 
[11:27:02] [after] agent before the test: active 663 0 
[11:27:03] [after] $ gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify e2e 0 '' 'L1 test 1 (after)' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
      Error: GDBus.Error:org.freedesktop.DBus.Error.Failed: Notification rejected by dom0
      rc=1
[11:27:04] [after] $ gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify e2e 0 '' 'L1 test 2 (after)' 'plain notification right after' '[]' '{}' 8000
      (uint32 2,)
      rc=0
[11:27:09] [after] agent journal in e2e-l1-npr:
      Starting qubes-notification-agent.service...
      Started qubes-notification-agent.service.
      Message sent to server
      12 bytes read!
      Message sent to server
      16 bytes read!
[11:27:09] [after] agent after: active 663 0 
[11:27:11] [after] regression: normal notification 3 s later
      (uint32 3,)
      rc=0
-rw------- 1 user user 48089 Dec 12 11:26 before-frame-11.png
-rw------- 1 user user 60592 Dec 12 11:26 before-frame-12.png
-rw------- 1 user user 60592 Dec 12 11:26 before-frame-13.png
-rw------- 1 user user 48855 Dec 12 11:26 before-fullscreen.png
-rw------- 1 user user 79412 Dec 12 11:26 before-regression-fullscreen.png
[11:27:27] screensaver restored, test qubes stopped
```

</details>

