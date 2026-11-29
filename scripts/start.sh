#!/bin/sh
set -e
. "$(dirname "$0")/env.sh"

az account show > /dev/null 2>&1 || az login
az account show --query "{subscription:name, user:user.name}" -o table

STATE=$(az postgres flexible-server show -g "$RG" -n "$PG" --query state -o tsv)
echo "PostgreSQL 상태: $STATE"
if [ "$STATE" = "Stopped" ]; then
  echo "PostgreSQL 시작 중... (몇 분 걸림)"
  az postgres flexible-server start -g "$RG" -n "$PG" -o none
fi
echo "PostgreSQL 상태: $(az postgres flexible-server show -g "$RG" -n "$PG" --query state -o tsv)"

MYIP=$(curl -s https://api.ipify.org)
az postgres flexible-server firewall-rule create -g "$RG" --server-name "$PG" \
  --name "infra-$(date +%m%d)" --start-ip-address "$MYIP" --end-ip-address "$MYIP" -o none
echo "방화벽에 내 IP 등록: $MYIP"
