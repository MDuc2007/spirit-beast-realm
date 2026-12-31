#!/usr/bin/env bash
# Đăng build/SpiritBeastRealm.rbxl lên place đã có trên Roblox:  bash tools/publish.sh <PlaceId>
# Khoá API không nằm trong file này. Trên phiên cloud, khoá lưu trong Network secrets và được tự gắn vào yêu cầu.
# Chạy ở máy khác thì đặt biến môi trường ROBLOX_API_KEY trước khi gọi.
set -euo pipefail
T="$(cd "$(dirname "$0")/.." && pwd)"; ID="${1:?Thiếu PlaceId}"; FILE="${2:-$T/build/SpiritBeastRealm.rbxl}"
[[ "$ID" =~ ^[0-9]+$ ]] || { echo "PlaceId phải là số"; exit 1; }
[ -s "$FILE" ] || { echo "Không thấy $FILE"; exit 1; }
[ -z "$(find "$T/src" -newer "$FILE" -type f | head -1)" ] || { echo "Mã nguồn mới hơn file build, hãy chạy tools/build.sh và tools/test.sh trước"; exit 1; }
API=https://apis.roblox.com/assets/v1; KEY=(); [ -n "${ROBLOX_API_KEY:-}" ] && KEY=(-H "x-api-key: $ROBLOX_API_KEY")
R=$(curl -sS -m 120 -w '\n%{http_code}' -X PATCH "$API/assets/$ID" ${KEY[@]+"${KEY[@]}"} \
  --form-string "request={\"assetId\": $ID, \"assetType\": \"Place\", \"published\": true}" \
  -F "fileContent=@$FILE;type=application/octet-stream")
CODE="${R##*$'\n'}"; BODY="${R%$'\n'*}"; echo "HTTP $CODE $BODY"; [ "$CODE" = 200 ] || exit 1
OP=$(printf '%s' "$BODY" | python3 -c 'import json,sys; d=json.load(sys.stdin); print((d.get("path") or "operations/"+d["operationId"]).split("/")[-1])')
for _ in $(seq 20); do
  S=$(curl -sS -m 30 "$API/operations/$OP" ${KEY[@]+"${KEY[@]}"})
  if printf '%s' "$S" | grep -q '"done": *true'; then echo "$S"; printf '%s' "$S" | grep -q '"error"' && exit 1; exit 0; fi
  sleep 3
done
echo "Chưa có kết quả sau 1 phút, mã theo dõi: $OP"; exit 1
