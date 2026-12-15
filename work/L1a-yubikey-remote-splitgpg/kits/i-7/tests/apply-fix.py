p = "qubes-remote-support-receiver-start"
s = open(p).read()
old = '''    local old new file_name
    if ! test -e /etc/ssh/sshd_config ; then
        echo "ERROR: file /etc/ssh/sshd_config does not exist!" >&2
        exit 1
    fi
    ## dom0 minimal sshd configuration hardening
    old="PasswordAuthentication yes"
    new="PasswordAuthentication no"
    file_name="/etc/ssh/sshd_config"
    sudo --non-interactive sed -i "s/$old/$new/g" "$file_name"
'''
new = '''    if ! test -e /etc/ssh/sshd_config ; then
        echo "ERROR: file /etc/ssh/sshd_config does not exist!" >&2
        exit 1
    fi
    ## dom0 minimal sshd configuration hardening
    ## sshd_config on Fedora has only a commented-out default
    ## ("#PasswordAuthentication yes"). sshd uses the first value it finds
    ## and reads sshd_config.d/*.conf first, so set it there.
    echo "PasswordAuthentication no" | \\
        sudo --non-interactive tee /etc/ssh/sshd_config.d/10-qubes-remote-support.conf >/dev/null
'''
assert s.count(old) == 1
open(p, "w").write(s.replace(old, new))
