FROM registry.gitlab.com/qubesos/docker-images/qubes-builder-fedora:latest
USER root
RUN chmod 0600 /etc/shadow
USER user
