#!/bin/bash
cd /srv/qubes-lab
PAT='forum\.qubes-os\.org/t/[^ )]*/(19000|9991|20265|18987|23356|20126|21532|9515|23380|20984)\b|/t/(19000|9991|20265|18987|23356|20126|21532|9515|23380|20984)\b|topic (19000|9991|20265|18987|23356|20126|21532|9515|23380|20984)\b|gaming-hvm|gaming HVM|install-nvidia-driver|Waydroid|VirtualGL|Salt Beginner|RAM based|RAM-based qubes|ramdisk pool|Quality-of-Life|flatpak-on-qubesos|Flatpak integration|CUDA'
timeout 900 rg -l -i -e "$PAT" tracker runs --glob '*.md' --glob '*.json' --glob '!**/work/**' --glob '!**/repos/**' 2>/dev/null > cov-files.txt
echo "files: $(wc -l < cov-files.txt)"
