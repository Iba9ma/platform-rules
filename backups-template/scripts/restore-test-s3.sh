#!/usr/bin/env bash
# يفك آخر نسخة ملفات لمنصة مخزنها S3 ويقارن الأسماء والأحجام بالمخزن الحالي ( قراءة فقط )
set -euo pipefail
: "${PLATFORM:?}" "${S3_ENDPOINT:?}" "${S3_BUCKET:?}" "${AWS_ACCESS_KEY_ID:?}" "${AWS_SECRET_ACCESS_KEY:?}" "${AWS_REGION:?}" "${BACKUP_PASSPHRASE:?}"
file="$(ls -1 data/${PLATFORM}/files-*.tar.gz.gpg | sort | tail -1)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export AWS_CONFIG_FILE="$work/aws.conf"
aws configure set default.s3.addressing_style path
gpg --batch --quiet --pinentry-mode loopback --passphrase "$BACKUP_PASSPHRASE" --decrypt "$file" | tar -C "$work" -xz
( cd "$work/files" && find . -type f -printf '%s %P\n' | sort ) > "$work/restored.txt"
aws s3api list-objects-v2 --bucket "$S3_BUCKET" --endpoint-url "$S3_ENDPOINT" --output json \
  | jq -r '.Contents[]? | "\(.Size) \(.Key)"' | sort > "$work/live.txt"
echo "ملفات المخزن : $(wc -l < "$work/live.txt") ، ملفات النسخة : $(wc -l < "$work/restored.txt")"
# لا نطبع الأسماء. نفشل إذا نقص من النسخة ملف موجود في المخزن
missing="$(comm -23 "$work/live.txt" "$work/restored.txt" | wc -l)"
if [ "$missing" -gt 0 ]; then echo "ملفات ناقصة أو مختلفة : $missing" >&2; exit 1; fi
echo "نجح استرجاع الملفات : $PLATFORM"
