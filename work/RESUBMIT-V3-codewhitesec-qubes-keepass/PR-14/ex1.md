Unbind secondary clipboard binding

In fedora 41, Ctrl+C seems to be bound per default in rofi. This binding blocks the default copy-password binding of qubes-keepass. This commit unsets the default binding to make Ctrl+C available again.
