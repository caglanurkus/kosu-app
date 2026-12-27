# Koşu uygulaması: ilk sürüm tasarımı

Tarih: 27 Aralık 2026. Durum: onay bekliyor. Uygulamanın adı henüz yok.

**(Ö)** işaretli kararlar Claude'un önerisidir, konuşmada ayrıca kararlaştırılmadı.

## Amaç

Telefon yanında olduğu sürece adımları sayan, koşuları kaydeden bir iPhone uygulaması. Strava gibi uygulamalardan farkı performans değil eğlence: adımlarla yaşayan bir karakter, ona eşya kazandıran rozetler ve koşu sonunda paylaşılan hareketli bir görsel.

## Kapsam

**İlk sürümde var:** günlük adım, karakter, koşu modu, 8 rozet, koşu GIF'i.

**İlk sürümde yok:** arkadaşlar ve dürtme, üyelik, sunucu, Android, Apple Watch, widget, nabız, kalori, bildirim, hediye ya da para ödülü.

**Kaçınılacaklar**
- Hareketsiz kalanı cezalandırmak. Karakter ölmez, seviye ve eşya kaybetmez.
- Paylaşılan görselde kullanıcının evini belli etmek.
- Koşu dışında GPS kullanıp pili bitirmek.

## Yaklaşımlar

| Yol | Sonuç |
|---|---|
| **Swift / SwiftUI** | **Seçildi.** Sensörler ve arka plan takibi en sağlam burada. Android için arayüz yeniden yazılır. |
| React Native / Expo | Android'e geçiş kolay, ama temel özellikler ek paketlere bağlı. |
| Web uygulaması | Adım geçmişini okuyamaz, ekran kapanınca koşu takibi durur. |

## Ekranlar

1. **İlk açılış:** kısa tanıtım, hareket izni, günlük hedef. Konum izni ilk koşuda istenir.
2. **Ana ekran:** karakter, seviye, bugünkü adım / hedef, rozet sayısı, "Koşuya başla".
3. **Koşu:** süre, mesafe, ortalama tempo, koşan karakter; duraklat, devam, bitir.
4. **Koşu özeti:** rakamlar, yeni rozetler, GIF önizlemesi, paylaş.
5. **Rozetler:** kazanılan ve kilitli rozetler, kazanma şartı, eşyayı takma / çıkarma.
6. **Geçmiş ve ayarlar:** eski koşular, silme, günlük hedefi değiştirme.

## Davranış

### Adımlar
- Kaynak: iPhone'un kendi adım sayacı (Core Motion, `CMPedometer`). Uygulama kapalıyken de telefon saymaya devam eder.
- Telefon en fazla son 7 günü verir. Uygulama her açılışta eksik günleri alıp günlük toplamları kendi kaydeder. 7 günden uzun süre açılmazsa aradaki eski günler kaybolur.
- İlk açılışta son 7 günün adımları seviyeye sayılır, rozetlere sayılmaz. **(Ö)**
- Varsayılan hedef 8.000 adım. Her gün kendi hedefiyle saklanır, hedef değişince geçmiş değişmez. **(Ö)**
- Gün, telefonun yerel saatine göre gece yarısı başlar.

### Karakter

| Durum | Şart **(Ö)** |
|---|---|
| Uyukluyor | Hedefin %25'inden az |
| Uyanık | %25 ile %50 arası |
| Yürüyor | %50 ile %100 arası |
| Dans ediyor | Hedef tamam |
| Koşuyor | Koşu modu açık |

- Seviye toplam adımla artar. Seviye n'den n+1'e geçmek 10.000 × n adım ister. Günde 8.000 adımla seviye 5 yaklaşık 13 günde, seviye 10 yaklaşık 8 haftada gelir. **(Ö)**
- Görünüş seviye 5 ve 10'da değişir. **(Ö)**
- Çizim kare kare 2D'dir. Eşyalar ayrı katmandır ve her karede baş, göz, boyun, sırt noktalarına yerleşir. Aynı kareler GIF'te de kullanılır.

### Koşu modu
- GPS yalnızca "Başlat" ile açılır, "Bitir" ile kapanır; ekran kilitliyken de sürer. "Uygulama kullanılırken" konum izni yeterlidir.
- Mesafe GPS noktalarından hesaplanır. Doğruluğu 30 metreden kötü noktalar ve saniyede 10 metreyi aşan sıçramalar atılır. **(Ö)**
- Duraklatılan süre ve mesafe sayılmaz.
- Konum izni yoksa ya da GPS hiç çekmediyse mesafe adım sayacından tahmin edilir, "tahmini" yazar ve rota çizilmez.
- Koşu sürerken veriler düzenli kaydedilir. Uygulama kapanırsa sonraki açılışta "kaydet" ya da "sil" sorulur.
- 200 metreden ya da 1 dakikadan kısa koşular kaydedilmez, kullanıcıya söylenir. **(Ö)**

### Rozetler

| Rozet | Eşya | Yer |
|---|---|---|
| İlk koşu | Atkı **(Ö)** | Boyun |
| Tek koşuda 5 km | Koşu bandanası | Baş |
| Tek koşuda 10 km | Madalya **(Ö)** | Boyun |
| 7 gün üst üste hedef | Güneş gözlüğü | Göz |
| 30 gün üst üste hedef | Taç **(Ö)** | Baş |
| 04.00-07.00 arası başlayan koşu | Horoz şapkası | Baş |
| Bir günde 20.000 adım | Roket çanta **(Ö)** | Sırt |
| Koşularda toplam 100 km | Pelerin | Sırt |

- Her yere aynı anda tek eşya takılır. Yeni kazanılan eşya, yeri boşsa kendiliğinden takılır.
- Kazanılan rozet geri alınmaz, koşu silinse bile.

### Koşu GIF'i
- Kare biçimli, 3-4 saniyelik döngü: rota çizgisi çizilirken karakter eşyalarıyla üstünde ilerler; km, süre ve tempo yazar.
- Arka planda sokak haritası yoktur, yalnızca rotanın şekli görünür. Böylece ev adresi belli olmaz. **(Ö)**
- Rotasız koşuda karakter yerinde koşar.
- Aynı karelerden hem GIF hem kısa video üretilir, çünkü Instagram GIF dosyasını hareketli göstermeyebilir. Paylaşırken kullanıcı seçer. **(Ö)**
- Dosya hedefi 5 MB altıdır. **(Ö)**

## Teknik sınırlar

- SwiftUI, SwiftData, Core Motion, Core Location; en düşük iOS 18, dil Türkçe. Dış paket kullanılmaz. **(Ö)**
- Bütün veriler telefonda kalır; uygulama silinirse veriler de silinir.
- Hareket izni reddedilirse uygulama çökmez, Ayarlar'a yönlendirir; koşu modu GPS ile çalışır.
- Seviye, seri, rozet ve mesafe hesapları arayüzden ayrı yazılır ve otomatik test edilir.
- Simülatörde adım sayacı yoktur, geliştirme için sahte adım kaynağı kullanılır. Son kontrol gerçek iPhone'da yapılır.
- Ücretsiz Apple hesabıyla kurulan uygulama 7 günde bir yeniden yüklenir. TestFlight ve App Store için yılda 99 dolarlık üyelik gerekir.

## Yapım sırası (Ö)

1. Adım, ana ekran, basit taslak karakter
2. Koşu modu ve geçmiş
3. Seviye, rozetler, eşyalar
4. GIF ve video paylaşımı
5. Son çizimler ve gerçek telefonda deneme

## Bitti sayılması için

- Uygulama kapalıyken atılan adımlar açılınca görünür.
- Ekran kilitli 20 dakikalık gerçek bir koşu kesintisiz kaydedilir; mesafesi bilinen bir parkurdan en fazla %5 sapar. **(Ö)**
- Rozetler doğru anda, bir kez kazanılır.
- Koşu görseli WhatsApp'ta hareketli olarak paylaşılır.

## Açık kalan

- **Karakter ne olacak?** (hayvan, yaratık, insan...) Çizimleri belirler. Karar gelene kadar basit bir taslakla ilerlenebilir.
- **Uygulamanın adı.** App Store'a kadar bekleyebilir.

## Yapımcıya bırakılan

Renkler, yazı tipi, ekran düzeninin ayrıntıları, kare sayıları, kayıt sıklığı ve kod yapısı.
