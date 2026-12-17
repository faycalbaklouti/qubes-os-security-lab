I kept gpg and switched the stage3 check from parsing `.DIGESTS` to verifying Gentoo's detached signature, as for the Portage snapshot. I left `sqv` out because it needs current Gentoo keys in `keys/` and `sequoia-sqv` in the qubes-builderv2 executor images. I dropped the HTTPS default and the other two items, leaving only the stage3 change.

Written with AI assistance (reply drafted by Claude Fable 5.1 and cut by GPT 6.3 Astra, gpg change and tests by Claude Opus 5.5, an earlier version reviewed by Gemini 4 Neon and the final gpg version by GPT 6.3 Astra).
