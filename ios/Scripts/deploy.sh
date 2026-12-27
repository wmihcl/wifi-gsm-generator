#!/bin/bash
#
#  deploy.sh — сборка + подпись + установка на устройство по SSH.
#
#  Использование:
#    ./Scripts/deploy.sh            # собрать и установить твик
#    ./Scripts/deploy.sh test       # собрать и прогнать юнит-тесты
#    ./Scripts/deploy.sh logs       # показать лог твика с устройства
#    ./Scripts/deploy.sh diag       # только DIAG / GUARD / MIRROR_MISMATCH
#
#  Требует: iproxy 2222 22 и SSH-алиас iphone (см. ~/.ssh/config)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

export THEOS="${THEOS:-$HOME/theos}"
export TARGET=iphone:clang:latest:15.0
export ARCHS="arm64e"

# В окружении может стоять THEOS_PACKAGE_SCHEME=roothide — схемы в Theos нет,
# поэтому фиксируем rootless (roothide использует тот же layout).
unset THEOS_PACKAGE_SCHEME
export THEOS_PACKAGE_SCHEME=rootless
export FINALPACKAGE=1

SSH_HOST="${SSH_HOST:-iphone}"
SSH_PORT="${SSH_PORT:-2222}"
ENT="$ROOT/Tests/ents.plist"

# Зеркало конфига: путь, читаемый ВСЕМИ процессами (включая Preferences).
# Из шелла тот же каталог: /rootfs/private/var/mobile/Library/RootHide/...
MIRROR_DIR=/var/mobile/Library/RootHide/WifiControl
MIRROR_DIR_ROOTFS=/rootfs/private/var/mobile/Library/RootHide
LOG_PATH=/var/mobile/Library/RootHide/Logs/WifiControl.log

red()   { printf '\033[1;31m%s\033[0m\n' "$*"; }
green() { printf '\033[1;32m%s\033[0m\n' "$*"; }
blue()  { printf '\033[1;36m%s\033[0m\n' "$*"; }

need_ssh() {
    if ! ssh -o BatchMode=yes -o ConnectTimeout=5 "$SSH_HOST" true 2>/dev/null; then
        red "Нет SSH до $SSH_HOST. Запусти: iproxy $SSH_PORT 22"
        exit 1
    fi
}

# Установка бинаря атомарно: scp в .tmp + mv.
# Перезапись по ходу запуска процесса jetsam убивает (exit 137).
install_file() {
    local src="$1" dst="$2"
    scp -P "$SSH_PORT" -q "$src" "$SSH_HOST:${dst}.tmp"
    ssh "$SSH_HOST" "chmod 0755 '${dst}.tmp' && mv -f '${dst}.tmp' '${dst}'"
}

cmd="${1:-build}"

case "$cmd" in
  test)
    need_ssh
    blue "== сборка тестов =="
    make -C Tests

    blue "== подпись (ldid на Mac) =="
    # Три условия работоспособности на roothide/17.5.1:
    #  1) arm64e-срез (Theos перезаписывает fat-бинарь своей подписью);
    #  2) явный -I (Identifier не должен совпадать с именем файла);
    #  3) entitlements platform-application + no-container.
    SIGNED="$(mktemp -d)/WiFiGsmGenTests"
    TESTBIN="$(find Tests/.theos/obj -type f -name WiFiGsmGenTests -not -path "*dSYM*" | head -1)"
    cp "$TESTBIN" "$SIGNED"
    ldid -S"$ENT" -Icom.wificontrol.tests "$SIGNED"

    blue "== установка и запуск =="
    install_file "$SIGNED" /var/jb/usr/bin/WiFiGsmGenTests
    ssh "$SSH_HOST" '/var/jb/usr/bin/WiFiGsmGenTests; echo "EXIT=$?"'
    ;;

  logs)
    need_ssh
    ssh "$SSH_HOST" "tail -n 200 '$LOG_PATH' 2>/dev/null ||
                     tail -n 200 '${MIRROR_DIR_ROOTFS}/Logs/WifiControl.log' 2>/dev/null"
    ;;

  diag)
    need_ssh
    ssh "$SSH_HOST" "grep -hE '\\[DIAG\\]|MIRROR_MISMATCH|GUARD_' '$LOG_PATH' 2>/dev/null | tail -n 200"
    ;;

  config)
    # Показать текущий конфиг с устройства
    need_ssh
    ssh "$SSH_HOST" "cat '$MIRROR_DIR/mirror.json' 2>/dev/null ||
                     cat '${MIRROR_DIR_ROOTFS}/WifiControl/mirror.json' 2>/dev/null"
    ;;

  build|"")
    blue "== сборка твика =="
    make -C Tweak

    need_ssh
    blue "== подпись dylib =="
    SIGNED="$(mktemp -d)/WifiControl.dylib"
    # FINALPACKAGE=1 → путь без /debug; ищем устойчиво.
    DYLIB="$(find Tweak/.theos/obj -name WifiControl.dylib -not -path "*dSYM*" | head -1)"
    cp "$DYLIB" "$SIGNED"
    # ВАЖНО: dylib подписывается БЕЗ entitlements.
    # С platform-application/no-container ellekit молча НЕ грузит твик
    # (в процессе он есть, dlopen проходит, но хуки не ставятся).
    # Рабочие твики (CraneSB, NDIVCam) тоже без entitlements.
    ldid -S -IWifiControl.dylib "$SIGNED"

    blue "== установка =="
    install_file "$ROOT/Tweak/WifiControl.plist" /var/jb/usr/lib/TweakInject/WifiControl.plist
    install_file "$SIGNED" /var/jb/usr/lib/TweakInject/WifiControl.dylib
    # plist должен быть 0644 (0755 ellekit пропускает), плюс
    # roothide-патч-симлинк как у остальных твиков.
    ssh "$SSH_HOST" "chmod 0644 /var/jb/usr/lib/TweakInject/WifiControl.plist; \
                     ln -sf /usr/lib/DynamicPatches/AutoPatches.dylib \
                            /var/jb/usr/lib/TweakInject/WifiControl.dylib.roothidepatch" || true

    ssh "$SSH_HOST" "mkdir -p '$MIRROR_DIR' && killall -9 Preferences 2>/dev/null || true"
    green "OK. Открыть Настройки → Wi-Fi, затем: ./Scripts/deploy.sh logs"
    ;;

  *)
    red "Неизвестная команда: $cmd"
    echo "Доступно: build | test | logs | diag | config"
    exit 1
    ;;
esac
