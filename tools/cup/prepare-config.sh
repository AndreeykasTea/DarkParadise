#!/usr/bin/env bash
# Готовит config/ для запуска Dark Paradise на движке Cup:
#   tools/cup/prepare-config.sh
# 1. Копирует из config/example/ файлы, которых ещё нет в config/ (уже лежащие не трогает).
#    Без config.txt и game_options.txt DP берёт значения по умолчанию: другой темп сервера
#    и скорость движения.
# 2. Комментирует GUEST_BAN в config/config.txt: в Cup игроки пока входят гостями по имени,
#    с GUEST_BAN их не пустит. Не запускайте на сервере, где нужен вход только по ckey.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
CFG="$ROOT/config"
[[ -d "$CFG/example" ]] || { echo "нет $CFG/example" >&2; exit 1; }

copied=0
for f in "$CFG/example/"*; do
	[[ -f "$f" ]] || continue
	dst="$CFG/$(basename "$f")"
	if [[ ! -e "$dst" ]]; then
		cp "$f" "$dst"
		copied=$((copied + 1))
	fi
done
echo "скопировано из config/example: $copied"

if grep -qE '^GUEST_BAN([[:space:]]|$)' "$CFG/config.txt"; then
	sed -i.bak -E 's/^(GUEST_BAN)([[:space:]]|$)/# \1 (выключено для Cup: вход гостями по имени)\2/' "$CFG/config.txt"
	rm -f "$CFG/config.txt.bak"
	echo "GUEST_BAN выключен в config/config.txt"
else
	echo "GUEST_BAN уже выключен"
fi
