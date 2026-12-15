echo "QUBES_GPG_DOMAIN=$QUBES_GPG_DOMAIN"
echo '$ qubes-gpg-client-wrapper --import ~/proof/signer.asc'
qubes-gpg-client-wrapper --import ~/proof/signer.asc
echo "wrapper import rc=$?"
