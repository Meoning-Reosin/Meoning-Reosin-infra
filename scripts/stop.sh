#!/bin/sh
set -e
. "$(dirname "$0")/env.sh"

echo "PostgreSQL 중지 중..."
az postgres flexible-server stop -g "$RG" -n "$PG" -o none
echo "PostgreSQL 상태: $(az postgres flexible-server show -g "$RG" -n "$PG" --query state -o tsv)"
