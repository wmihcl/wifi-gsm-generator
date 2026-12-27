#
# Tests — юнит-тесты, собираемые под устройство.
#
# ВАЖНО ПРО ПОДПИСЬ:
#   На Dopamine/roothide CLI-бинарь без валидной подписи убивается jetsam
#   (SIGKILL, exit 137) ЕЩЁ ДО первого printf. Причём `ldid` на устройстве
#   тоже падает на неподписанном бинаре, поэтому подписываем НА МАКЕ:
#
#     ldid -Sents.plist .theos/obj/debug/WiFiGsmGenTests
#
#   Обязательные entitlements: platform-application, no-container.
#   НЕ добавлять com.apple.private.security.storage.AppDataContainers —
#   с ним бинарь не стартует на 17.5.1.
#
# Запуск:
#   make test        # сборка + подпись + scp + запуск по SSH
#   ./Scripts/deploy.sh test   # то же из корня проекта
#
include $(THEOS)/makefiles/common.mk

# fat-бинарь (arm64+arm64e) подписывается хуже — принудительно thin arm64e.
# Перекрываем значение из корневого Makefile, иначе получим fat, и ldid
# запишет подпись только в первый срез.
ARCHS = arm64e
# Theos вызывает mac-`ldid -S` на fat-бинаре и портит подпись. Отключаем его
# авто-подпись и подписываем сами в цели `test`.


TOOL_NAME = WiFiGsmGenTests

WiFiGsmGenTests_FILES = \
    main.m \
    TestConfigRoundTrip.m \
    TestGuard.m \
    TestMirror.m \
    TestCFPrefs.m \
    TestNetPlan.m \
    TestParseQuick.m \
    TestTweakLoad.m \
    TestRecordFactory.m \
    ../Tweak/Core/WFCEnv.m \
    ../Tweak/Core/WFCLog.m \
    ../Tweak/Core/WFCGuard.m \
    ../Tweak/Core/WFCNetEntry.m \
    ../Tweak/Core/WFCConfig.m \
    ../Tweak/Core/WFCConfigStore.m \
    ../Tweak/Core/WFCNetPlan.m \
    ../Tweak/Core/WFCScanRecordFactory.m

WiFiGsmGenTests_FRAMEWORKS = Foundation CoreFoundation
WiFiGsmGenTests_CFLAGS = -fobjc-arc -DTEST=1 -Wno-unused-function
WiFiGsmGenTests_INSTALL_PATH = /usr/bin

include $(THEOS_MAKE_PATH)/tool.mk

# ------------------------------------------------------------------ test
SSH_HOST ?= iphone
ENTS     := $(CURDIR)/ents.plist

.PHONY: test test-remote

test: all
	@echo "==> sign (ldid на mac)"
	@# Три подводных камня roothide/17.5.1 (проверено на устройстве):
	@#  1) Theos в конце сборки перезаписывает $(THEOS_OBJ_DIR)/WiFiGsmGenTests
	@#     СВОЕЙ подписью (ldid -S без entitlements) → берём arm64e-срез.
	@#  2) CodeDirectory.Identifier = имя файла при подписи. Задаём явный
	@#     -Icom.wificontrol.tests (иначе mac-ldid даёт нестабильный результат).
	@#  3) jetsam убивает бинарь, если файл перезаписан ПО ХОДУ запуска
	@#     по тому же пути. Поэтому scp идёт в .wct.tmp + mv (атомарно).
	@rm -rf /tmp/wfc-sign && mkdir -p /tmp/wfc-sign
	@cp $(THEOS_OBJ_DIR)/arm64e/WiFiGsmGenTests /tmp/wfc-sign/WiFiGsmGenTests
	@ldid -S$(ENTS) -Icom.wificontrol.tests /tmp/wfc-sign/WiFiGsmGenTests
	@echo "==> deploy (scp → tmp → mv)"
	@scp -P 2222 -q /tmp/wfc-sign/WiFiGsmGenTests \
	    $(SSH_HOST):/var/jb/usr/bin/.wct.tmp
	@ssh $(SSH_HOST) 'chmod 0755 /var/jb/usr/bin/.wct.tmp && \
	    mv -f /var/jb/usr/bin/.wct.tmp /var/jb/usr/bin/WiFiGsmGenTests && \
	    /var/jb/usr/bin/WiFiGsmGenTests; echo "EXIT=$$?"'

test-remote:
	@ssh $(SSH_HOST) '/var/jb/usr/bin/WiFiGsmGenTests; echo "EXIT=$$?"'
