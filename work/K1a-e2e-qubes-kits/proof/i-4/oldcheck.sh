gpg --with-colons --list-keys | awk -F: '$1=="pub" && $2=="u" && $9!="u" {print "SUSPICIOUS: key " $5 " is treated as ultimately trusted, but was never marked so"}'
