#!/bin/bash
# ProxyCommand for dom0 of the main nested lab: opens a direct-tcpip channel to
# dom0 sshd (127.0.0.1:22) through the persistent master (see master.sh).
# Never touches the virtio-serial port itself. Waits up to MUX_WAIT s for the master.
D=/srv/qubes-lab/vm/mux
for ((i=0; i<${MUX_WAIT:-300}; i+=2)); do
    [ -S $D/dom0.cm ] && ssh -F $D/ssh_config -o ControlMaster=no -o ProxyCommand=/bin/false -S $D/dom0.cm -O check dom0-master 2>/dev/null && \
        exec ssh -F $D/ssh_config -o ControlMaster=no -o ProxyCommand=/bin/false -S $D/dom0.cm -W 127.0.0.1:22 dom0-master
    sleep 2
done
echo "dom0 mux master not running (systemctl --user status dom0-mux on AWS)" >&2
exit 1
