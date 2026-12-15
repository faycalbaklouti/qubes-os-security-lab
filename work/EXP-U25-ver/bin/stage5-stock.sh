# verbatim from qubes-dist-upgrade-4.2.5-1.fc41 (official), stage 5
        if [ -n "$(vgs)" ]; then
            vgimportdevices --all
        else
            lvmdevices --refresh --update
        fi

