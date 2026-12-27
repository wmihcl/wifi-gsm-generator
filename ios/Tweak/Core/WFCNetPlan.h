//
//  WFCNetPlan.h
//  ПРАВИЛО ПОТОЛКА (БАГ8) — чистые функции, без UIKit/Logos.
//
//  «До 20 сетей» — это ПОТОЛОК, а не цель.
//   0 найдено  → 0 сетей в списке
//   1 найдена  → 1 подключённая + 0 в списке
//   5 найдено  → 1 подключённая + 4 в списке
//   40 найдено → обрезка до 20
//
//  Здесь же — фильтрация реальных сетей (hideRealNetworks) и подмешивание
//  пользовательских (extraNetworks) в список сканирования.
//  Всё — чистые функции: их проверяет TestNetPlan на устройстве.
//

#import <Foundation/Foundation.h>
#import "WFCConfig.h"
#import "WFCNetEntry.h"

NS_ASSUME_NONNULL_BEGIN

/// Сколько сетей помещается в список при заданном числе «найденных».
/// Первая всегда считается подключённой (она в списке не дублируется).
/// @param foundCount сколько сетей реально найдено (может быть 0)
/// @return итоговое количество строк в списке «Доступные сети», 0..WFCNetCeiling
FOUNDATION_EXPORT NSInteger WFCNetPlanScanCount(NSInteger foundCount);

/// Применить план к списку реальных записей:
///  * connectedEntry (если не nil) — выкидывается из списка (она в плашке),
///  * если hideReal — реальные записи удаляются целиком,
///  * extra (пользовательские) добавляются в начало,
///  * результат обрезается по WFCNetCeiling.
///
/// @param realEntries     реальные записи (WFNetworkScanRecord и т.п.)
/// @param connectedEntry  запись текущей сети (может быть nil)
/// @param extra           пользовательские записи из конфига
/// @param hideReal        убирать ли реальные записи
/// @return новый массив (не мутирует входные)
FOUNDATION_EXPORT NSArray *_Nullable WFCNetPlanScanList(NSArray *_Nullable realEntries,
                                                        id _Nullable connectedEntry,
                                                        NSArray<WFCNetEntry *> *_Nullable extra,
                                                        BOOL hideReal);

/// ТОЛЬКО фильтрация и обрезка РЕАЛЬНЫХ записей — без добавления чужих
/// объектов. Нужно там, где система кладёт результат в NSSet/сравнивает
/// по классу (WFNetworkListController._updateViewControllerScanResults).
/// БАГ: если подмешать WFCNetEntry в массив WFNetworkScanRecord, система
/// падает на [NSSet setWithSet:] с NSInvalidArgumentException.
FOUNDATION_EXPORT NSArray *_Nullable WFCNetPlanFilterReal(NSArray *_Nullable realEntries,
                                                          id _Nullable connectedEntry,
                                                          BOOL hideReal);

/// Нужно ли показать конкретную реальную запись (для поштучного фильтра).
FOUNDATION_EXPORT BOOL WFCNetPlanShouldShowReal(id _Nullable entry,
                                               id _Nullable connectedEntry,
                                               BOOL hideReal);

NS_ASSUME_NONNULL_END
