#!/bin/bash
# pkg.sh install|remove: scrot and xwininfo (script 15 needs both) from the Fedora 41 RPMs in
# /root/e2e/L7/rpms, under /root/e2e/LOCK, logged in /root/e2e/SWAP.log.
set -u
L=win-idd-11
R=/root/e2e/L7/rpms
exec 9>>/root/e2e/LOCK; flock 9
case "$1" in
install)
    echo "$(date -u +%FT%TZ) $L start: install scrot + xwininfo + deps from $R (local RPMs, --disablerepo=*) for the #11 end-to-end run" >> /root/e2e/SWAP.log
    cd "$R" && dnf -y -q --disablerepo='*' install ./scrot-*.rpm ./xwininfo-*.rpm ./imlib2-*.rpm ./libXcomposite-*.rpm \
        ./libspectre-*.rpm ./libgs-*.rpm ./jbig2dec-libs-*.rpm ./libijs-*.rpm ./libpaper-*.rpm ./adobe-mappings-*.rpm \
        ./google-droid-sans-fonts-*.rpm ./urw-base35-*.rpm
    id=$(dnf history list 2>/dev/null | awk 'NR==2 {print $1}')
    echo "$id" > /root/e2e/RV3IDD/dnf-history-id
    echo "$(date -u +%FT%TZ) $L end: installed (dnf history $id): $(rpm -q scrot xwininfo | tr '\n' ' ')" >> /root/e2e/SWAP.log
    rpm -q scrot xwininfo; echo "dnf history id $id"
    ;;
remove)
    id=$(cat /root/e2e/RV3IDD/dnf-history-id)
    echo "$(date -u +%FT%TZ) $L start: dnf history undo $id (scrot + xwininfo + deps installed for the #11 run)" >> /root/e2e/SWAP.log
    dnf -y -q --disablerepo='*' history undo "$id"
    echo "$(date -u +%FT%TZ) $L end: history $id undone ($(rpm -q scrot xwininfo 2>&1 | tr '\n' ' '))" >> /root/e2e/SWAP.log
    rpm -q scrot xwininfo
    ;;
esac
