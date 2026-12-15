#!/bin/bash
# EXP-U35: transcribe the public Summit talk audio (media.ccc.de) for the trust map.
set -u
cd /srv/lanes/EXP-U35/talk
echo "WORKING: EXP-U35 - talk transcription $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
[ -f talk.opus ] || curl -sL --max-time 600 -o talk.opus 'https://cdn.media.ccc.de/events/qubesos/qubesos26/opus/import-110896-eng-VirtIO-GPU_is_coming_to_Qubes_OS_opus.opus'
ls -la talk.opus; sha256sum talk.opus
[ -f talk.wav ] || ffmpeg -loglevel error -y -i talk.opus -ar 16000 -ac 1 -c:a pcm_s16le talk.wav
ls -la talk.wav
if [ ! -x whisper.cpp/build/bin/whisper-cli ]; then
  [ -d whisper.cpp ] || git clone -q --depth 1 https://github.com/ggml-org/whisper.cpp.git
  cd whisper.cpp && cmake -B build -DCMAKE_BUILD_TYPE=Release >/dev/null 2>&1 && nice -n 5 cmake --build build -j 12 --config Release 2>&1 | tail -2
  cd ..
fi
[ -f ggml-small.en.bin ] || curl -sL --max-time 900 -o ggml-small.en.bin 'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.en.bin'
ls -la ggml-small.en.bin
nice -n 5 whisper.cpp/build/bin/whisper-cli -m ggml-small.en.bin -f talk.wav -t 10 -otxt -ovtt -of talk-transcript > whisper.log 2>&1
echo "whisper rc=$?"; ls -la talk-transcript.*; wc -w talk-transcript.txt
echo TRANSCRIBE_DONE
