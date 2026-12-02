#!/usr/bin/env python3
"""Sign an (unsigned, already zip-aligned) APK with APK Signature Scheme v2.

Used because the official `apksigner` may not be available on the signing
machine. Implements https://source.android.com/docs/security/features/apksigning/v2
with RSASSA-PKCS1-v1_5 + SHA-256 (algorithm id 0x0103). Suitable for
minSdk >= 24 (no v1/JAR signature needed). Always verify the output with
`apksigner verify --verbose --print-certs` (CI does this).

usage: sign_apk_v2.py IN.apk OUT.apk KEYSTORE.p12/jks ALIAS   (password from $KS_PASS)
"""
import hashlib
import os
import struct
import sys

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding
from cryptography.hazmat.primitives.serialization import pkcs12

CHUNK = 1024 * 1024
V2_BLOCK_ID = 0x7109871A
SIG_RSA_PKCS1_SHA256 = 0x0103
MAGIC = b"APK Sig Block 42"


def u32(n):
    return struct.pack("<I", n)


def u64(n):
    return struct.pack("<Q", n)


def lp(b):  # uint32 length-prefixed
    return u32(len(b)) + b


def find_eocd(data):
    # EOCD is at least 22 bytes; may have a comment up to 65535 bytes.
    for i in range(len(data) - 22, max(-1, len(data) - 22 - 65536), -1):
        if data[i:i + 4] == b"PK\x05\x06":
            comment_len = struct.unpack("<H", data[i + 20:i + 22])[0]
            if i + 22 + comment_len == len(data):
                return i
    raise ValueError("EOCD not found — not a zip?")


def chunk_digest(sections):
    digests = []
    for sec in sections:
        for off in range(0, len(sec), CHUNK):
            chunk = sec[off:off + CHUNK]
            digests.append(hashlib.sha256(b"\xa5" + u32(len(chunk)) + chunk).digest())
    return hashlib.sha256(b"\x5a" + u32(len(digests)) + b"".join(digests)).digest()


def main():
    src, dst, ks_path, alias = sys.argv[1:5]
    password = os.environ["KS_PASS"].encode()
    data = open(src, "rb").read()

    eocd = find_eocd(data)
    cd_offset, = struct.unpack("<I", data[eocd + 16:eocd + 20])
    cd_size, = struct.unpack("<I", data[eocd + 12:eocd + 16])
    if cd_offset + cd_size != eocd:
        raise ValueError("ZIP has data between central directory and EOCD")
    if data[cd_offset - 16:cd_offset] == MAGIC:
        raise ValueError("APK already has a signing block — use an unsigned APK")

    entries = data[:cd_offset]
    central = data[cd_offset:eocd]
    eocd_rec = data[eocd:]  # offset field already equals where the block will start

    key, cert, _ = pkcs12.load_key_and_certificates(open(ks_path, "rb").read(), password)
    if key is None or cert is None:
        raise ValueError("No key/cert in keystore (alias %s)" % alias)
    cert_der = cert.public_bytes(serialization.Encoding.DER)
    pub_der = key.public_key().public_bytes(
        serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)

    digest = chunk_digest([entries, central, eocd_rec])

    signed_data = (
        lp(lp(u32(SIG_RSA_PKCS1_SHA256) + lp(digest)))  # digests
        + lp(lp(cert_der))                               # certificates
        + lp(b"")                                        # additional attributes
    )
    signature = key.sign(signed_data, padding.PKCS1v15(), hashes.SHA256())
    signer = lp(signed_data) + lp(lp(u32(SIG_RSA_PKCS1_SHA256) + lp(signature))) + lp(pub_der)
    v2_value = lp(lp(signer))

    pair = u32(V2_BLOCK_ID) + v2_value
    pairs = u64(len(pair)) + pair
    block_size = len(pairs) + 8 + 16
    block = u64(block_size) + pairs + u64(block_size) + MAGIC

    new_cd_offset = cd_offset + len(block)
    new_eocd = eocd_rec[:16] + u32(new_cd_offset) + eocd_rec[20:]
    with open(dst, "wb") as f:
        f.write(entries + block + central + new_eocd)
    print("signed:", dst, "cert sha256:", hashlib.sha256(cert_der).hexdigest())


if __name__ == "__main__":
    main()
