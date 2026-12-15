# devuan-qports

Upstream: https://codeberg.org/waterfish/devuan-qports

## Description

This repository contains **debian/** used to build qubes .deb package that allow devuan Linux to be used as an devuan
Linux template.

#### How to use
look at allinone/upstream/deb-srctar/builddeb.md

#### Provided packages

some packages details
  * qubes-libvchan-xen - libvchan library dependency
  * qubes-db-vm - qubes-db package
  * qubes-vm-utils - qubes-meminfo-writer service package
  * qubes-vm-core - Core init.d / qubes scripts
  * qubes-vm-gui - GUI agent
  * qubes-vm-qrexec - qrexec agent
  * qubes-gpg-split - The Qubes service for secure gpg separation
  * qubes-usb-proxy - passthrough USB device between qubes
  * qubes-meta-packages - Meta package that pulls everything when added to world
  * qubes-repo-templates - Repository definition for Qubes OS VM template packages
  * xen-utils-guest - Xen administrative tools - guest files

### Credit
Huge thanks to the upstream maintainers for their work on [qports](https://ayakael.net/forge/qports)

also thanks to [pipewire](https://gitlab.alpinelinux.org/alpine/aports/-/tree/master/community/pipewire)
