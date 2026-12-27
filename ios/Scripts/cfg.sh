#!/bin/bash
#
#  cfg.sh — запись конфига В ОБА пространства имён roothide.
#
#  КЛЮЧЕВОЕ ОТКРЫТИЕ (iOS 17.5.1 / roothide):
#    SSH-селл живёт в JBROOT (/ = баллон), а Preferences/SpringBoard —
#    в ROOTFS. Каталоги с ОДНИМ И ТЕМ ЖЕ путём в этих двух корнях —
#    РАЗНЫЕ:
#       jb:     /var/mobile/Library/RootHide/WifiControl/...
#       rootfs: /rootfs/private/var/mobile/Library/RootHide/WifiControl/...
#    Пишем в оба, иначе из шелла видно один конфиг, а твик читает другой.
#
#  Использование:
#    ./Scripts/cfg.sh show
#    ./Scripts/cfg.sh push  <file.json>
#    ./Scripts/cfg.sh set   key=value [key=value ...]
#
set -euo pipefail

SSH_HOST="${SSH_HOST:-iphone}"
SSH_PORT="${SSH_PORT:-2222}"

JB_DIR=/var/mobile/Library/RootHide/WifiControl
RF_DIR=/rootfs/private/var/mobile/Library/RootHide/WifiControl

red()   { printf '\033[1;31m%s\033[0m\n' "$*"; }
green() { printf '\033[1;32m%s\033[0m\n' "$*"; }

need_ssh() {
    ssh -o BatchMode=yes -o ConnectTimeout=5 "$SSH_HOST" true 2>/dev/null || {
        red "Нет SSH до $SSH_HOST (iproxy $SSH_PORT 22)"; exit 1; }
}

restart_prefs() {
    ssh "$SSH_HOST" "killall -9 Preferences 2>/dev/null; sleep 1" || true
}

cmd="${1:-show}"

case "$cmd" in
  show)
    need_ssh
    echo "=== jb (как видит шелл) ==="
    ssh "$SSH_HOST" "cat $JB_DIR/mirror.json 2>/dev/null"
    echo
    echo "=== rootfs (как видит Preferences) ==="
    ssh "$SSH_HOST" "cat $RF_DIR/mirror.json 2>/dev/null"
    ;;

  push)
    need_ssh
    SRC="${2:?укажи JSON-файл}"
    [ -f "$SRC" ] || { red "нет файла $SRC"; exit 1; }
    # кладём в .tmp и переименовываем — атомарно в ОБА корня
    # ВАЖНО: `scp host:/rootfs/...` резолвится через JB-корень, поэтому
    # содержимое передаём через stdin (ssh + cat) — путь писать НЕЛЬЗЯ
    # нигде, где он мог бы быть переинтерпретирован.
    for base in "$JB_DIR" "$RF_DIR"; do
        ssh "$SSH_HOST" "mkdir -p '$base'"
        ssh "$SSH_HOST" "cat > '$base/.mirror.tmp'" < "$SRC"
        ssh "$SSH_HOST" "mv -f '$base/.mirror.tmp' '$base/mirror.json' && \
                         cp -f '$base/mirror.json' '$base/config.json' && \
                         chmod 0644 '$base'/mirror.json '$base'/config.json"
    done
    restart_prefs
    green "OK: конфиг записан в jb и rootfs"
    ssh "$SSH_HOST" "grep -o '\"currentSSID\": *\"[^\"]*\"' $RF_DIR/mirror.json | head -1"
    ;;

  set)
    need_ssh
    shift
    # собираем JSON на маке из key=value
    TMP="$(mktemp).json"
    python3 - "$TMP" "$@" <<'PY'
import json, sys
out, pairs = sys.argv[1], sys.argv[2:]
cfg = {}
for p in pairs:
    k, _, v = p.partition('=')
    if v.lower() in ('true','false'):
        cfg[k] = (v.lower() == 'true')
    else:
        try: cfg[k] = int(v)
        except ValueError: cfg[k] = v
json.dump(cfg, open(out, 'w'), ensure_ascii=False, indent=2)
PY
    "$0" push "$TMP"
    ;;

  *)
    red "Неизвестная команда: $cmd"
    echo "Доступно: show | push <file> | set key=value ..."
    exit 1
    ;;
esac
