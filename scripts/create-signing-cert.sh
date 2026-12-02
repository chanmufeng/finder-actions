#!/bin/bash
set -euo pipefail

IDENTITY="Finder Actions Local Signing"
WORK="${HOME}/Library/Application Support/FinderActionsSigning"
KEYCHAIN="${HOME}/Library/Keychains/login.keychain-db"

if security find-identity -v -p codesigning | grep -Fq "${IDENTITY}"; then
    echo "Signing identity already exists: ${IDENTITY}"
    exit 0
fi

mkdir -p "${WORK}"

openssl req -x509 -newkey rsa:2048 \
    -keyout "${WORK}/key.pem" \
    -out "${WORK}/cert.pem" \
    -days 3650 -nodes \
    -subj "/CN=${IDENTITY}" \
    -addext "keyUsage=critical,digitalSignature" \
    -addext "extendedKeyUsage=critical,codeSigning"

# macOS's security import does not understand OpenSSL 3's default PKCS#12
# algorithms, so export with legacy ones.
openssl pkcs12 -export \
    -inkey "${WORK}/key.pem" \
    -in "${WORK}/cert.pem" \
    -out "${WORK}/cert.p12" \
    -passout pass:finderactions \
    -keypbe PBE-SHA1-3DES \
    -certpbe PBE-SHA1-3DES \
    -macalg sha1

security import "${WORK}/cert.p12" \
    -k "${KEYCHAIN}" -P finderactions \
    -T /usr/bin/codesign -T /usr/bin/security

rm -f "${WORK}/cert.p12"

security add-trusted-cert -r trustRoot -p codeSign \
    -k "${KEYCHAIN}" "${WORK}/cert.pem"

security find-identity -v -p codesigning | grep -F "${IDENTITY}"
echo "Created signing identity: ${IDENTITY}"
