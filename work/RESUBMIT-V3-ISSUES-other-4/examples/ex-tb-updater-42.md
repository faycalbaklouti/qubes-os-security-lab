Title: New Tor project PGP subkey breaks tb-updater

As can be read in the [blog post](https://blog.torproject.org/new-release-tor-browser-15024/) for Tor Browser 15.0.24 and in upstream's Tor Browser [gitlab issue](https://gitlab.torproject.org/tpo/applications/tor-browser-build/-/work_items/41847), the Tor Project is using a new gpg subkey to sign all releases. The tb-updater rejects this new key, and hence rejects the update. I experienced it myself, and [this](https://forums.whonix.org/t/tb-updater-broken-by-upstream/23611) Whonix Forum post shows I'm not the only one.
