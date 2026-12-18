# 4.1, Archlinux templates : xorg-server (21.1.1-2) breaks dependency required by qubes-vm-gui


```
[user@archlinux ~]$ sudo pacman -Suuy
:: Synchronizing package databases...
 qubes-r4.1 is up to date
 core                  137.8 KiB  48.1 KiB/s 00:03 [----------------------] 100%
 extra                1567.7 KiB   911 KiB/s 00:02 [----------------------] 100%
 community               5.8 MiB  2.77 MiB/s 00:02 [----------------------] 100%
 multilib is up to date
:: Starting full system upgrade...
resolving dependencies...
looking for conflicting packages...
error: failed to prepare transaction (could not satisfy dependencies)
:: installing xorg-server (21.1.1-2) breaks dependency 'X-ABI-VIDEODRV_VERSION=24.0' required by qubes-vm-gui
:: installing xorg-server (21.1.1-2) breaks dependency 'X-ABI-XINPUT_VERSION=24.1' required by qubes-vm-gui
[user@archlinux ~]$ 

```
