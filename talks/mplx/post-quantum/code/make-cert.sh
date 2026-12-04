#!/bin/sh
# A throwaway self-signed certificate for 127.0.0.1, for tls.j and tlsclient.j.
set -e
cd "$(dirname "$0")"
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
    -days 7 -subj "/CN=127.0.0.1" -addext "subjectAltName=IP:127.0.0.1" \
    -keyout key.pem -out cert.pem 2>/dev/null
chmod 600 key.pem
echo "wrote cert.pem and key.pem"
