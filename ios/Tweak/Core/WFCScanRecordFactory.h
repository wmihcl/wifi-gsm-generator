//
//  WFCScanRecordFactory.h
//  Создание НАСТОЯЩИХ WFNetworkScanRecord из пользовательских записей.
//
//  ЗАЧЕМ:
//   Система кладёт массив из -networks в NSSet/сортирует по классу и
//   ожидает ТОЛЬКО WFNetworkScanRecord (см. README 4.5 — падение
//   Preferences с SIGABRT). Свои объекты (WFCNetEntry) туда класть нельзя.
//   Значит создаём настоящий экземпляр класса и заполняем его сеттерами.
//
//  РАЗВЕДАНО ПРО WFCNetworkScanRecord (iOS 17.5.1, Preferences):
//    суперкласс: NSObject, есть -init
//    49 свойств / 44 ivar
//    нужные сеттеры:
//      setSsid:(NSString)            setBssid:(NSString)
//      setRssi:(NSInteger)           setChannel:(NSNumber)
//      setSecurityMode:(long long)   setSecurityModeExt:(long long)
//      setSecure:(BOOL)              setKnown:(BOOL)
//      setHidden:(BOOL)              setPopular:(BOOL)
//
//  ВСЁ делается через objc_msgSend по строковым селекторам: заголовков
//  классов нет, а жёсткая привязка к селекторам упадёт, если в другой
//  прошивке сеттер переименуют. Каждый вызов проверяется
//  respondsToSelector:.
//

#import <Foundation/Foundation.h>
#import "WFCNetEntry.h"

NS_ASSUME_NONNULL_BEGIN

/// Доступна ли фабрика в этом процессе (есть ли класс WFNetworkScanRecord).
FOUNDATION_EXPORT BOOL WFCScanRecordFactoryAvailable(void);

/// Создать WFNetworkScanRecord из записи конфига.
/// Возвращает nil, если класс отсутствует или объект создать не удалось.
FOUNDATION_EXPORT id _Nullable WFCScanRecordMakeFromEntry(WFCNetEntry *entry);

/// Создать пачку. Все элементы — WFNetworkScanRecord (или nil-пропуски).
/// @param maxCount потолок (обычно WFCNetCeiling)
FOUNDATION_EXPORT NSArray *_Nullable WFCScanRecordMakeFromEntries(NSArray<WFCNetEntry *> *_Nullable entries,
                                                                 NSInteger maxCount);

NS_ASSUME_NONNULL_END
