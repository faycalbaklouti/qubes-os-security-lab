Arch fixed the xorg-server provides, and QubesOS/qubes-gui-agent-linux#282 is merged into main. But `pacman -Syu` still fails in R4.3 Arch Linux templates today because qubes-vm-gui 4.3.21-1 requires the old X ABI versions ([proof](PROOF_URL)). I'll close this when a fixed build reaches the R4.3 repositories.

Written with AI assistance (checked the repositories and re-ran the update with Claude Opus 5.5, reply drafted by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
