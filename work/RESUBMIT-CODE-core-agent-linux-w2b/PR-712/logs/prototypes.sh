#!/bin/bash
proto_reset() {
    local gnupg=/etc/pacman.d/gnupg disk leaked

    if [ "$(df --output=fstype "$gnupg/private-keys-v1.d" | tail -n 1)" = ramfs ]; then
        disk=$(mktemp -d)
        if mount --bind "$gnupg" "$disk"; then
            leaked=$(find "$disk/private-keys-v1.d" -name '*.key' -delete -print)
            umount "$disk"
        fi
        rmdir "$disk"
        if [ -n "$leaked" ]; then
            echo "PROTOTYPE A: replacing the pacman keyring" >&2
            rm -f "$gnupg"/pubring.gpg* "$gnupg"/trustdb.gpg*
            if ! { pacman-key --gpgdir "$gnupg" --init && pacman-key --gpgdir "$gnupg" --populate; }; then
                echo "PROTOTYPE A: failed, run: pacman-key --init && pacman-key --populate" >&2
            fi
        fi
    fi
}

proto_targeted() {
    local gnupg=/etc/pacman.d/gnupg disk key fpr removed

    if [ "$(df --output=fstype "$gnupg/private-keys-v1.d" | tail -n 1)" = ramfs ]; then
        disk=$(mktemp -d)
        if mount --bind "$gnupg" "$disk"; then
            for key in "$disk"/private-keys-v1.d/*.key; do
                [ -e "$key" ] || continue
                fpr=$(gpg --homedir "$gnupg" --batch --with-colons --with-keygrip --list-keys |
                    awk -F: -v grip="$(basename "$key" .key)" '$1 == "fpr" { fpr = $10 } $1 == "grp" && $10 == grip { print fpr }')
                if [ -n "$fpr" ] && gpg --homedir "$gnupg" --batch --yes --delete-keys "$fpr"; then
                    rm -f "$key"
                    removed=$fpr
                fi
            done
            umount "$disk"
        fi
        rmdir "$disk"
        if [ -n "$removed" ]; then
            echo "PROTOTYPE B: removed the published pacman master key $removed" >&2
            if ! { pacman-key --gpgdir "$gnupg" --init && pacman-key --gpgdir "$gnupg" --populate; }; then
                echo "PROTOTYPE B: failed, run: pacman-key --init && pacman-key --populate" >&2
            fi
        fi
    fi
}
