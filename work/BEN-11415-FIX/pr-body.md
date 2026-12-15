Kernel and Xen updates on R4.4 print repeated GRUB deprecation warnings when Anti Evil Maid is installed. The warnings come from `19_linux_xen_tboot` in this repository, which picks the Xen files and kernels one at a time with the deprecated `version_find_latest`. GRUB 2.12 deprecated that helper and the two it calls. GRUB 2.14 removed all three, so the script will make `grub2-mkconfig` fail there. The issue title names linux-pvgrub2, but that package isn't involved.

The script now sorts the Xen list and the kernel list once with `version_sort` and loops over the result, as `20_linux_xen` in GRUB does. While sorting, the script marks names so that `.old` files stay after their counterparts and the X.Y alias of Xen stays after the full version. And `tac` reverses the lists, because GRUB 2.06 ignores `-r`. In the order tests, the file names that Qubes packages install kept their order. An unversioned `xen.gz` now comes last. No Qubes package installs that name.

I built the RPM from this branch and installed it with dnf on R4.4 and R4.3, in KVM virtual machines. On R4.4, `grub2-mkconfig` and a kernel reinstall each printed 30 deprecation warnings with the shipped package and none with the fix. With the three helpers deleted from a copy of the GRUB 2.12 library, `grub2-mkconfig` failed with the shipped package and wrote an unchanged `grub.cfg` with the fix. On both releases, the generated `grub.cfg` was byte-identical with either package for the installed `/boot` and six test layouts. R4.3 has GRUB 2.06, where neither package printed these warnings. I couldn't test an AEM boot on TPM and TXT hardware. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2463613b56dfd2e5c796afce4f283867abef7ca1/proofs/QubesOS__qubes-antievilmaid__grub-version-sort/README.md

<details><summary>Before: R4.4 with the shipped package</summary>

```
$ cat /etc/qubes-release
Qubes release 4.4.1 (Rdevel)
$ rpm -q anti-evil-maid grub2-tools
anti-evil-maid-4.2.1-1.1.fc41.noarch
grub2-tools-2.12-1.5.fc41.x86_64
$ sha256sum /etc/grub.d/19_linux_xen_tboot
ff12baec706606d7654f5cf88b552a6fbb58bba2c2956ae82abf3cdca7570596  /etc/grub.d/19_linux_xen_tboot
$ grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tee shipped/grub2-mkconfig.log
Generating grub configuration file ...
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Adding boot menu entry for UEFI Firmware Settings ...
done
$ grep -o 'is deprecated' shipped/grub2-mkconfig.log | wc -l
30
$ sha256sum /boot/grub2/grub.cfg
1f4027c507610d8d1d1398d5a6b6ce7fa9359f997771cfc86699698b22e1adc4  /boot/grub2/grub.cfg

$ qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y kernel-6.18.66-2.qubes.33.fc41 2>&1 | tee shipped/kernel-reinstall.log
Using sys-firewall as UpdateVM for Dom0
Downloading packages. This may take a while...
Updating and loading repositories:
 Fedora 41 - x86_64 - Updates           100% |   6.9 KiB/s |   3.7 KiB |  00m01s
 Qubes Host Repository (updates-testing 100% |   6.3 KiB/s |   3.4 KiB |  00m01s
 Qubes Host Repository (updates)        100% |   6.0 KiB/s |   3.3 KiB |  00m01s
 Fedora 41 - x86_64                     100% |  10.1 KiB/s |   3.8 KiB |  00m00s
Repositories loaded.
Package             Arch   Version                      Repository                      Size
Reinstalling:
 kernel             x86_64 1000:6.18.66-2.qubes.33.fc41 qubes-dom0-current-testing  44.2 MiB
   replacing kernel x86_64 1000:6.18.66-2.qubes.33.fc41 <unknown>                   44.2 MiB

Transaction Summary:
 Reinstalling:       1 package
 Replacing:          1 package

Total size of inbound packages is 15 MiB. Need to download 0 B.
After this operation, 0 B extra will be used (install 44 MiB, remove 44 MiB).
The operation will only download packages for the transaction.
[1/1] kernel-1000:6.18.66-2.qubes.33.fc 100% |   0.0   B/s |   0.0   B |  00m00s
>>> Already downloaded
--------------------------------------------------------------------------------
[1/1] Total                             100% |   0.0   B/s |   0.0   B |  00m00s
Complete!
Updating and loading repositories:
 Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
Repositories loaded.
Package             Arch   Version                      Repository             Size
Reinstalling:
 kernel             x86_64 1000:6.18.66-2.qubes.33.fc41 qubes-dom0-cached  44.2 MiB
   replacing kernel x86_64 1000:6.18.66-2.qubes.33.fc41 qubes-dom0-cached  44.2 MiB

Transaction Summary:
 Reinstalling:       1 package
 Replacing:          1 package

Total size of inbound packages is 15 MiB. Need to download 15 MiB.
After this operation, 0 B extra will be used (install 44 MiB, remove 44 MiB).
[1/1] kernel-1000:6.18.66-2.qubes.33.fc 100% | 163.4 MiB/s |  14.5 MiB |  00m00s
--------------------------------------------------------------------------------
[1/1] Total                             100% | 163.4 MiB/s |  14.5 MiB |  00m00s
Running transaction
[1/4] Verify package files              100% |  14.0   B/s |   1.0   B |  00m00s
[2/4] Prepare transaction               100% |  10.0   B/s |   2.0   B |  00m00s
[3/4] Reinstalling kernel-1000:6.18.66- 100% | 990.0   B/s | 100.0   B |  00m00s
[4/4] Removing kernel-1000:6.18.66-2.qu 100% |   0.0   B/s |   6.0   B |  00m42s
>>> Running %posttrans scriptlet: kernel-1000:6.18.66-2.qubes.33.fc41.x86_64    
>>> Finished %posttrans scriptlet: kernel-1000:6.18.66-2.qubes.33.fc41.x86_64   
>>> Scriptlet output:                                                           
>>> Generating grub configuration file ...                                      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Adding boot menu entry for UEFI Firmware Settings ...                       
>>> done                                                                        
>>>                                                                             
Complete!
Restart the system to finish applying updates of: kernel
$ grep -o 'is deprecated' shipped/kernel-reinstall.log | wc -l
30
```

</details>

<details><summary>After: R4.4 with the fix</summary>

```
$ sha256sum /root/aem-grub-test/fix2.rpm
3fa6cf19d41013bfa7b07b4958f528bd0534e0698846ace25ae131a83c6708c5  /root/aem-grub-test/fix2.rpm
$ dnf --disablerepo='*' upgrade -y /root/aem-grub-test/fix2.rpm 2>&1 | tee fix/dnf-upgrade.log
Updating and loading repositories:
Repositories loaded.
Package                     Arch   Version           Repository        Size
Upgrading:
 anti-evil-maid             noarch 4.2.1-1.1.fc41.t3 @commandline  79.4 KiB
   replacing anti-evil-maid noarch 4.2.1-1.1.fc41    @commandline  79.0 KiB

Transaction Summary:
 Upgrading:          1 package
 Replacing:          1 package

Total size of inbound packages is 36 KiB. Need to download 0 B.
After this operation, 444 B extra will be used (install 79 KiB, remove 79 KiB).
Running transaction
[1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
[2/4] Prepare transaction               100% |   9.0   B/s |   2.0   B |  00m00s
[3/4] Upgrading anti-evil-maid-0:4.2.1- 100% |   1.1 KiB/s |  83.3 KiB |  01m16s
>>> Running %post scriptlet: anti-evil-maid-0:4.2.1-1.1.fc41.t3.noarch          
>>> Finished %post scriptlet: anti-evil-maid-0:4.2.1-1.1.fc41.t3.noarch         
>>> Scriptlet output:                                                           
>>> Generating grub configuration file ...                                      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Adding boot menu entry for UEFI Firmware Settings ...                       
>>> done                                                                        
>>>                                                                             
[4/4] Removing anti-evil-maid-0:4.2.1-1 100% |  12.0   B/s |  24.0   B |  00m02s
Warning: skipped OpenPGP checks for 1 package from repository: @commandline
Complete!
$ grep -o 'is deprecated' fix/dnf-upgrade.log | wc -l
0
$ rpm -V anti-evil-maid
$ rpm -q anti-evil-maid grub2-tools
anti-evil-maid-4.2.1-1.1.fc41.t3.noarch
grub2-tools-2.12-1.5.fc41.x86_64
$ sha256sum /etc/grub.d/19_linux_xen_tboot
b1f1b71639f7bb5c6ee379b8daaceb5c642dc90430b09897b487e4eaee96c70e  /etc/grub.d/19_linux_xen_tboot
$ grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tee fix/grub2-mkconfig.log
Generating grub configuration file ...
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Adding boot menu entry for UEFI Firmware Settings ...
done
$ grep -o 'is deprecated' fix/grub2-mkconfig.log | wc -l
0
$ sha256sum /boot/grub2/grub.cfg
1f4027c507610d8d1d1398d5a6b6ce7fa9359f997771cfc86699698b22e1adc4  /boot/grub2/grub.cfg

$ qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y kernel-6.18.66-2.qubes.33.fc41 2>&1 | tee fix/kernel-reinstall.log
Using sys-firewall as UpdateVM for Dom0
Downloading packages. This may take a while...
Updating and loading repositories:
 Fedora 41 - x86_64 - Updates           100% |   7.8 KiB/s |   3.7 KiB |  00m00s
 Qubes Host Repository (updates-testing 100% |   7.1 KiB/s |   3.4 KiB |  00m00s
 Qubes Host Repository (updates)        100% |   6.8 KiB/s |   3.3 KiB |  00m00s
 Fedora 41 - x86_64                     100% |   9.0 KiB/s |   3.8 KiB |  00m00s
Repositories loaded.
Package             Arch   Version                      Repository                      Size
Reinstalling:
 kernel             x86_64 1000:6.18.66-2.qubes.33.fc41 qubes-dom0-current-testing  44.2 MiB
   replacing kernel x86_64 1000:6.18.66-2.qubes.33.fc41 <unknown>                   44.2 MiB

Transaction Summary:
 Reinstalling:       1 package
 Replacing:          1 package

Total size of inbound packages is 15 MiB. Need to download 0 B.
After this operation, 0 B extra will be used (install 44 MiB, remove 44 MiB).
The operation will only download packages for the transaction.
[1/1] kernel-1000:6.18.66-2.qubes.33.fc 100% |   0.0   B/s |   0.0   B |  00m00s
>>> Already downloaded
--------------------------------------------------------------------------------
[1/1] Total                             100% |   0.0   B/s |   0.0   B |  00m00s
Complete!
Updating and loading repositories:
 Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
Repositories loaded.
Package             Arch   Version                      Repository             Size
Reinstalling:
 kernel             x86_64 1000:6.18.66-2.qubes.33.fc41 qubes-dom0-cached  44.2 MiB
   replacing kernel x86_64 1000:6.18.66-2.qubes.33.fc41 qubes-dom0-cached  44.2 MiB

Transaction Summary:
 Reinstalling:       1 package
 Replacing:          1 package

Total size of inbound packages is 15 MiB. Need to download 15 MiB.
After this operation, 0 B extra will be used (install 44 MiB, remove 44 MiB).
[1/1] kernel-1000:6.18.66-2.qubes.33.fc 100% | 188.8 MiB/s |  14.5 MiB |  00m00s
--------------------------------------------------------------------------------
[1/1] Total                             100% | 188.8 MiB/s |  14.5 MiB |  00m00s
Running transaction
[1/4] Verify package files              100% |  50.0   B/s |   1.0   B |  00m00s
[2/4] Prepare transaction               100% |  12.0   B/s |   2.0   B |  00m00s
[3/4] Reinstalling kernel-1000:6.18.66- 100% | 621.0   B/s | 100.0   B |  00m00s
[4/4] Removing kernel-1000:6.18.66-2.qu 100% |   0.0   B/s |   6.0   B |  00m40s
>>> Running %posttrans scriptlet: kernel-1000:6.18.66-2.qubes.33.fc41.x86_64    
>>> Finished %posttrans scriptlet: kernel-1000:6.18.66-2.qubes.33.fc41.x86_64   
>>> Scriptlet output:                                                           
>>> Generating grub configuration file ...                                      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Adding boot menu entry for UEFI Firmware Settings ...                       
>>> done                                                                        
>>>                                                                             
Complete!
Restart the system to finish applying updates of: kernel
$ grep -o 'is deprecated' fix/kernel-reinstall.log | wc -l
0
```

</details>

<details><summary>Again: R4.4 after going back to the shipped package</summary>

```
$ rpm -K /var/lib/qubes/updates/rpm/anti-evil-maid-4.2.1-1.1.fc41.noarch.rpm
/var/lib/qubes/updates/rpm/anti-evil-maid-4.2.1-1.1.fc41.noarch.rpm: digests signatures OK
$ dnf --disablerepo='*' downgrade -y /var/lib/qubes/updates/rpm/anti-evil-maid-4.2.1-1.1.fc41.noarch.rpm 2>&1 | tee shipped-again/dnf-downgrade.log
Updating and loading repositories:
Repositories loaded.
Package                     Arch   Version           Repository        Size
Downgrading:
 anti-evil-maid             noarch 4.2.1-1.1.fc41    @commandline  79.0 KiB
   replacing anti-evil-maid noarch 4.2.1-1.1.fc41.t3 @commandline  79.4 KiB

Transaction Summary:
 Replacing:          1 package
 Downgrading:        1 package

Total size of inbound packages is 36 KiB. Need to download 0 B.
After this operation, 444 B will be freed (install 79 KiB, remove 79 KiB).
Running transaction
[1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
[2/4] Prepare transaction               100% |  10.0   B/s |   2.0   B |  00m00s
[3/4] Downgrading anti-evil-maid-0:4.2. 100% |   1.0   B/s | 100.0   B |  01m09s
>>> Running %post scriptlet: anti-evil-maid-0:4.2.1-1.1.fc41.noarch             
>>> Finished %post scriptlet: anti-evil-maid-0:4.2.1-1.1.fc41.noarch            
>>> Scriptlet output:                                                           
>>> Generating grub configuration file ...                                      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Warning: version_test_numeric() is deprecated. Use version_sort() instead.  
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Warning: version_find_latest() is deprecated. Use version_sort() instead.   
>>> Warning: version_test_gt() is deprecated. Use version_sort() instead.       
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img      
>>> Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64             
>>> Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img      
>>> Adding boot menu entry for UEFI Firmware Settings ...                       
>>> done                                                                        
>>>                                                                             
[4/4] Removing anti-evil-maid-0:4.2.1-1 100% |  15.0   B/s |  24.0   B |  00m02s
Warning: skipped OpenPGP checks for 1 package from repository: @commandline
Complete!
$ grep -o 'is deprecated' shipped-again/dnf-downgrade.log | wc -l
30
$ rpm -V anti-evil-maid
$ rpm -q anti-evil-maid grub2-tools
anti-evil-maid-4.2.1-1.1.fc41.noarch
grub2-tools-2.12-1.5.fc41.x86_64
$ sha256sum /etc/grub.d/19_linux_xen_tboot
ff12baec706606d7654f5cf88b552a6fbb58bba2c2956ae82abf3cdca7570596  /etc/grub.d/19_linux_xen_tboot
$ grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tee shipped-again/grub2-mkconfig.log
Generating grub configuration file ...
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Warning: version_test_numeric() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Warning: version_find_latest() is deprecated. Use version_sort() instead.
Warning: version_test_gt() is deprecated. Use version_sort() instead.
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Adding boot menu entry for UEFI Firmware Settings ...
done
$ grep -o 'is deprecated' shipped-again/grub2-mkconfig.log | wc -l
30
$ sha256sum /boot/grub2/grub.cfg
1f4027c507610d8d1d1398d5a6b6ce7fa9359f997771cfc86699698b22e1adc4  /boot/grub2/grub.cfg
```

</details>

<details><summary>R4.4: seven /boot layouts with each package (the one without Xen fails with both, as on main)</summary>

```
$ for l in $(ls /boot/aem-grub-test); do echo "$l: $(ls /boot/aem-grub-test/$l | grep -v -x grub2 | tr "\n" " ")"; done
alias: config-6.18.66-1.qubes.32.fc41.x86_64 config-6.18.66-2.qubes.33.fc41.x86_64 initramfs-6.18.66-1.qubes.32.fc41.x86_64.img initramfs-6.18.66-2.qubes.33.fc41.x86_64.img vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 xen-4.22.0.config xen-4.22.0.gz xen-4.22.gz 
debug-xen: config-6.18.66-1.qubes.32.fc41.x86_64 config-6.18.66-2.qubes.33.fc41.x86_64 initramfs-6.18.66-1.qubes.32.fc41.x86_64.img initramfs-6.18.66-2.qubes.33.fc41.x86_64.img vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 xen-4.22.0.config xen-4.22.0~debug.config xen-4.22.0~debug.gz xen-4.22.0.gz xen-4.22.gz 
five-kernels: config-6.18.66-1.qubes.32.fc41.x86_64 config-6.18.66-2.qubes.33.fc41.x86_64 config-6.6.110-1.qubes.fc41.x86_64 config-7.3.1-1.qubes.30.fc41.x86_64 config-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64 initramfs-6.18.66-1.qubes.32.fc41.x86_64.img initramfs-6.18.66-2.qubes.33.fc41.x86_64.img initramfs-6.6.110-1.qubes.fc41.x86_64.img initramfs-7.3.1-1.qubes.30.fc41.x86_64.img initramfs-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64.img vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 vmlinuz-6.6.110-1.qubes.fc41.x86_64 vmlinuz-7.3.1-1.qubes.30.fc41.x86_64 vmlinuz-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64 xen-4.22.0.config xen-4.22.0.gz xen-4.22.gz 
no-xen: config-6.18.66-1.qubes.32.fc41.x86_64 config-6.18.66-2.qubes.33.fc41.x86_64 initramfs-6.18.66-1.qubes.32.fc41.x86_64.img initramfs-6.18.66-2.qubes.33.fc41.x86_64.img vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 
old-kernel: config-6.18.66-1.qubes.32.fc41.x86_64 config-6.18.66-2.qubes.33.fc41.x86_64 config-6.18.66-2.qubes.33.fc41.x86_64.old initramfs-6.18.66-1.qubes.32.fc41.x86_64.img initramfs-6.18.66-2.qubes.33.fc41.x86_64.img vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 vmlinuz-6.18.66-2.qubes.33.fc41.x86_64.old xen-4.22.0.config xen-4.22.0.gz xen-4.22.gz 
two-xen: config-6.18.66-1.qubes.32.fc41.x86_64 config-6.18.66-2.qubes.33.fc41.x86_64 initramfs-6.18.66-1.qubes.32.fc41.x86_64.img initramfs-6.18.66-2.qubes.33.fc41.x86_64.img vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 xen-4.17.5.config xen-4.17.5.gz xen-4.17.gz xen-4.22.0.config xen-4.22.0.gz xen-4.22.gz 
xen-old: config-6.18.66-1.qubes.32.fc41.x86_64 config-6.18.66-2.qubes.33.fc41.x86_64 initramfs-6.18.66-1.qubes.32.fc41.x86_64.img initramfs-6.18.66-2.qubes.33.fc41.x86_64.img vmlinuz-6.18.66-1.qubes.32.fc41.x86_64 vmlinuz-6.18.66-2.qubes.33.fc41.x86_64 xen-4.22.0.config xen-4.22.0.gz xen-4.22.0.gz.old xen-4.22.gz 

$ for l in $(ls /boot/aem-grub-test); do unshare -m --propagation private sh -c "mount --bind /boot/aem-grub-test/$l /boot && grub2-mkconfig -o shipped/$l.cfg" > shipped/$l.log 2>&1; echo "$l: exit status $?, $(grep -o "is deprecated" shipped/$l.log | wc -l) deprecation warnings"; done
alias: exit status 0, 30 deprecation warnings
debug-xen: exit status 0, 60 deprecation warnings
five-kernels: exit status 0, 102 deprecation warnings
no-xen: exit status 1, 0 deprecation warnings
old-kernel: exit status 0, 48 deprecation warnings
two-xen: exit status 0, 78 deprecation warnings
xen-old: exit status 0, 44 deprecation warnings

$ for l in $(ls /boot/aem-grub-test); do unshare -m --propagation private sh -c "mount --bind /boot/aem-grub-test/$l /boot && grub2-mkconfig -o fix/$l.cfg" > fix/$l.log 2>&1; echo "$l: exit status $?, $(grep -o "is deprecated" fix/$l.log | wc -l) deprecation warnings"; done
alias: exit status 0, 0 deprecation warnings
debug-xen: exit status 0, 0 deprecation warnings
five-kernels: exit status 0, 0 deprecation warnings
no-xen: exit status 1, 0 deprecation warnings
old-kernel: exit status 0, 0 deprecation warnings
two-xen: exit status 0, 0 deprecation warnings
xen-old: exit status 0, 0 deprecation warnings

$ for l in $(ls /boot/aem-grub-test); do f=$l.cfg; [ -e shipped/$f ] || f=$l.cfg.new; if cmp -s shipped/$f fix/$f; then echo "$f: identical, $(wc -c < fix/$f) bytes"; else echo "$f: DIFFERENT"; fi; done
alias.cfg: identical, 26465 bytes
debug-xen.cfg: identical, 37641 bytes
five-kernels.cfg: identical, 52926 bytes
no-xen.cfg.new: identical, 5138 bytes
old-kernel.cfg: identical, 35411 bytes
two-xen.cfg: identical, 44467 bytes
xen-old.cfg: identical, 33747 bytes

$ for l in $(ls /boot/aem-grub-test); do unshare -m --propagation private sh -c "mount --bind /boot/aem-grub-test/$l /boot && grub2-mkconfig -o shipped-again/$l.cfg" > shipped-again/$l.log 2>&1; echo "$l: exit status $?, $(grep -o "is deprecated" shipped-again/$l.log | wc -l) deprecation warnings"; done
alias: exit status 0, 30 deprecation warnings
debug-xen: exit status 0, 60 deprecation warnings
five-kernels: exit status 0, 102 deprecation warnings
no-xen: exit status 1, 0 deprecation warnings
old-kernel: exit status 0, 48 deprecation warnings
two-xen: exit status 0, 78 deprecation warnings
xen-old: exit status 0, 44 deprecation warnings

$ for l in $(ls /boot/aem-grub-test); do f=$l.cfg; [ -e shipped/$f ] || f=$l.cfg.new; if cmp -s shipped/$f shipped-again/$f; then echo "$f: identical, $(wc -c < shipped-again/$f) bytes"; else echo "$f: DIFFERENT"; fi; done
alias.cfg: identical, 26465 bytes
debug-xen.cfg: identical, 37641 bytes
five-kernels.cfg: identical, 52926 bytes
no-xen.cfg.new: identical, 5138 bytes
old-kernel.cfg: identical, 35411 bytes
two-xen.cfg: identical, 44467 bytes
xen-old.cfg: identical, 33747 bytes
```

</details>

<details><summary>R4.4: the three helpers deleted from a copy of the GRUB 2.12 library, standing in for GRUB 2.14</summary>

```
$ sed -e '/^version_test_numeric ()/,/^}/d; /^version_test_gt ()/,/^}/d; /^version_find_latest ()/,/^}/d' /usr/share/grub/grub-mkconfig_lib > lib-without-helpers
$ grep -c -E '^version_(test_numeric|test_gt|find_latest) [(][)]' /usr/share/grub/grub-mkconfig_lib lib-without-helpers
/usr/share/grub/grub-mkconfig_lib:3
lib-without-helpers:0
$ unshare -m --propagation private sh -c "mount --bind /root/aem-grub-test/v/lib-without-helpers /usr/share/grub/grub-mkconfig_lib && grub2-mkconfig -o sim/shipped.cfg"
Generating grub configuration file ...
/etc/grub.d/19_linux_xen_tboot: line 222: version_find_latest: command not found
[exit status 127]
$ ls sim/shipped.cfg*
sim/shipped.cfg.new

$ unshare -m --propagation private sh -c "mount --bind /root/aem-grub-test/v/lib-without-helpers /usr/share/grub/grub-mkconfig_lib && grub2-mkconfig -o sim/fix.cfg"
Generating grub configuration file ...
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-2.qubes.33.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-2.qubes.33.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.66-1.qubes.32.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.66-1.qubes.32.fc41.x86_64.img
Adding boot menu entry for UEFI Firmware Settings ...
done
$ cmp sim/fix.cfg /boot/grub2/grub.cfg && echo identical
identical
```

</details>

<details><summary>R4.3 (GRUB 2.06): shipped package, fix, shipped package again (the fgrep lines come from scripts that GRUB ships)</summary>

```
$ cat /etc/qubes-release
Qubes release 4.3.2 (R4.3)
$ rpm -q anti-evil-maid grub2-tools
anti-evil-maid-4.2.1-1.fc41.noarch
grub2-tools-2.06-8.fc41.x86_64
$ sha256sum /etc/grub.d/19_linux_xen_tboot
ff12baec706606d7654f5cf88b552a6fbb58bba2c2956ae82abf3cdca7570596  /etc/grub.d/19_linux_xen_tboot
$ grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tee shipped/grub2-mkconfig.log
Generating grub configuration file ...
Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
fgrep: warning: fgrep is obsolescent; using grep -F
Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img
fgrep: warning: fgrep is obsolescent; using grep -F
fgrep: warning: fgrep is obsolescent; using grep -F
Adding boot menu entry for UEFI Firmware Settings ...
done
$ grep -o 'is deprecated' shipped/grub2-mkconfig.log | wc -l
0
$ sha256sum /boot/grub2/grub.cfg
7b841012f0336453643d7724eb52b5179e55ac20897eeab17819eb31cc296fef  /boot/grub2/grub.cfg

$ sha256sum /root/aem-grub-test/fix2.rpm
3fa6cf19d41013bfa7b07b4958f528bd0534e0698846ace25ae131a83c6708c5  /root/aem-grub-test/fix2.rpm
$ dnf --disablerepo='*' upgrade -y /root/aem-grub-test/fix2.rpm 2>&1 | tee fix/dnf-upgrade.log
Updating and loading repositories:
Repositories loaded.
Package                     Arch   Version           Repository        Size
Upgrading:
 anti-evil-maid             noarch 4.2.1-1.1.fc41.t3 @commandline  79.4 KiB
   replacing anti-evil-maid noarch 4.2.1-1.fc41      @commandline  79.0 KiB

Transaction Summary:
 Upgrading:          1 package
 Replacing:          1 package

Total size of inbound packages is 36 KiB. Need to download 0 B.
After this operation, 444 B extra will be used (install 79 KiB, remove 79 KiB).
Running transaction
[1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
[2/4] Prepare transaction               100% |  15.0   B/s |   2.0   B |  00m00s
[3/4] Upgrading anti-evil-maid-0:4.2.1- 100% |   1.2 KiB/s |  83.3 KiB |  01m07s
>>> Running %post scriptlet: anti-evil-maid-0:4.2.1-1.1.fc41.t3.noarch          
>>> Finished %post scriptlet: anti-evil-maid-0:4.2.1-1.1.fc41.t3.noarch         
>>> Scriptlet output:                                                           
>>> Generating grub configuration file ...                                      
>>> Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img         
>>> Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img         
>>> Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img         
>>> Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img         
>>> Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img         
>>> fgrep: warning: fgrep is obsolescent; using grep -F                         
>>> Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img         
>>> fgrep: warning: fgrep is obsolescent; using grep -F                         
>>> fgrep: warning: fgrep is obsolescent; using grep -F                         
>>> Adding boot menu entry for UEFI Firmware Settings ...                       
>>> done                                                                        
>>>                                                                             
[4/4] Removing anti-evil-maid-0:4.2.1-1 100% |  16.0   B/s |  24.0   B |  00m01s
Warning: skipped OpenPGP checks for 1 package from repository: @commandline
Complete!
$ grep -o 'is deprecated' fix/dnf-upgrade.log | wc -l
0
$ rpm -V anti-evil-maid
$ rpm -q anti-evil-maid grub2-tools
anti-evil-maid-4.2.1-1.1.fc41.t3.noarch
grub2-tools-2.06-8.fc41.x86_64
$ sha256sum /etc/grub.d/19_linux_xen_tboot
b1f1b71639f7bb5c6ee379b8daaceb5c642dc90430b09897b487e4eaee96c70e  /etc/grub.d/19_linux_xen_tboot
$ grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tee fix/grub2-mkconfig.log
Generating grub configuration file ...
Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
fgrep: warning: fgrep is obsolescent; using grep -F
Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img
fgrep: warning: fgrep is obsolescent; using grep -F
fgrep: warning: fgrep is obsolescent; using grep -F
Adding boot menu entry for UEFI Firmware Settings ...
done
$ grep -o 'is deprecated' fix/grub2-mkconfig.log | wc -l
0
$ sha256sum /boot/grub2/grub.cfg
7b841012f0336453643d7724eb52b5179e55ac20897eeab17819eb31cc296fef  /boot/grub2/grub.cfg

$ rpm -K /var/lib/qubes/updates/rpm/anti-evil-maid-4.2.1-1.fc41.noarch.rpm
/var/lib/qubes/updates/rpm/anti-evil-maid-4.2.1-1.fc41.noarch.rpm: digests signatures OK
$ dnf --disablerepo='*' downgrade -y /var/lib/qubes/updates/rpm/anti-evil-maid-4.2.1-1.fc41.noarch.rpm 2>&1 | tee shipped-again/dnf-downgrade.log
Updating and loading repositories:
Repositories loaded.
Package                     Arch   Version           Repository        Size
Downgrading:
 anti-evil-maid             noarch 4.2.1-1.fc41      @commandline  79.0 KiB
   replacing anti-evil-maid noarch 4.2.1-1.1.fc41.t3 @commandline  79.4 KiB

Transaction Summary:
 Replacing:          1 package
 Downgrading:        1 package

Total size of inbound packages is 36 KiB. Need to download 0 B.
After this operation, 444 B will be freed (install 79 KiB, remove 79 KiB).
Running transaction
[1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
[2/4] Prepare transaction               100% |  14.0   B/s |   2.0   B |  00m00s
[3/4] Downgrading anti-evil-maid-0:4.2. 100% |   1.0   B/s | 100.0   B |  01m05s
>>> Running %post scriptlet: anti-evil-maid-0:4.2.1-1.fc41.noarch               
>>> Finished %post scriptlet: anti-evil-maid-0:4.2.1-1.fc41.noarch              
>>> Scriptlet output:                                                           
>>> Generating grub configuration file ...                                      
>>> Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img         
>>> Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img         
>>> Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img         
>>> Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img         
>>> Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img         
>>> fgrep: warning: fgrep is obsolescent; using grep -F                         
>>> Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64                
>>> Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img         
>>> fgrep: warning: fgrep is obsolescent; using grep -F                         
>>> fgrep: warning: fgrep is obsolescent; using grep -F                         
>>> Adding boot menu entry for UEFI Firmware Settings ...                       
>>> done                                                                        
>>>                                                                             
[4/4] Removing anti-evil-maid-0:4.2.1-1 100% |  14.0   B/s |  24.0   B |  00m02s
Warning: skipped OpenPGP checks for 1 package from repository: @commandline
Complete!
$ grep -o 'is deprecated' shipped-again/dnf-downgrade.log | wc -l
0
$ rpm -V anti-evil-maid
$ rpm -q anti-evil-maid grub2-tools
anti-evil-maid-4.2.1-1.fc41.noarch
grub2-tools-2.06-8.fc41.x86_64
$ sha256sum /etc/grub.d/19_linux_xen_tboot
ff12baec706606d7654f5cf88b552a6fbb58bba2c2956ae82abf3cdca7570596  /etc/grub.d/19_linux_xen_tboot
$ grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tee shipped-again/grub2-mkconfig.log
Generating grub configuration file ...
Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img
Found linux image: /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
fgrep: warning: fgrep is obsolescent; using grep -F
Found linux image: /boot/vmlinuz-6.18.51-1.qubes.fc41.x86_64
Found initrd image: /boot/initramfs-6.18.51-1.qubes.fc41.x86_64.img
fgrep: warning: fgrep is obsolescent; using grep -F
fgrep: warning: fgrep is obsolescent; using grep -F
Adding boot menu entry for UEFI Firmware Settings ...
done
$ grep -o 'is deprecated' shipped-again/grub2-mkconfig.log | wc -l
0
$ sha256sum /boot/grub2/grub.cfg
7b841012f0336453643d7724eb52b5179e55ac20897eeab17819eb31cc296fef  /boot/grub2/grub.cfg

$ for l in $(ls /boot/aem-grub-test); do echo "$l: $(ls /boot/aem-grub-test/$l | grep -v -x grub2 | tr "\n" " ")"; done
alias: config-6.18.51-1.qubes.fc41.x86_64 config-6.18.64-1.qubes.fc41.x86_64 initramfs-6.18.51-1.qubes.fc41.x86_64.img initramfs-6.18.64-1.qubes.fc41.x86_64.img vmlinuz-6.18.51-1.qubes.fc41.x86_64 vmlinuz-6.18.64-1.qubes.fc41.x86_64 xen-4.19.6.config xen-4.19.6.gz xen-4.19.gz 
debug-xen: config-6.18.51-1.qubes.fc41.x86_64 config-6.18.64-1.qubes.fc41.x86_64 initramfs-6.18.51-1.qubes.fc41.x86_64.img initramfs-6.18.64-1.qubes.fc41.x86_64.img vmlinuz-6.18.51-1.qubes.fc41.x86_64 vmlinuz-6.18.64-1.qubes.fc41.x86_64 xen-4.19.6.config xen-4.19.6~debug.config xen-4.19.6~debug.gz xen-4.19.6.gz 
five-kernels: config-6.18.51-1.qubes.fc41.x86_64 config-6.18.64-1.qubes.fc41.x86_64 config-6.6.110-1.qubes.fc41.x86_64 config-7.3.1-1.qubes.30.fc41.x86_64 config-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64 initramfs-6.18.51-1.qubes.fc41.x86_64.img initramfs-6.18.64-1.qubes.fc41.x86_64.img initramfs-6.6.110-1.qubes.fc41.x86_64.img initramfs-7.3.1-1.qubes.30.fc41.x86_64.img initramfs-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64.img vmlinuz-6.18.51-1.qubes.fc41.x86_64 vmlinuz-6.18.64-1.qubes.fc41.x86_64 vmlinuz-6.6.110-1.qubes.fc41.x86_64 vmlinuz-7.3.1-1.qubes.30.fc41.x86_64 vmlinuz-7.4.0-0.rc6.1.qubes.1001.fc41.x86_64 xen-4.19.6.config xen-4.19.6.gz 
no-xen: config-6.18.51-1.qubes.fc41.x86_64 config-6.18.64-1.qubes.fc41.x86_64 initramfs-6.18.51-1.qubes.fc41.x86_64.img initramfs-6.18.64-1.qubes.fc41.x86_64.img vmlinuz-6.18.51-1.qubes.fc41.x86_64 vmlinuz-6.18.64-1.qubes.fc41.x86_64 
old-kernel: config-6.18.51-1.qubes.fc41.x86_64 config-6.18.64-1.qubes.fc41.x86_64 config-6.18.64-1.qubes.fc41.x86_64.old initramfs-6.18.51-1.qubes.fc41.x86_64.img initramfs-6.18.64-1.qubes.fc41.x86_64.img vmlinuz-6.18.51-1.qubes.fc41.x86_64 vmlinuz-6.18.64-1.qubes.fc41.x86_64 vmlinuz-6.18.64-1.qubes.fc41.x86_64.old xen-4.19.6.config xen-4.19.6.gz 
two-xen: config-6.18.51-1.qubes.fc41.x86_64 config-6.18.64-1.qubes.fc41.x86_64 initramfs-6.18.51-1.qubes.fc41.x86_64.img initramfs-6.18.64-1.qubes.fc41.x86_64.img vmlinuz-6.18.51-1.qubes.fc41.x86_64 vmlinuz-6.18.64-1.qubes.fc41.x86_64 xen-4.17.5.config xen-4.17.5.gz xen-4.17.gz xen-4.19.6.config xen-4.19.6.gz 
xen-old: config-6.18.51-1.qubes.fc41.x86_64 config-6.18.64-1.qubes.fc41.x86_64 initramfs-6.18.51-1.qubes.fc41.x86_64.img initramfs-6.18.64-1.qubes.fc41.x86_64.img vmlinuz-6.18.51-1.qubes.fc41.x86_64 vmlinuz-6.18.64-1.qubes.fc41.x86_64 xen-4.19.6.config xen-4.19.6.gz xen-4.19.6.gz.old 

$ for l in $(ls /boot/aem-grub-test); do unshare -m --propagation private sh -c "mount --bind /boot/aem-grub-test/$l /boot && grub2-mkconfig -o shipped/$l.cfg" > shipped/$l.log 2>&1; echo "$l: exit status $?, $(grep -o "is deprecated" shipped/$l.log | wc -l) deprecation warnings"; done
alias: exit status 0, 0 deprecation warnings
debug-xen: exit status 0, 0 deprecation warnings
five-kernels: exit status 0, 0 deprecation warnings
no-xen: exit status 1, 0 deprecation warnings
old-kernel: exit status 0, 0 deprecation warnings
two-xen: exit status 0, 0 deprecation warnings
xen-old: exit status 0, 0 deprecation warnings

$ for l in $(ls /boot/aem-grub-test); do unshare -m --propagation private sh -c "mount --bind /boot/aem-grub-test/$l /boot && grub2-mkconfig -o fix/$l.cfg" > fix/$l.log 2>&1; echo "$l: exit status $?, $(grep -o "is deprecated" fix/$l.log | wc -l) deprecation warnings"; done
alias: exit status 0, 0 deprecation warnings
debug-xen: exit status 0, 0 deprecation warnings
five-kernels: exit status 0, 0 deprecation warnings
no-xen: exit status 1, 0 deprecation warnings
old-kernel: exit status 0, 0 deprecation warnings
two-xen: exit status 0, 0 deprecation warnings
xen-old: exit status 0, 0 deprecation warnings

$ for l in $(ls /boot/aem-grub-test); do f=$l.cfg; [ -e shipped/$f ] || f=$l.cfg.new; if cmp -s shipped/$f fix/$f; then echo "$f: identical, $(wc -c < fix/$f) bytes"; else echo "$f: DIFFERENT"; fi; done
alias.cfg: identical, 26302 bytes
debug-xen.cfg: identical, 30378 bytes
five-kernels.cfg: identical, 35435 bytes
no-xen.cfg.new: identical, 4965 bytes
old-kernel.cfg: identical, 24667 bytes
two-xen.cfg: identical, 37232 bytes
xen-old.cfg: identical, 26506 bytes

$ for l in $(ls /boot/aem-grub-test); do unshare -m --propagation private sh -c "mount --bind /boot/aem-grub-test/$l /boot && grub2-mkconfig -o shipped-again/$l.cfg" > shipped-again/$l.log 2>&1; echo "$l: exit status $?, $(grep -o "is deprecated" shipped-again/$l.log | wc -l) deprecation warnings"; done
alias: exit status 0, 0 deprecation warnings
debug-xen: exit status 0, 0 deprecation warnings
five-kernels: exit status 0, 0 deprecation warnings
no-xen: exit status 1, 0 deprecation warnings
old-kernel: exit status 0, 0 deprecation warnings
two-xen: exit status 0, 0 deprecation warnings
xen-old: exit status 0, 0 deprecation warnings

$ for l in $(ls /boot/aem-grub-test); do f=$l.cfg; [ -e shipped/$f ] || f=$l.cfg.new; if cmp -s shipped/$f shipped-again/$f; then echo "$f: identical, $(wc -c < shipped-again/$f) bytes"; else echo "$f: DIFFERENT"; fi; done
alias.cfg: identical, 26302 bytes
debug-xen.cfg: identical, 30378 bytes
five-kernels.cfg: identical, 35435 bytes
no-xen.cfg.new: identical, 4965 bytes
old-kernel.cfg: identical, 24667 bytes
two-xen.cfg: identical, 37232 bytes
xen-old.cfg: identical, 26506 bytes
```

</details>

<details><summary>Lint: syntax check, shellcheck on the changed script and both shellcheck commands of the CI check job, each run from the repository root</summary>

```
$ git rev-parse "HEAD^{tree}"
448417784ed0aec99668919ade69992e9e74c1d7
$ git log -1 --format=%s
Stop using deprecated GRUB version_find_latest
$ shellcheck --version | sed -n 2p
version: 0.9.0
$ sh -n etc/grub.d/19_linux_xen_tboot
$ git show c085d776:etc/grub.d/19_linux_xen_tboot | shellcheck -s sh -f gcc - | grep -o "SC[0-9]*" | sort | uniq -c
      1 SC1010
      1 SC1091
     23 SC2006
      1 SC2018
      1 SC2019
      1 SC2034
     30 SC2086
      2 SC2154
      8 SC2268
      2 SC3037
$ shellcheck -s sh -f gcc etc/grub.d/19_linux_xen_tboot | grep -o "SC[0-9]*" | sort | uniq -c
      1 SC1010
      1 SC1091
     19 SC2006
      1 SC2018
      1 SC2019
      1 SC2034
     26 SC2086
      2 SC2154
      8 SC2268
      2 SC3037
$ cd sbin/ && shellcheck -s bash * ../etc/anti-evil-maid.conf
$ cd 90anti-evil-maid/ && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib*
```

</details>

Fixes QubesOS/qubes-issues#11415

Models used: diagnosis by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
