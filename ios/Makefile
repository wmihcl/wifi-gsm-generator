#
# Wi-Fi Control — Theos build (Dopamine roothide, arm64e)
#
# Требования:
#   THEOS=$(HOME)/theos   (уже установлен)
#   SDK 16.5 используется для сборки; runtime — iOS 17.5.1 (DEPLOYMENT 14.0)
#
# roothide: пакеты ставятся в "rootless"-bootstrap (THEOS_PACKAGE_SCHEME=rootless),
# пути внутри dylib НЕ хардкодятся — динамический резолв jbroot (см. WFCEnv.m).
#

export TARGET       = iphone:clang:latest:14.0
export ARCHS        = arm64e arm64
export PACKAGE_BUILDNAME = WifiControl
# Two package schemes:
#   make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless  (default, /var/jb, theos/theos)
#   make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide  (needs roothide/theos; empty prefix)
THEOS_PACKAGE_SCHEME ?= rootless
export THEOS_PACKAGE_SCHEME
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
export THEOS_PACKAGE_INSTALL_PREFIX =
else
export THEOS_PACKAGE_INSTALL_PREFIX = /var/jb
endif

export DEBUG        = 0
export THEOS_USE_NEW_ABI = 1
export FINALPACKAGE = 1

# --- скрипты деплоя ---
SSH_HOST ?= iphone
SSH_PORT ?= 2222
PKG_DIR   = packages

include $(THEOS)/makefiles/common.mk

SUBPROJECTS += Tweak
SUBPROJECTS += Tests

include $(THEOS_MAKE_PATH)/aggregate.mk

# ---------- вспомогательные цели ----------
.PHONY: device-install device-app firmware-info logs diag clean-all

# собрать, скопировать .deb и поставить на устройство
device-install: package
	@latest=$$(ls -t $(PKG_DIR)/*.deb | head -1); \
	  echo "[deploy] $$latest"; \
	  scp -P $(SSH_PORT) -o StrictHostKeyChecking=no "$$latest" root@127.0.0.1:/var/mobile/wifcontrol.deb && \
	  ssh -p $(SSH_PORT) root@127.0.0.1 "dpkg -i --force-overwrite /var/mobile/wifcontrol.deb; rm -f /var/mobile/wifcontrol.deb; killall -9 Preferences SpringBoard 2>/dev/null || true"

# установка только app-иконки (для отладки UI без respring)
device-app: package
	@latest=$$(ls -t $(PKG_DIR)/*.deb | head -1); \
	  ssh -p $(SSH_PORT) root@127.0.0.1 "dpkg -i --force-overwrite /var/jb/var/mobile/wifcontrol.deb 2>/dev/null || true"; \
	  scp -P $(SSH_PORT) "$$latest" root@127.0.0.1:/var/mobile/wifcontrol.deb && \
	  ssh -p $(SSH_PORT) root@127.0.0.1 "dpkg -i /var/mobile/wifcontrol.deb; rm -f /var/mobile/wifcontrol.deb; uicache -a"

firmware-info:
	ssh -p $(SSH_PORT) root@127.0.0.1 'sw_vers; uname -a; dpkg -l | grep -iE "roothide|ellekit|dopamine" | head'

logs:
	ssh -p $(SSH_PORT) root@127.0.0.1 'tail -n 200 /var/mobile/Library/Logs/WifiControl.log 2>/dev/null; echo ---; tail -n 60 /var/containers/Bundle/Application/var/mobile/Library/Logs/WifiControl.log 2>/dev/null'

diag:
	ssh -p $(SSH_PORT) root@127.0.0.1 'grep -E "DIAG|MIRROR_MISMATCH|GUARD_LATCHED" /var/mobile/Library/Logs/WifiControl.log 2>/dev/null | tail -n 100'
