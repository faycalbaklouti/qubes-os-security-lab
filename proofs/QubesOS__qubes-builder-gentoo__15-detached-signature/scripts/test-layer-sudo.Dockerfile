FROM localhost/qubes-builder-fedora-gentoo:12fc331
USER root
RUN echo "Defaults !pam_acct_mgmt" > /etc/sudoers.d/zz-test-no-pam-acct-mgmt && chmod 0440 /etc/sudoers.d/zz-test-no-pam-acct-mgmt
USER user
