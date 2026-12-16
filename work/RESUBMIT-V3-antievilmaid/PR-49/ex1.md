# Code reorganization (#47, merged by marmarek)

This PR is on top of #46, will rebase on doing changes there.

This is a preparation of existing code for introducing TPM2 support in #42, it contains:
 * several small changes
 * a bunch of commits that extract TPM-dependent functionality to `anti-evil-maid-lib` as functions
 * move of TPM-related functions to `anti-evil-maid-lib-tpm1` file

My tests on TPM1 without SRK password, with SRK password and with TOTP went without errors.  
