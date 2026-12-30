#!/bin/bash
# Run in AWS CloudShell, next to parser.zip.
#   bash deploy_tw_fix.sh                      deploy and test
#   bash deploy_tw_fix.sh --restore FILE.zip   put a backup back
set -euo pipefail
export AWS_DEFAULT_REGION=us-east-1 AWS_PAGER=""
FN=flight-parser
cd "$(dirname "$0")"

push() {
  aws lambda update-function-code --function-name "$FN" --zip-file "fileb://$1" --query LastModified --output text
  aws lambda wait function-updated --function-name "$FN"
}
fp() { unzip -p "$1" "$2" | tr -d '\r' | sha256sum | cut -c1-16; }

if [ "${1:-}" = "--restore" ]; then push "$2"; echo "已還原成 $2"; exit 0; fi

[ "$(md5sum parser.zip | cut -c1-32)" = "083526751e4a95060dd578ef0bba3647" ] || { echo "停止：parser.zip 不是這次要上的檔案"; exit 1; }

BACKUP="parser-backup-$(date +%Y%m%d-%H%M%S).zip"
curl -sf -o "$BACKUP" "$(aws lambda get-function --function-name "$FN" --query Code.Location --output text)"
echo "[1/3] 線上版本已備份：$BACKUP"
if [ "$(fp "$BACKUP" index.py)" != "efe333377e6fee08" ] || [ "$(fp "$BACKUP" subscription_gate.py)" != "6c4951263b46dd19" ]; then
  echo "停止：線上版本和預期不同，沒有做任何修改。請把這個畫面貼回給 Claude。"; exit 1
fi

push parser.zip
echo "[2/3] 新版已上傳"

# Temporary unpaid row: the parser only checks domains that have a row, and never alerts unpaid ones.
KEY='{"email":{"S":"deploytest@example.invalid"},"route":{"S":"goboss.tw"}}'
aws dynamodb put-item --table-name subscriptions --condition-expression "attribute_not_exists(email)" \
  --item '{"email":{"S":"deploytest@example.invalid"},"route":{"S":"goboss.tw"},"check_type":{"S":"domain_expiry"},"subscription_status":{"S":"pending_payment"}}'
trap 'aws dynamodb delete-item --table-name subscriptions --key "$KEY" && echo "測試資料已刪除"' EXIT

LOG=$(aws lambda invoke --function-name "$FN" --cli-binary-format raw-in-base64-out \
  --payload '{"check_type":"domain_expiry","target":"goboss.tw"}' --log-type Tail --query LogResult --output text out.json | base64 -d)
echo "$LOG"
if grep -q "expires 2027-08-18" <<<"$LOG"; then
  echo "[3/3] 成功：.tw 到期日查得到了"
else
  echo "[3/3] 失敗。還原指令：bash deploy_tw_fix.sh --restore $BACKUP"
fi
