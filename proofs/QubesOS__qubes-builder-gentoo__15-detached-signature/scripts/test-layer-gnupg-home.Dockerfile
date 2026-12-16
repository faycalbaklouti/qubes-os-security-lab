FROM localhost/qubes-builder-fedora-gentoo:12fc331-sudofix
USER root
RUN gpg --list-keys && gpgconf --kill keyboxd && sleep 1 && ls -la /root/.gnupg /root/.gnupg/public-keys.d && cat /root/.gnupg/common.conf
USER user
