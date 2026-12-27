#
# Tweak target — WifiControl.dylib
#
# Файлы перечислены с полными относительными путями (от корня проекта).
# `make test` в корне собирает всё, включая Tests (см. Tests/Makefile).
#
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = WifiControl

WifiControl_FILES = \
    Core/WFCEnv.m \
    Core/WFCLog.m \
    Core/WFCGuard.m \
    Core/WFCNetEntry.m \
    Core/WFCConfig.m \
    Core/WFCConfigStore.m \
    Core/WFCWire.m \
    Core/WFCNetPlan.m \
    Core/WFCScanRecordFactory.m \
    Core/WFCNetworkGuard.m \
    Hooks/WFCPreferencesHooks.m \
    Hooks/WFCProbe.m \
    Hooks/WFCModernHooks.m \
    Hooks/WFCCStatusDomainHooks.xm \
    Hooks/WFCScanListHooks.xm \
    Hooks/WFCNetworkGuardHooks.xm \
    Tweak.xm

WifiControl_FRAMEWORKS = Foundation UIKit CoreFoundation CoreGraphics NetworkExtension
WifiControl_PRIVATE_FRAMEWORKS =
WifiControl_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
# CaptiveNetwork(CNCopyCurrentNetworkInfo): .tbd в SDK нет,
# а библиотека есть в системе → разрешаем динамическое разрешение символа.
# -Wl,-no_dead_strip_inits_and_terms: без него линкер выбрасывает
# __mod_init_func (наш @constructor) из dylib, и твик загружается,
# но НИКОГДА не инициализируется — хуки не ставятся.
# -Wl,-U,_WFCKeepConstructor + no_dead_strip_inits_and_terms:
# без них линкер выбрасывает __mod_init_func (наш @constructor),
# твик грузится, но НИКОГДА не инициализируется — хуки не ставятся.
# Убрал dynamic_lookup: он ломает валидность подписи в arm64e (PAC).
WifiControl_LDFLAGS = -L$(THEOS)/lib -Wl,-no_dead_strip_inits_and_terms \
                      -Wl,-U,_WFCKeepConstructor \
                      -Wl,-no_fixup_chains

include $(THEOS_MAKE_PATH)/tweak.mk

after-install::
	@install.exec "killall -9 Preferences 2>/dev/null || true"
