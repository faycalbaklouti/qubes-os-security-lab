#!/bin/bash
# Prints, for each key file, the branch and blob it was taken from and the gpg-pubkey name rpm gives it.
cd /k
while read -r ref f; do
    blob=$(cat "/k/$ref/$f.blob")
    rpmdb=$(mktemp -d); rpmkeys --dbpath="$rpmdb" --import "/k/$ref/$f" 2>/dev/null
    rpm --dbpath="$rpmdb" -qa gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE}  %{SUMMARY}\n" | sed "s|^|$ref:$f ($blob): |"
    rm -rf "$rpmdb"
done < /k/list.txt
