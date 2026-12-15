#!/bin/bash
# inside the GUI qube (root): x11vnc log lines about listening and clients, SELinux denials
journalctl -b -u lightdm --no-pager -o short-iso | grep -E -i 'Got connection|connection from|client_count|Listening|listen6|IPv6|localhost|SecurityType|closed' | tail -40
echo "SELinux AVC denials this boot: $(journalctl -b --no-pager | grep -c 'avc:  denied')"
journalctl -b --no-pager | grep 'avc:  denied' | tail -5
