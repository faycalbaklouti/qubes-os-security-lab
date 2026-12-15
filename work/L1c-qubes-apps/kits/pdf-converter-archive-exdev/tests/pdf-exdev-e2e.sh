#!/bin/bash
# Runs inside the l1c-pdf Fedora 44 container.
# /src  = qubes-app-linux-pdf-converter checkout (read-only)
# /media/usb is a tmpfs, so it is a different filesystem than $HOME,
# like a USB drive or /tmp in a real qube.
set -u
cat > /usr/local/bin/qrexec-client-vm <<'EOF'
#!/bin/sh
# stand-in for the disposable: run the real converter server locally
cd /src && exec python3 -m qubespdfconverter.server
EOF
chmod +x /usr/local/bin/qrexec-client-vm
mkdir -p /usr/bin && ln -sf /usr/local/bin/qrexec-client-vm /usr/bin/qrexec-client-vm

mkdir -p /home/user
gm convert -size 300x200 xc:white -fill black -draw "text 20,100 'hello'" /media/usb/doc.pdf

echo "## versions: $(rpm -q poppler-utils GraphicsMagick python3 | tr '\n' ' ')"
echo "## source fs: $(stat -f -c %T /media/usb)  home fs: $(stat -f -c %T /home/user)"
echo "## qvm-convert-pdf /media/usb/doc.pdf"
(cd /src && HOME=/home/user PYTHONPATH=/src python3 -m qubespdfconverter.client /media/usb/doc.pdf) 2>&1 | tr '\r' '\n' | grep -v '^\s*$' | tail -8
echo "exit code: ${PIPESTATUS[0]}"
echo "## files afterwards"
ls -1 /media/usb /home/user/QubesUntrustedPDFs 2>&1
