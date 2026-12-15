# builder-devuan

Upstream: https://codeberg.org/waterfish/builder-devuan

## Description

This repository contains an implementation of a template builder for Devuan
Linux for usage by qubes-builder. Packages are pulled from a community repo
and packaged in an RPM that is installable by QubesOS.

### Build template

Build template in Devuan excalibur host or qubes hvm/standalone.
Create a user named 'user' with sudo privileges to build the template.
Make sure /home/user have 20GB storage available.

#### fast build for test

**1) download allinone tarball and extract in any path**


copy <extracted path>/allinone/qubes-builderpack/* in /home/user make sure the folder structure is as follows:

```
/home/user
		|____localdeb/   ####put pre-built qubes .deb packages
		|____qubes-builder/
						|____...
						|____builder.conf   #copy from qubes-src/builder-devuan/
						|____qubes-src/
								|____builder-devuan/
								|____linux-template-builder/
```

**2) Set-up build environment for QubesOS template build**

```
sudo apt install debootstrap make
```

**3) Build template**

```
cd qubes-builder
sudo make linux-template-builder
```

**4) Install produced RPM on dom0**

open dom0 xfce terminal and run

```
qvm-run --pass-io <build-vm> 'cat /home/user/qubes-builder/qubes-src/linux-template-builder/rpm/noarch/qubes-template-*.rpm' > qubes-template-devuan.rpm
qvm-template install --nogpgcheck $(pwd)/qubes-template-devuan.rpm
```

#### common build

**1) download tarball or clone `builder-devuan` `linux-template-builder` `qubes-builder` repo**

```
cd /home/user
git clone https://github.com/QubesOS/qubes-builder
mkdir qubes-builder/qubes-src
cp  <path>/builder-devuan qubes-builder/qubes-src/
cp  <path>/builder-devuan/builder.conf qubes-builder/.
git clone https://github.com/QubesOS/qubes-linux-template-builder qubes-builder/qubes-src/linux-template-builder
```

**2) Set-up build environment for QubesOS template build**

```
mkdir localdeb
sudo apt install debootstrap make
```

The folder structure is as follows:

```
/home/user
		|____localdeb/   ####put pre-built qubes .deb packages
		|____qubes-builder/
						|____...
						|____builder.conf   #copy from qubes-src/builder-devuan/
						|____qubes-src/
								|____builder-devuan/
								|____linux-template-builder/
```



**3) Setup build information**

```
echo "%define _arch x86_64" >> qubes-builder/qubes-src/linux-template-builder/templates.spec
echo "4.3.0" > qubes-builder/qubes-src/linux-template-builder/version
```
If you want to build a different devuan version than default, you can modify `qubes-builder/builder.conf` on line `DIST_VM` and some dirs/files in builder-devuan  to other codename .
The above files have all been modified and can be skipped in the folder provided tarball in allinone/qubes-builderpack/.

**4) Build template**

```
cd qubes-builder
sudo make linux-template-builder
```

**5) Install produced RPM on dom0**

open dom0 xfce terminal and run

```
qvm-run --pass-io <build-vm> 'cat /home/user/qubes-builder/qubes-src/linux-template-builder/rpm/noarch/qubes-template-*.rpm' > qubes-template-devuan.rpm
qvm-template install --nogpgcheck $(pwd)/qubes-template-devuan.rpm
```

