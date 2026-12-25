#!/usr/bin/env bash
# ينسخ مخزن ملفات متوافق مع S3 ( مثل مخزن Neon ) لمنصة واحدة ثم يضغطه ويشفّره في data/<المنصة>/ . قراءة فقط من المخزن
# يحتاج : PLATFORM و S3_ENDPOINT و S3_BUCKET و AWS_ACCESS_KEY_ID و AWS_SECRET_ACCESS_KEY و AWS_REGION و BACKUP_PASSPHRASE
set -euo pipefail
: "${PLATFORM:?}" "${S3_ENDPOINT:?}" "${S3_BUCKET:?}" "${AWS_ACCESS_KEY_ID:?}" "${AWS_SECRET_ACCESS_KEY:?}" "${AWS_REGION:?}" "${BACKUP_PASSPHRASE:?}"
day="$(date -u +%F)"
out="data/${PLATFORM}"
mkdir -p "$out"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/files"
export AWS_CONFIG_FILE="$work/aws.conf"
aws configure set default.s3.addressing_style path
aws s3 sync "s3://${S3_BUCKET}" "$work/files" --endpoint-url "$S3_ENDPOINT" --only-show-errors
tar -C "$work" -czf "$work/files.tar.gz" files
gpg --batch --yes --pinentry-mode loopback --passphrase "$BACKUP_PASSPHRASE" \
    --symmetric --cipher-algo AES256 --output "${out}/files-${day}.tar.gz.gpg" "$work/files.tar.gz"
echo "تم : ${out}/files-${day}.tar.gz.gpg ($(find "$work/files" -type f | wc -l) ملف)"
