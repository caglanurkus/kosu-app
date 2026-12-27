# Koşu Uygulaması İlk Sürüm Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Adımla yaşayan karakteri, koşu kaydı ve istatistikleri, 16 rozeti, 3D harita turu ve paylaşılabilir koşu GIF'i olan, tamamen telefonda çalışan bir iPhone uygulaması.

**Architecture:** Bütün hesaplar arayüzden bağımsız yerel bir Swift paketinde (`KosuKit`) durur ve Mac'te `swift test` ile denenir. `Kosu` uygulaması bu paketi sensörlere (Core Motion, Core Location) ve SwiftUI ekranlarına bağlar. Sensörler protokol arkasındadır, simülatörde sahteleri kullanılır.

**Tech Stack:** Swift, SwiftUI, SwiftData, Core Motion, Core Location, ImageIO, AVFoundation, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-27-kosu-app-design.md`

## Global Constraints

- En düşük iOS 18. Paket ayrıca `.macOS(.v15)` destekler, yalnızca testler için.
- Dış paket yok. Sunucu ve üyelik yok. Ağ yalnızca MapKit harita görüntüsü için kullanılır.
- Arayüz metinleri Türkçe, kod adları İngilizce.
- GPS yalnızca koşu sırasında açık. Yalnızca "Uygulama kullanılırken" konum izni istenir.
- Karakter ölmez; seviye, rozet ve eşya geri alınmaz.
- Paylaşılan görselde harita, adres ya da koordinat bulunmaz.
- Bundle ID: `com.codcreater1.kosu`. Her görev kendi dalında yapılır ve ayrı bir PR olur; PR'ları kullanıcı birleştirir.

## Review Focus

1. **Kırmızı ışıkta beklemek:** GPS titremesi mesafeyi artırmamalı (Task 4).
2. **Duraklatıp başka yerde devam etmek:** aradaki yol mesafeye eklenmemeli, rotada çizgi olmamalı (Task 4, 9).
3. **7 günlük sınırdaki gün:** telefon o günün yalnızca bir kısmını verirse kayıtlı toplam düşmemeli (Task 2).
4. **Koşu ortasında uygulamanın kapanması:** koşu kaybolmamalı, kapalı geçen süre koşuya eklenmemeli (Task 5).
5. **Bugünün hedefi henüz dolmamışken:** dünkü seri bozulmuş sayılmamalı (Task 7).

## Dosya Yapısı

```
Kosu.xcodeproj/            klasörle eşlenen (synchronized) tek uygulama hedefi
Kosu/
  KosuApp.swift, AppModel.swift, RunSession.swift   giriş, ekran durumu, koşu akışı
  Sensors/                 PedometerStepSource, FakeStepSource, LocationTracker
  Character/               CharacterView, CharacterArt (kareler ve eşya noktaları)
  Screens/                 Onboarding, Home, Run, RunSummary, Badges, History, Settings
  Share/                   ShareCardView, ShareRenderer
KosuKit/
  Sources/KosuCore/        saf hesaplar: gün, ruh hali, seviye, koşu, rozet, rota
  Sources/KosuStore/       SwiftData modelleri, adım eşitleme, koşu taslağı
  Sources/KosuMedia/       GIF ve video yazıcı
  Tests/                   her hedef için testler
```

Test komutu: `swift test --package-path KosuKit`
Derleme komutu: `xcodebuild -project Kosu.xcodeproj -scheme Kosu -destination 'generic/platform=iOS Simulator' build`

---

### Task 1: Proje iskeleti, gün, ruh hali ve seviye

**Files:**
- Create: `Kosu.xcodeproj/project.pbxproj`, `Kosu/KosuApp.swift`, `KosuKit/Package.swift`
- Create: `KosuKit/Sources/KosuCore/{DayKey,DayRecord,Mood,Level}.swift`
- Test: `KosuKit/Tests/KosuCoreTests/{DayKeyTests,MoodTests,LevelTests}.swift`

**Interfaces — Produces:**
```swift
public struct DayKey: Hashable, Comparable, Codable, Sendable {
  public let year, month, day: Int
  public init(year: Int, month: Int, day: Int)
  public init(_ date: Date, calendar: Calendar)
  public func start(in calendar: Calendar) -> Date
  public func adding(days: Int, calendar: Calendar) -> DayKey
}
public struct DayRecord: Equatable, Sendable { day: DayKey; steps: Int; goal: Int; countsForBadges: Bool; var goalMet: Bool }
public enum Mood: String, Sendable { case sleeping, awake, walking, dancing, running
  public static func current(steps: Int, goal: Int, isRunning: Bool) -> Mood }
public struct Level: Equatable, Sendable { number, stepsIntoLevel, stepsForNext, stage: Int
  public init(totalSteps: Int) }
```

- [ ] **Step 1:** Paketi, boş hedefleri ve başarısız testleri yaz.

```swift
#expect(Mood.current(steps: 1_999, goal: 8_000, isRunning: false) == .sleeping)
#expect(Mood.current(steps: 2_000, goal: 8_000, isRunning: false) == .awake)
#expect(Mood.current(steps: 4_000, goal: 8_000, isRunning: false) == .walking)
#expect(Mood.current(steps: 8_000, goal: 8_000, isRunning: false) == .dancing)
#expect(Mood.current(steps: 0, goal: 8_000, isRunning: true) == .running)

#expect(Level(totalSteps: 9_999).number == 1)
#expect(Level(totalSteps: 10_000).number == 2)
#expect(Level(totalSteps: 100_000).number == 5)
#expect(Level(totalSteps: 450_000).number == 10)
#expect(Level(totalSteps: 15_000).stepsIntoLevel == 5_000)
#expect(Level(totalSteps: 15_000).stepsForNext == 20_000)
// stage: seviye 1-4 → 1, 5-9 → 2, 10 ve üstü → 3
```
`DayKeyTests`: Europe/Istanbul takviminde 23.59 ile 00.01 farklı gün verir; `adding(days: 1)` 31 Aralık'tan 1 Ocak'a geçer; Europe/Warsaw'da yaz saatine geçilen günde `adding(days: 1)` bir gün atlamaz.

- [ ] **Step 2:** `swift test --package-path KosuKit` → FAIL (tipler yok).
- [ ] **Step 3:** Dört tipi yaz. Testler → PASS.
- [ ] **Step 4:** Xcode projesini kur: `PBXFileSystemSynchronizedRootGroup` ile `Kosu/` klasörü, yerel paket olarak `KosuKit`, iOS 18.0, yalnızca iPhone, dikey. Info ayarları: `NSMotionUsageDescription` = "Adımlarını sayıp karakterini canlandırmak için.", `NSLocationWhenInUseUsageDescription` = "Koşu sırasında mesafeni ve rotanı kaydetmek için.", `UIBackgroundModes` = `location`. Paylaşılan `Kosu` scheme'ini ekle.
- [ ] **Step 5:** Derleme komutu → `BUILD SUCCEEDED`.
- [ ] **Step 6:** Commit: `feat: project skeleton with day, mood and level rules`

### Task 2: Adımları okuma ve kaydetme

**Files:**
- Create: `KosuKit/Sources/KosuStore/{Models,StepSource,StepSync}.swift`
- Create: `Kosu/Sensors/{PedometerStepSource,FakeStepSource}.swift`
- Test: `KosuKit/Tests/KosuStoreTests/StepSyncTests.swift`

**Interfaces**
- Consumes: `DayKey`, `DayRecord`
- Produces:
```swift
public protocol StepSource: Sendable { func steps(from: Date, to: Date) async throws -> Int }
@Model public final class StoredDay   // year, month, day (birlikte tekil), steps, goal, countsForBadges
@MainActor public final class StepSync {
  public init(context: ModelContext, source: StepSource, calendar: Calendar)
  public func sync(now: Date, installDay: DayKey, currentGoal: Int) async throws
  public func records() throws -> [DayRecord]          // eskiden yeniye
  public func setGoal(_ goal: Int, today: DayKey) throws // yalnızca bugünü değiştirir
}
```

- [ ] **Step 1:** Bellek içi `ModelContainer` ve sahte kaynakla başarısız testler:
  - `firstSyncReadsTodayAndSixDaysBefore`: 7 kayıt; kurulum gününden öncekilerde `countsForBadges == false`, kurulum gününde `true`.
  - `laterSyncRefetchesFromLastStoredDay`: son kayıt 2 gün öncesiyse o gün, dün ve bugün istenir.
  - `neverLowersStoredSteps`: kayıtlı 9.000, kaynak 4.000 → 9.000 kalır.
  - `goalChangeKeepsPastDays`: dün 8.000 hedefle kayıtlı; `setGoal(10_000)` sonrası dün 8.000, bugün 10.000.
  - `gapLongerThanSevenDays`: 12 gün sonra açılınca yalnızca son 7 gün istenir, eski kayıtlar durur.
  - `sourceErrorKeepsData`: kaynak hata verirse kayıtlar değişmez, hata çağırana iletilir.
- [ ] **Step 2:** Testler → FAIL.
- [ ] **Step 3:** `StepSync`'i yaz: her gün ayrı sorgulanır, `steps = max(kayıtlı, gelen)`. Testler → PASS.
- [ ] **Step 4:** `PedometerStepSource`'u `CMPedometer.queryPedometerData` ile yaz; ayrıca canlı güncelleme için `func liveSteps(from: Date) -> AsyncStream<Int>` ver. `FakeStepSource` simülatörde kullanılır (`#if targetEnvironment(simulator)`), varsayılan 6.240 adım döndürür ve `-fakeSteps <n>` açılış parametresiyle değişir.
- [ ] **Step 5:** Derleme → `BUILD SUCCEEDED`. Commit: `feat: read and store daily steps`

### Task 3: İlk açılış, ana ekran ve taslak karakter

**Files:**
- Create: `Kosu/Character/{CharacterArt,CharacterView}.swift`, `Kosu/Screens/{OnboardingView,HomeView}.swift`, `Kosu/AppModel.swift`
- Modify: `Kosu/KosuApp.swift`

**Interfaces**
- Consumes: `StepSync`, `Mood`, `Level`
- Produces:
```swift
@MainActor @Observable final class AppModel { days: [DayRecord]; todaySteps: Int; goal: Int; level: Level; mood: Mood; motionDenied: Bool
  func refresh() async }
enum ItemSlot: String, Codable, CaseIterable { case head, eyes, neck, back }  // KosuCore içinde, public
struct CharacterFrame { frameIndex: Int; anchors: [ItemSlot: CGPoint] }        // 0...1 koordinat
enum CharacterArt { static func frameCount(_ mood: Mood) -> Int; static func frame(_ mood: Mood, index: Int) -> CharacterFrame }
struct CharacterView: View { init(mood: Mood, stage: Int, items: [ItemSlot: String], frameIndex: Int) }
```

- [ ] **Step 1:** Taslak karakteri `Canvas` ile çiz: yuvarlak gövde, göz, kol, bacak; her ruh halinde en az 4 kare, üç aşamada farklı renk. Çizim yalnızca `frameIndex`'e bağlı olsun, saate bağlı olmasın; GIF aynı kareleri kullanacak. Ana ekranda kareleri `TimelineView` ilerletir.
- [ ] **Step 2:** İlk açılış: tanıtım → hareket izni → hedef (varsayılan 8.000, 1.000'lik adımlarla 2.000-30.000). Kurulum günü ve hedef `UserDefaults`'ta durur.
- [ ] **Step 3:** Ana ekran: seviye, karakter, "6.240 / 8.000", ilerleme çubuğu, rozet sayısı, "Koşuya başla". Uygulama öne gelince ve gün değişince `refresh()` çağrılır.
- [ ] **Step 4:** Hareket izni yoksa adım yerine "Adımlarını görebilmem için hareket iznini aç" ve Ayarlar düğmesi görünür; koşu düğmesi çalışmaya devam eder.
- [ ] **Step 5:** Simülatörde `-fakeSteps` 500, 3.000, 6.240 ve 9.000 ile aç. Beklenen: uyuklayan, uyanık, yürüyen, dans eden karakter; büyük yazı boyutunda taşma yok.
- [ ] **Step 6:** Commit: `feat: onboarding and home screen with draft character`

### Task 4: Koşu hesabı

**Files:**
- Create: `KosuKit/Sources/KosuCore/{TrackPoint,RunTracker,RunSummary}.swift`
- Test: `KosuKit/Tests/KosuCoreTests/RunTrackerTests.swift`

**Interfaces — Produces:**
```swift
public struct TrackPoint: Codable, Equatable, Sendable { latitude, longitude, altitude, horizontalAccuracy: Double; timestamp: Date; segment: Int }
public struct RunTracker: Codable, Sendable {
  public init(startedAt: Date)
  public private(set) var points: [TrackPoint]; distanceMeters: Double; isPaused: Bool
  @discardableResult public mutating func add(latitude: Double, longitude: Double, altitude: Double, accuracy: Double, at: Date) -> Bool
  public mutating func pause(at: Date); public mutating func resume(at: Date)
  public func activeDuration(at: Date) -> TimeInterval
  public func finish(at: Date, pedometerMeters: Double?) -> RunSummary
}
public struct RunSummary: Codable, Equatable, Sendable { id: UUID; startedAt: Date; duration: TimeInterval; distanceMeters: Double; isEstimated: Bool; points: [TrackPoint]
  public var paceSecondsPerKm: Double?   // mesafe 0 ise nil
  public var isSaveable: Bool }          // en az 200 m ve en az 60 sn
```

- [ ] **Step 1:** Başarısız testler:
  - `straightLine`: enlem boyunca 0,009° (yaklaşık 1.000 m), 5 dakikada 10 m aralıklı noktalar → 1.000 m ± 10.
  - `rejectsInaccuratePoint`: doğruluk 31 m → `false`; 30 m → `true`. Negatif doğruluk → `false`.
  - `rejectsJump`: 1 saniyede 50 m → `false`, mesafe değişmez.
  - `rejectsPointsBeforeStart`: başlangıçtan eski önbellek noktası → `false`.
  - `standingStillAddsNothing`: 2 dakika boyunca aynı yerin en fazla 2 m uzağında titreyen noktalar → 0 m.
  - `pauseBreaksSegment`: duraklat, 500 m ötede devam et → 500 m eklenmez, yeni noktaların `segment` değeri 1 artar, duraklama süreye girmez.
  - `noGpsUsesPedometer`: nokta yok, `pedometerMeters: 1_200` → 1.200 m, `isEstimated == true`.
  - `saveableLimits`: 199 m/120 sn ve 500 m/59 sn → `false`; 200 m/60 sn → `true`.
- [ ] **Step 2:** Testler → FAIL.
- [ ] **Step 3:** `RunTracker`'ı yaz. Mesafe haversine ile hesaplanır. Nokta, aynı bölümde son kabul edilen noktadan en az 5 m uzaksa eklenir; hız sınırı 10 m/sn, son kabul edilen noktaya göredir. İkiden az nokta varsa adım sayacı mesafesi kullanılır. Testler → PASS.
- [ ] **Step 4:** Commit: `feat: run distance, pause and pace rules`

### Task 5: Koşu ekranı, arka plan takibi ve kurtarma

**Files:**
- Create: `KosuKit/Sources/KosuStore/{RunDraftStore,RunStore}.swift`, `Kosu/Sensors/LocationTracker.swift`, `Kosu/Screens/{RunView,RunSummaryView}.swift`, `Kosu/RunSession.swift`
- Modify: `Kosu/Screens/HomeView.swift`, `KosuKit/Sources/KosuStore/Models.swift`
- Test: `KosuKit/Tests/KosuStoreTests/{RunDraftStoreTests,RunStoreTests}.swift`

**Interfaces**
- Consumes: `RunTracker`, `RunSummary`
- Produces:
```swift
public struct RunDraft: Codable { tracker: RunTracker; savedAt: Date; pedometerMeters: Double? }
public struct RunDraftStore { init(fileURL: URL); func save(_: RunDraft) throws; func load() -> RunDraft?; func clear() }
@MainActor public final class RunStore { init(context: ModelContext); func save(_: RunSummary) throws; func all() throws -> [RunSummary]; func delete(id: UUID) throws }
@MainActor @Observable final class RunSession { func start(); func pause(); func resume(); func finish() -> RunSummary }
```

- [ ] **Step 1:** Başarısız testler:
  - `draftRoundTrip`: kaydedilen taslak aynen okunur; `clear()` sonrası `nil`.
  - `corruptDraftIsIgnored`: bozuk dosya → `nil`, çökme yok.
  - `recoveredRunEndsAtLastSave`: 10.00'da başlayan, 10.12'de kaydedilen taslak 15.00'te kurtarılırsa süre 12 dakikadır (`finish(at: draft.savedAt)`).
  - `runStoreRoundTripAndDelete`: kaydet, listele (yeniden eskiye), sil.
- [ ] **Step 2:** Testler → FAIL. İki depoyu yaz. Testler → PASS.
- [ ] **Step 3:** `LocationTracker`: `CLLocationManager`, `activityType = .fitness`, `kCLLocationAccuracyBest`, `allowsBackgroundLocationUpdates = true`, `pausesLocationUpdatesAutomatically = false`. Konum izni ilk koşuda istenir; duraklatınca ve bitince GPS kapanır, "Devam" ile yeniden açılır.
- [ ] **Step 4:** `RunSession` taslağı 10 saniyede bir ve her duraklatmada kaydeder; bitince temizler. Koşu ekranı süre, mesafe, ortalama tempo ve koşan karakteri koyu zeminde büyük rakamlarla gösterir. 3-2-1 geri sayımdan sonra başlar, her tam kilometrede kısa kutlama ve titreşim verir. "Bitir" onay ister.
- [ ] **Step 5:** Özet ekranı: `isSaveable` değilse "Bu koşu kaydetmek için çok kısa" der ve kaydetmez. Tahmini mesafede "tahmini" yazar. Açılışta taslak varsa "Yarım kalan koşun var" sorusu: "Kaydet" / "Sil".
- [ ] **Step 6:** Simülatörde `xcrun simctl location booted start --speed=3 <nokta> <nokta>` ile koşu yap; duraklat, devam et, bitir. Ayrıca koşu sırasında uygulamayı `simctl terminate` ile kapat ve yeniden aç. Beklenen: mesafe artar, kurtarma sorusu çıkar. Konum izni reddedilmiş halde de dene: koşu başlar, çökme olmaz.
- [ ] **Step 7:** Commit: `feat: record runs in background with crash recovery`

### Task 6: Geçmiş, istatistikler ve ayarlar

**Files:**
- Create: `KosuKit/Sources/KosuCore/RunStats.swift`; Test: `KosuKit/Tests/KosuCoreTests/RunStatsTests.swift`
- Create: `Kosu/Screens/{HistoryView,SettingsView}.swift`
- Modify: `Kosu/Screens/HomeView.swift`

**Interfaces — Consumes:** `RunStore.all()`, `RunStore.delete(id:)`, `StepSync.setGoal(_:today:)`

**Interfaces — Produces:**
```swift
public struct Split: Equatable, Sendable { kilometer: Int; meters: Double; duration: TimeInterval }
public enum RunStats { static func splits(_: RunSummary) -> [Split]
  static func fastest(meters: Double, in: RunSummary) -> TimeInterval?   // koşu daha kısaysa ya da tahminiyse nil
  static func weeklyMeters(_: [RunSummary], calendar: Calendar) -> [(weekStart: DayKey, meters: Double)] }
```

- [ ] **Step 0:** `RunStats` için önce testler: 2,5 km sabit tempoda 3 bölüm (sonuncusu 500 m); duraklatma km süresine girmez; tahmini koşu → boş; pazar 23.59 ve pazartesi 00.01 ayrı haftalara düşer. Özet ekranına Swift Charts ile tempo ve yükseklik grafiği, geçmişe haftalık km ve rekorlar eklenir.
- [ ] **Step 1:** Geçmiş: tarih, mesafe, süre, tempo; satıra dokununca özet; kaydırarak silmede onay. Boşken "Henüz koşu yok. İlk koşunda karakterin de seninle gelir."
- [ ] **Step 2:** Ayarlar: hedef (Task 3 ile aynı aralık), izin durumları ve Ayarlar bağlantısı, "Verilerin yalnızca bu telefonda durur; uygulamayı silersen onlar da silinir."
- [ ] **Step 3:** Simülatörde koşu sil ve hedefi 10.000 yap. Beklenen: koşu listeden kalkar, ana ekran yeni hedefi gösterir, yeniden açınca ikisi de korunur.
- [ ] **Step 4:** Commit: `feat: run history and settings`

### Task 7: Rozetler ve eşyalar

**Files:**
- Create: `KosuKit/Sources/KosuCore/{Badge,Wardrobe}.swift`, `KosuKit/Sources/KosuStore/BadgeStore.swift`, `Kosu/Screens/BadgesView.swift`
- Modify: `Kosu/AppModel.swift`, `Kosu/Character/CharacterView.swift`, `Kosu/Screens/{HomeView,RunSummaryView}.swift`
- Test: `KosuKit/Tests/KosuCoreTests/{BadgeTests,WardrobeTests}.swift`, `KosuKit/Tests/KosuStoreTests/BadgeStoreTests.swift`

**Interfaces**
- Consumes: `DayRecord`, `RunSummary`, `ItemSlot`
- Produces:
```swift
public enum Badge: String, CaseIterable, Codable, Sendable {
  case firstRun, run1k, run5k, run10k, halfMarathon, marathon
  case total10k, total50k, total100k, total250k, total500k, total1000k
  case streak7, streak30, earlyBird, steps20k
  public enum Tier { case bronze, silver, gold }; public var tier: Tier
  public var title: String; public var requirement: String; public var item: (name: String, slot: ItemSlot)?   // eşyasız rozetlerde nil
  public static func earned(days: [DayRecord], runs: [RunSummary], calendar: Calendar) -> Set<Badge>
}
public struct Wardrobe: Codable, Equatable, Sendable { public private(set) var worn: [ItemSlot: Badge]
  public mutating func award(_: Badge)    // yer boşsa takar
  public mutating func toggle(_: Badge) } // aynı yerdekini değiştirir ya da çıkarır
@MainActor public final class BadgeStore { init(context: ModelContext); func earned() throws -> Set<Badge>
  func award(_: Set<Badge>, at: Date) throws -> [Badge] }  // yalnızca yeni kazanılanlar
```

- [ ] **Step 1:** Başarısız testler:
  - 4.999 m → `run5k` yok; 5.000 m → var. 10.000 m → `run5k` ve `run10k`.
  - 21.097 m → `halfMarathon` yok, 21.098 m → var; 42.194 m → `marathon` yok, 42.195 m → var.
  - Eşyasız rozet `Wardrobe.award` ile hiçbir yeri değiştirmez.
  - Toplam 99.999 m → `total100k` yok; 100.000 m → var.
  - 7 ardışık hedef günü → `streak7`; 6 gün + boş gün + 1 gün → yok; aradaki kayıtsız gün seriyi bozar.
  - Dün biten 7 günlük seri ve hedefi dolmamış bugün → `streak7` var.
  - `countsForBadges == false` günler ne seriye ne `steps20k`'ye sayılır.
  - Koşu başlangıcı 03.59 → `earlyBird` yok; 04.00 ve 06.59 → var; 07.00 → yok.
  - `award` ikinci kez çağrılınca boş dizi döner; koşu silinip yeniden hesaplanınca rozet durur.
  - `Wardrobe`: atkı takılıyken madalya kazanılırsa atkı kalır; `toggle(.run10k)` madalyayı takar; bir daha `toggle` çıkarır.
- [ ] **Step 2:** Testler → FAIL. Tipleri tasarımdaki rozet tablosuna göre yaz. Testler → PASS.
- [ ] **Step 3:** Rozetler her `refresh()` ve koşu kaydından sonra hesaplanır. Yeni rozet ve seviye atlama, koşu özetinde ya da ana ekranda özel sahneyle bir kez kutlanır.
- [ ] **Step 4:** 10 eşyayı `CharacterView`'da ilgili noktalara çiz. Rozet ekranı: kazanılanlar renkli, kilitliler soluk ve şartıyla; kazanılana dokununca eşya takılır ya da çıkar.
- [ ] **Step 5:** Simülatörde `-fakeSteps 20000` ile aç. Beklenen: "Bir günde 20.000 adım" rozeti bir kez kutlanır, roket çanta karakterin sırtında görünür, yeniden açınca kutlama tekrarlanmaz.
- [ ] **Step 6:** Commit: `feat: badges that unlock character items`

### Task 8: 3D harita turu

**Files:**
- Create: `KosuKit/Sources/KosuCore/FlyoverPath.swift`, `Kosu/Screens/FlyoverView.swift`
- Modify: `Kosu/Screens/RunSummaryView.swift`
- Test: `KosuKit/Tests/KosuCoreTests/FlyoverPathTests.swift`

**Interfaces**
- Consumes: `RunSummary`, `CharacterView`
- Produces:
```swift
public struct FlyoverPath: Sendable {
  public init?(points: [TrackPoint])            // çizilecek rota yoksa nil
  public let duration: TimeInterval             // 15-40 sn, mesafeyle artar
  public func state(at progress: Double) -> (latitude: Double, longitude: Double, heading: Double, distanceMeters: Double)
}
```

- [ ] **Step 1:** Başarısız testler: ilk ve son nokta doğru; ilerleme mesafeye göre eşit; doğuya giden rotada yön 90° ± 1; dik dönüşte yön tek karede en fazla 10° değişir; 350° → 10° geçişi kısa yoldan olur; duraklatma boşluğunda mesafe artmaz; tek noktalı rota → `nil`.
- [ ] **Step 2:** Testler → FAIL. `FlyoverPath`'i yaz. Testler → PASS.
- [ ] **Step 3:** `FlyoverView`: gerçekçi arazili 3D `Map`, rota çizgisi, karakter `Annotation` olarak; kamera `MapCamera(distance: 600, pitch: 65)` ile izler. Oynat, durdur, atla. "Hareketi Azalt" açıksa rota kuşbakışı ve hareketsiz.
- [ ] **Step 4:** İnternet yoksa sade rota çizgisine düş (`NWPathMonitor`).
- [ ] **Step 5:** Simülatörde Task 5'teki koşuyla dene; interneti kapatarak bir kez daha dene. Commit: `feat: 3d flyover of the run`

### Task 9: Koşu GIF'i ve videosu

**Files:**
- Create: `KosuKit/Sources/KosuCore/RouteShape.swift`, `KosuKit/Sources/KosuMedia/{GIFEncoder,VideoEncoder}.swift`, `Kosu/Share/{ShareCardView,ShareRenderer}.swift`
- Modify: `Kosu/Screens/RunSummaryView.swift`
- Test: `KosuKit/Tests/KosuCoreTests/RouteShapeTests.swift`, `KosuKit/Tests/KosuMediaTests/EncoderTests.swift`

**Interfaces**
- Consumes: `RunSummary`, `CharacterView`, `Wardrobe`
- Produces:
```swift
public struct RouteShape: Sendable { public let segments: [[CGPoint]]   // 0...1 içinde, y aşağı
  public init?(points: [TrackPoint])                                      // çizilecek rota yoksa nil
  public func position(at progress: Double) -> CGPoint
  public func drawn(upTo progress: Double) -> [[CGPoint]] }
public enum GIFEncoder { public static func write(_ frames: [CGImage], frameDelay: Double, to: URL) throws }
public enum VideoEncoder { public static func write(_ frames: [CGImage], frameDelay: Double, loops: Int, to: URL) async throws }
@MainActor enum ShareRenderer { static func frames(for: RunSummary, stage: Int, wardrobe: Wardrobe, size: Int) -> [CGImage] }
```

- [ ] **Step 1:** Başarısız testler:
  - Rota en-boy oranını korur: doğu-batı 1.000 m, kuzey-güney 500 m → genişlik 1, yükseklik 0,5 (± 0,02); 41° enlemde de geçerli.
  - `position(at: 0)` ilk, `position(at: 1)` son nokta.
  - İki bölümlü koşuda `drawn(upTo: 1)` iki ayrı çizgi verir.
  - Boş, tek noktalı ve bütün noktaları aynı olan rota → `nil`.
  - GIF: 42 kare yazılır; `CGImageSource` 42 kare, 0,08 sn gecikme ve sonsuz döngü okur.
  - Video: `loops: 3`, 42 kare → süre 10,08 sn ± 0,1.
- [ ] **Step 2:** Testler → FAIL. `RouteShape` boylamı orta enlemin kosinüsüyle ölçekler. GIF `CGImageDestination`, video `AVAssetWriter` (H.264, mp4) ile yazılır. Testler → PASS.
- [ ] **Step 3:** Paylaşım kartı: düz arka plan, rota çizgisi, çizginin ucunda eşyalı koşan karakter; km, süre, tempo. Harita yok. Rota `nil` ise karakter yerinde koşar.
- [ ] **Step 4:** `ShareRenderer` kareleri `ImageRenderer` ile üretir: 42 kare, GIF 480×480, video 720×720. Üretilirken "Hazırlanıyor" görünür. Özet ekranında "GIF paylaş" ve "Video paylaş" `ShareLink` açar.
- [ ] **Step 5:** Simülatörde Task 5'teki koşunun GIF'ini dışa aktar ve aç. Beklenen: rota çizilir, karakter ucunda ilerler, döngü akıcı, `ls -l` ile boyut 5 MB altında.
- [ ] **Step 6:** Commit: `feat: share runs as gif or video`

### Task 10: Son çizimler ve gerçek telefonda deneme

**Files:**
- Modify: `Kosu/Character/CharacterArt.swift`, `Kosu/Character/CharacterView.swift`, `README.md`
- Create: `Kosu/Assets.xcassets` (uygulama simgesi), `docs/telefon-testi.md`

**Interfaces — Consumes:** önceki bütün görevler; `CharacterArt` imzası değişmez.

- [ ] **Step 1:** Kullanıcının seçtiği karakteri çiz: 5 ruh hali, 3 aşama, 10 eşya. **Karakter seçilmeden bu adıma başlanmaz**; diğer görevler taslakla biter.
- [ ] **Step 2:** README'ye kurulum yaz: Xcode'da aç, kendi Apple hesabını seç, telefona yükle, 7 günlük sınır.
- [ ] **Step 3:** `docs/telefon-testi.md` listesini yaz ve kullanıcıyla birlikte doldur:
  - Uygulama kapalıyken yürünen 200 adım açılınca görünür.
  - Ekran kilitli 20 dakikalık koşu kesintisiz kaydedilir; bilinen parkurdan sapma en fazla %5.
  - GIF WhatsApp'ta hareketli gider; video Instagram'da oynar.
  - Hareket ve konum izinleri kapalıyken uygulama çökmez.
- [ ] **Step 4:** Test komutu ve derleme komutu temiz geçer. Commit: `feat: final character art and device checklist`
