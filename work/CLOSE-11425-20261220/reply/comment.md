Arch fixed the xorg-server provides, and QubesOS/qubes-gui-agent-linux#282 is merged into main. But R4.3 still ships qubes-vm-gui 4.3.21-1, which requires the old X ABI versions, so `pacman -Syu` in an Arch Linux template still fails there today ([proof](PROOF_URL)). I'll close this once a fixed qubes-vm-gui reaches the R4.3 repositories.

Written with AI assistance (checked the repositories and re-ran the update with Claude Opus 5.5, reply drafted by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
