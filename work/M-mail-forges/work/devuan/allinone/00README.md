# Allinone Release and Issue tracking
Upstream: https://codeberg.org/waterfish/allinone

## Description

This repository contains **Release and Issue tracking** of `devuan-qports` and `builder-devuan` for
usage by qubes-builder.

### Current state

This project is in the experimental stage and is unstable. Please use it only for testing and non-critical activities.

Built devuan template have **default user and root passwd** : devuan

You need to run the following command to add the qubes openrc service under /etc/init.d/ to autostart:

```
rc-update add qubesservicename default
```
The built template has only the basic autostart service and minimal package

### Issue tracking

1.The following use cases are still not supported :

**sys-net service VM** :After multiple attempts, the function still does not work😢: it cannot connect/disconnect wifi through the desktop nmapplet
nmapplet multiple buttons are gray unusable.Need more help😢.

~~sys-firewall service VM~~ :Other openrc-based distributions such as apline Linux can refer to .openrc in Changlog to implement this feature.
Probably bad writing, sorry.

~~pipewire-qubes:no sound in appvm~~ :just work.

2.List of tested/supported packages :
 * qubes-input-proxy-sender
 * qubes-core-agent-thunar
 * qubes-core-agent-networking
 * qubes-usb-proxy
 * qubes-core-agent
 * qubes-gui-agent

service vm like sys-firewall based on  devuan template are available.

Qubes integrations such as clipboard/file copying are available.

The GUI interface can be displayed on dom0.

AppVM connected to the sys-firewall can connect to the network normally.

3.View allinone/changlog file for changlog log

4.View allinone/qubes-builderpack/alldeb/packchanglog file for pack/build log

### The yet-to-be-implemented list

Thus the following use cases are still not supported / tested:
 * sys-net service VM
 * `qubes-vm-kernel-support` Not adapted for use on Alpine yet, due to it providing a Dracut module. In most cases, it is not necessary as Qubes provides the kernel.
   This package is only neccessary when VM uses its own kernel, thus a hook is added to Dracut to generate the initrd for use within qubes.

#### Introduction

This repository was created because I wanted to run Devuan on Qubes OS. While searching the community [forum](https://forum.qubes-os.org/), I was pleased to find this thread: [alpine-linux-template-non-official-available-for-testing](https://forum.qubes-os.org/t/alpine-linux-template-non-official-available-for-testing/20595). After checking some information on Google, I found the developer's repository might be usable (Alpine Linux uses OpenRC), so I began trying to make a Devuan-with-OpenRC template.
I am not a professional developer; many topics—such as Debian packaging and build workflows—are things I learned recently. For questions I consult AI or Google, and my code edits may be rough or unpolished. If the built template and Qubes packages do not match the functionality of the official Debian templates, I apologize. Contributions and guidance from experienced users and developers are welcome—thank you.

Special thanks 😇 to the upstream developers' work: [qubes-builder-alpine](https://ayakael.net/forge/qubes-builder-alpine) and [qports](https://ayakael.net/forge/qports).

Thanks 😇 also to the Qubes OS project for providing the Debian template build tools: [qubes-builder-debian](https://github.com/QubesOS/qubes-builder-debian) and Debian packaging resources.

#### Details

Describe things as thoroughly as possible to help other users understand quickly.

**1) builder-devuan**

Quick build reference: builder-devuan/01README.md — fast build for test

[builder-devuan](https://codeberg.org/waterfish/builder-devuan) into qubes-builder/qubes-src/builder-devuan/ as build material for qubes-builder. It sets up a chroot environment and installs Qubes packages.

You may wonder about the instructions in builder-devuan/01README.md:

```
Build template in Devuan excalibur host or qubes hvm/standalone.
Create a user named 'user' with sudo privileges to build the template.
Make sure /home/user have 20GB storage available.
```

At first I thought a standalone install with Qubes packages would provide integration features such as clipboard/file copy for testing (it does not). Install the Devuan HVM following the Debian-template-style installation/configuration (usernames, etc.). During template build and debugging, builder-devuan/ and linux-template-builder/ use absolute paths for variables such as:

```
/home/user/localdeb
/home/user/qubes-builder/qubes-src/builder-devuan/
/home/user/qubes-builder/qubes-src/linux-template-builder/
```

directory layout:

```
/home/user
    |____localdeb/      #### put pre-built Qubes .deb packages
    |____qubes-builder/
            |____...
            |____builder.conf  # copy from qubes-src/builder-devuan/
            |____qubes-src/
                  |____builder-devuan/
                  |____linux-template-builder/
```

To reduce hassle, create a user named user on your Devuan host or HVM and give it sudo privileges for building the template, and ensure /home/user has at least 20 GB available.

```
cd qubes-builder
sudo make linux-template-builder
```

**2) devuan-qports**

```
[devuan-qports](https://codeberg.org/waterfish/devuan-qports) = debian/ in upstream/deb-srctar/needdevuan-qports/
            + modified [qports](https://ayakael.net/forge/qports)
```

devuan-qports is based on [qports](https://ayakael.net/forge/qports). It modifies the Qubes Debian package sources (debian/) and adds OpenRC services and patches from qports and me to make the packages suitable for a Devuan template. Since Devuan repositories may provide older versions of some packages (e.g., OpenRC, BusyBox), some qports options might not be supported and require adjustments. The main differences can be observed by comparing a Devuan Excalibur XFCE standalone installation on a Qubes machine with the official Debian template.

See devuan-qports/02README.md and allinone/upstream/deb-srctar/buildeb.md for usage instructions.

For Debian packaging reference, see the [Debian wiki](https://www.debian.org/doc/manuals/debmake-doc/).

#### Notes

**1) allinone/qubes-builderpack/alldeb**

Contains .deb packages for testing:
- base/     core package set required for integration into Qubes OS templates
- base-gui/ core GUI-related package set required for Qubes OS templates
- dev/      dev package needed for build deb(base+base-gui and...) for usage by devuan template
- notest/   not fully tested
- nowork/   non-functional
- work/     tested and functional
- other/    all built .deb at release time(**including notest and nowork packages!**)

The debs included in base and base-gui:

```
localdeb = base + base-gui
```

**2) allinone/qubes-builderpack/localdeb**

Contains the .deb packages used to build the Devuan template.

**3) allinone/qubes-builderpack/qubes-builder**

Includes a qubes-builder v1 package with the other components under qubes-src (builder-devuan and linux-template-builder) included, ready for template building.

Quick build reference: builder-devuan/01README.md — fast build for test

The default template built is Excalibur, similar to debian-minimal-template. alldeb/work/ provides additional tested packages such as qubes-core-agent-thunar.

## PGP public key fingerprint

**PGP key fingerprint:** 5D02 5B36 3774 F244 B5B3  7E17 CFAE 4982 F643 9F05

Please verify the fingerprint above against the fingerprint of the imported public key, checking each group, to confirm the signature was produced by my key.

#### Issues, recommendations and proposals
**To report an issue or share a recommendation**

Go [here](https://codeberg.org/waterfish/allinone/issues)
