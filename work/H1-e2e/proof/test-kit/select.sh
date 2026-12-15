#!/bin/sh
# select xenstored variant for next boot: stock-asan | patched-asan
v=$1
cp /etc/default/xencommons.orig /etc/default/xencommons
cat >> /etc/default/xencommons <<EOT
XENSTORED=/root/e2e/bin/xenstored-$v
XENSTORED_TRACE=1
XENCONSOLED_TRACE=all
export ASAN_OPTIONS=log_path=/var/log/xen/asan-xenstored:detect_leaks=0:abort_on_error=0
EOT
rm -f /var/log/xen/*.log /var/log/xen/*.log.* /var/log/xen/asan-xenstored* /var/log/xen/console/*.log /var/lib/xen/qemu-*
echo "$v" > /root/e2e/variant
