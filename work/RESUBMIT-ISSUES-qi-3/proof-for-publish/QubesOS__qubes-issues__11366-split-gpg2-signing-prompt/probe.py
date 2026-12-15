#!/usr/bin/python3
import base64
import hashlib
import re
import subprocess
import sys

server, colons_file, ssh_pubkey_file = sys.argv[1:4]

keygrips = {}
usage = None
for line in open(colons_file):
    fields = line.rstrip("\n").split(":")
    if fields[0] in ("sec", "ssb"):
        usage = fields[11]
    elif fields[0] == "grp" and usage is not None:
        keygrips[usage] = fields[9]
        usage = None
sign_grip = keygrips["s"]
print("keygrip of the signing subkey:", sign_grip)

blob = base64.b64decode(open(ssh_pubkey_file).read().split()[1])
parts, pos = [], 0
while pos < len(blob):
    size = int.from_bytes(blob[pos:pos + 4], "big")
    parts.append(blob[pos + 4:pos + 4 + size])
    pos += 4 + size
exponent = int.from_bytes(parts[1], "big")
modulus = int.from_bytes(parts[2], "big")
key_bytes = (modulus.bit_length() + 7) // 8

message = b"test message for the split-gpg2 key usage check"
digest = hashlib.sha256(message).digest()
digest_info = bytes.fromhex("3031300d060960864801650304020105000420") + digest
padded = b"\x00\x01" + b"\xff" * (key_bytes - 3 - len(digest_info)) + b"\x00" + digest_info


class Session:
    def __init__(self):
        self.proc = subprocess.Popen(["qrexec-client-vm", server, "qubes.Gpg2"],
                                     stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        self.read()

    def read(self):
        lines = []
        while True:
            line = self.proc.stdout.readline()
            if not line:
                lines.append(b"<connection closed by the server>")
                return lines
            line = line.rstrip(b"\n")
            lines.append(line)
            if line.startswith((b"OK", b"ERR", b"INQUIRE")):
                return lines

    def show(self, sent, reply):
        shown = " | ".join("D <binary data>" if x.startswith(b"D ") else x.decode(errors="replace") for x in reply)
        print("  >", sent)
        print("  <", shown)

    def command(self, text):
        try:
            self.proc.stdin.write(text.encode() + b"\n")
            self.proc.stdin.flush()
        except BrokenPipeError:
            pass
        reply = self.read()
        self.show(text, reply)
        return reply

    def data(self, payload):
        escaped = payload.replace(b"%", b"%25").replace(b"\r", b"%0D").replace(b"\n", b"%0A")
        self.proc.stdin.write(b"D " + escaped + b"\nEND\n")
        self.proc.stdin.flush()
        reply = self.read()
        self.show("D <%d bytes: the padded digest as RSA ciphertext> END" % len(payload), reply)
        return reply

    def close(self):
        try:
            self.proc.stdin.close()
        except OSError:
            pass
        self.proc.wait(timeout=30)


def unescape(raw):
    return re.sub(rb"%([0-9A-Fa-f]{2})", lambda m: bytes([int(m.group(1), 16)]), raw)


print("\n== Request 1: sign with the signing subkey (SIGKEY, SETHASH, PKSIGN)")
session = Session()
session.command("SIGKEY " + sign_grip)
session.command("SETHASH 8 " + digest.hex().upper())
reply = session.command("PKSIGN")
signed = reply[-1].startswith(b"OK") and any(x.startswith(b"D ") for x in reply)
print("RESULT 1:", "the server signed" if signed else "no signature returned")
session.close()

print("\n== Request 2: decrypt with the signing subkey (SETKEY, PKDECRYPT)")
session = Session()
reply = session.command("SETKEY " + sign_grip)
if not reply[-1].startswith(b"OK"):
    print("RESULT 2: the server refused the signing subkey for decryption")
else:
    reply = session.command("PKDECRYPT")
    if not reply[-1].startswith(b"INQUIRE"):
        print("RESULT 2: the server refused the decryption")
    else:
        reply = session.data(b"(7:enc-val(3:rsa(1:a%d:" % key_bytes + padded + b")))")
        value = b"".join(unescape(x[2:]) for x in reply if x.startswith(b"D "))
        found = re.search(rb"5:value(\d+):", value)
        if not reply[-1].startswith(b"OK") or not found:
            print("RESULT 2: no decryption result")
        else:
            size = int(found.group(1))
            number = int.from_bytes(value[found.end():found.end() + size], "big")
            valid = pow(number, exponent, modulus) == int.from_bytes(padded, "big")
            print("RESULT 2: the server returned %d bytes; they are a valid RSA signature (PKCS#1 v1.5, SHA-256) "
                  "of the test message by the signing subkey: %s" % (size, valid))
session.close()
