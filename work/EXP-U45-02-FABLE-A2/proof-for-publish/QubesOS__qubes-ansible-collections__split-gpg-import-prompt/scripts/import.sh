echo "QUBES_GPG_DOMAIN=$QUBES_GPG_DOMAIN"
echo '$ qubes-gpg-import-key ~/proof/signer.asc'
qubes-gpg-import-key ~/proof/signer.asc
echo "import rc=$?"
