#!/bin/sh
echo "== identity"; cat /proc/sys/kernel/random/boot_id; cat /etc/qubes-release; date -u +%FT%TZ
echo "== owner of the library"; rpm -qf /usr/share/grub/grub-mkconfig_lib; ls -la /usr/share/grub/grub-mkconfig_lib; sha256sum /usr/share/grub/grub-mkconfig_lib
echo "== grub packages"; rpm -qa | grep -i -E "grub|pvgrub" | sort
echo "== files named mkconfig in pvgrub2 packages"; for p in $(rpm -qa | grep -E "^grub2-xen"); do echo "$p: $(rpm -ql $p | grep -c mkconfig) mkconfig files, $(rpm -ql $p | wc -l) files total"; rpm -ql $p | head -5; rpm -q --scripts $p | head -5; done
echo "== deprecated helpers in the library"; grep -n "deprecated\|^version_[a-z_]* ()" /usr/share/grub/grub-mkconfig_lib
echo "== version_sort in the library"; sed -n '/^version_sort ()/,/^}/p' /usr/share/grub/grub-mkconfig_lib
echo "== version_test_gt in the library"; sed -n '/^version_test_gt ()/,/^}/p' /usr/share/grub/grub-mkconfig_lib
echo "== /etc/grub.d"; ls -la /etc/grub.d/
echo "== callers of the deprecated helpers under /etc/grub.d"; grep -n "version_find_latest\|version_test_gt\|version_test_numeric" /etc/grub.d/* || echo none
echo "== sort lines of 20_linux_xen"; grep -n "version_sort\|reverse_sorted\|file_is_not_xen_garbage\|\.config\|for current_xen\|for linux in" /etc/grub.d/20_linux_xen; rpm -qf /etc/grub.d/20_linux_xen
echo "== /boot"; ls -la /boot/ | grep -v -E "^total"
echo "== /etc/default/grub"; cat /etc/default/grub
echo "== stock grub2-mkconfig"; mkdir -p /root/aem-grub-test; cd /root/aem-grub-test; grub2-mkconfig -o stock.cfg 2> stock.err; echo "rc=$?"; cat stock.err; echo "deprecation warnings: $(grep -c 'is deprecated' stock.err)"; sha256sum stock.cfg /boot/grub2/grub.cfg
