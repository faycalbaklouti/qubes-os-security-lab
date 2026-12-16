# Traces for qubes-linux-utils#157 (official, fixed and reverted receiver), ready to fold into the PR body

<details><summary>Setup: dom0 packages, test builds and the three dom0 trees</summary>

```text
== 2026-12-15T15:25:19Z host <bare-metal-A> boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd ksm 0
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
qubes-utils-libs-4.3.19-1.fc41.x86_64
ec5d4467a0fdff751c460f1d6496cae83458ca2b7af242bee53db933ce2005bd  /root/test/rpms/qubes-utils-libs-4.3.19-1.fc44.luw2fix157.x86_64.rpm
1c485867f5a626226e78ff4cad10503d1b9e1640ad523736f063009317931f0d  /root/test/rpms/qubes-utils-libs-4.3.19-1.fc44.luw2rev157.x86_64.rpm
== dom0 trees
d bad 
d bad/sub 
d ok 
d ok/sub 
d user 
d user/Desktop 
d user/.local 
d user/.local/share 
d user/.local/share/applications 
f ok/sub/f.txt 
f user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop 
l bad/sub/link x^Ay
l ok/link sub/f.txt
l user/Desktop/Terminal.desktop /root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop
```

</details>

<details><summary>Before: receiving qube with the official qubes-utils-libs 4.3.19</summary>

```text
--- stock: receiving qube has qubes-utils-libs-4.3.19-1.fc44.x86_64 e9ed46ba02597baa 
stock user: Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy
stock user: exit status: 67
stock user arrived: d . 
stock user arrived: d ./user 
stock user arrived: d ./user/.local 
stock user arrived: d ./user/.local/share 
stock user arrived: d ./user/.local/share/applications 
stock user arrived: d ./user/Desktop 
stock user arrived: f ./user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop 
stock bad: Forbidden character in file or link target. Name might look somewhat like "x_y"
stock bad: exit status: 84
stock bad arrived: d . 
stock bad arrived: d ./bad 
stock bad arrived: d ./bad/sub 
stock ok: exit status: 0
stock ok arrived: d . 
stock ok arrived: d ./ok 
stock ok arrived: d ./ok/sub 
stock ok arrived: f ./ok/sub/f.txt 
stock ok arrived: l ./ok/link sub/f.txt
```

</details>

<details><summary>After: the same qube with the commit</summary>

```text
--- fixed: receiving qube has qubes-utils-libs-4.3.19-1.fc44.luw2fix157.x86_64 b4fea269babea9ee 
fixed user: Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy
fixed user: exit status: 67
fixed user arrived: d . 
fixed user arrived: d ./user 
fixed user arrived: d ./user/.local 
fixed user arrived: d ./user/.local/share 
fixed user arrived: d ./user/.local/share/applications 
fixed user arrived: d ./user/Desktop 
fixed user arrived: f ./user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop 
fixed bad: Forbidden character in file or link target. Name might look somewhat like "bad/sub/link"
fixed bad: exit status: 84
fixed bad arrived: d . 
fixed bad arrived: d ./bad 
fixed bad arrived: d ./bad/sub 
fixed ok: exit status: 0
fixed ok arrived: d . 
fixed ok arrived: d ./ok 
fixed ok arrived: d ./ok/sub 
fixed ok arrived: f ./ok/sub/f.txt 
fixed ok arrived: l ./ok/link sub/f.txt
```

</details>

<details><summary>Reverted: the same qube with the commit reverted</summary>

```text
--- reverted: receiving qube has qubes-utils-libs-4.3.19-1.fc44.luw2rev157.x86_64 f71dfe09043022bb 
reverted user: Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy
reverted user: exit status: 67
reverted user arrived: d . 
reverted user arrived: d ./user 
reverted user arrived: d ./user/.local 
reverted user arrived: d ./user/.local/share 
reverted user arrived: d ./user/.local/share/applications 
reverted user arrived: d ./user/Desktop 
reverted user arrived: f ./user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop 
reverted bad: Forbidden character in file or link target. Name might look somewhat like "x_y"
reverted bad: exit status: 84
reverted bad arrived: d . 
reverted bad arrived: d ./bad 
reverted bad arrived: d ./bad/sub 
reverted ok: exit status: 0
reverted ok arrived: d . 
reverted ok arrived: d ./ok 
reverted ok arrived: d ./ok/sub 
reverted ok arrived: f ./ok/sub/f.txt 
reverted ok arrived: l ./ok/link sub/f.txt
```

</details>
