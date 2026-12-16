# Fix $SEAL being quoted in anti-evil-maid-seal (#44, merged by marmarek)

This caused tpm_sealdata to fail due to unknown argument (list of PCRs).

Got broken in ee10eb9fc0012fe82e2cd24b0bae5cce355df60e.

@marmarek
