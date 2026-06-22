#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# generate-vpn-certs.sh
#
# Generates self-signed CA, server, and client certificates for AWS Client VPN
# and imports them into ACM. Run this ONCE before the first `terraform apply`.
#
# Prerequisites:
#   - openssl
#   - aws CLI configured with credentials for the target account
#
# Usage:
#   chmod +x scripts/generate-vpn-certs.sh
#   ./scripts/generate-vpn-certs.sh
#
# Output:
#   Prints the two ACM certificate ARNs to copy into terraform.tfvars:
#     vpn_server_certificate_arn
#     vpn_client_root_certificate_arn
# ---------------------------------------------------------------------------

set -euo pipefail

REGION="${AWS_REGION:-eu-west-2}"
OUTDIR="$(dirname "$0")/../vpn-certs"
mkdir -p "$OUTDIR"

echo "==> Generating VPN certificates in: $OUTDIR"

# ---------------------------------------------------------------------------
# 1. Certificate Authority
# ---------------------------------------------------------------------------
openssl genrsa -out "$OUTDIR/ca.key" 2048

openssl req -new -x509 -days 3650 \
  -key "$OUTDIR/ca.key" \
  -out "$OUTDIR/ca.crt" \
  -subj "/CN=anshu-vpn-ca"

# ---------------------------------------------------------------------------
# 2. Server certificate
# ---------------------------------------------------------------------------
openssl genrsa -out "$OUTDIR/server.key" 2048

openssl req -new \
  -key "$OUTDIR/server.key" \
  -out "$OUTDIR/server.csr" \
  -subj "/CN=server.anshu.internal"

openssl x509 -req -days 3650 \
  -in "$OUTDIR/server.csr" \
  -CA "$OUTDIR/ca.crt" \
  -CAkey "$OUTDIR/ca.key" \
  -CAcreateserial \
  -out "$OUTDIR/server.crt" \
  -extfile <(printf "[ext]\nbasicConstraints=CA:FALSE\nkeyUsage=digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\nsubjectAltName=DNS:server.anshu.internal")

# ---------------------------------------------------------------------------
# 3. Client certificate
# ---------------------------------------------------------------------------
openssl genrsa -out "$OUTDIR/client.key" 2048

openssl req -new \
  -key "$OUTDIR/client.key" \
  -out "$OUTDIR/client.csr" \
  -subj "/CN=client.anshu.internal"

openssl x509 -req -days 3650 \
  -in "$OUTDIR/client.csr" \
  -CA "$OUTDIR/ca.crt" \
  -CAkey "$OUTDIR/ca.key" \
  -CAcreateserial \
  -out "$OUTDIR/client.crt" \
  -extfile <(printf "[ext]\nbasicConstraints=CA:FALSE\nkeyUsage=digitalSignature\nextendedKeyUsage=clientAuth")

# ---------------------------------------------------------------------------
# 4. Import into ACM
# ---------------------------------------------------------------------------
echo ""
echo "==> Importing server certificate into ACM (region: $REGION)..."
SERVER_ARN=$(aws acm import-certificate \
  --region "$REGION" \
  --certificate fileb://"$OUTDIR/server.crt" \
  --private-key fileb://"$OUTDIR/server.key" \
  --certificate-chain fileb://"$OUTDIR/ca.crt" \
  --query CertificateArn \
  --output text)

echo "==> Importing client root CA into ACM (region: $REGION)..."
CLIENT_ARN=$(aws acm import-certificate \
  --region "$REGION" \
  --certificate fileb://"$OUTDIR/ca.crt" \
  --private-key fileb://"$OUTDIR/ca.key" \
  --query CertificateArn \
  --output text)

# ---------------------------------------------------------------------------
# 5. Print results
# ---------------------------------------------------------------------------
echo ""
echo "====================================================================="
echo "  Certificates imported. Add these to terraform.tfvars:"
echo "====================================================================="
echo ""
echo "  vpn_server_certificate_arn      = \"$SERVER_ARN\""
echo "  vpn_client_root_certificate_arn = \"$CLIENT_ARN\""
echo ""
echo "  Client cert and key for .ovpn file:"
echo "    Certificate: $OUTDIR/client.crt"
echo "    Key:         $OUTDIR/client.key"
echo "    CA:          $OUTDIR/ca.crt"
echo "====================================================================="
echo ""
echo "  NOTE: vpn-certs/ is git-ignored. Do not commit private keys."
echo ""
