# Koşu uygulaması

iPhone için adım sayan ve koşu kaydeden, eğlence odaklı bir uygulama. Adımlarınla yaşayan bir güvercinin var: sen yürüdükçe uyanır, hedefe varınca dans eder, koşarken seninle koşar.

- Günlük adım, hedef ve seviye. Güvercin 5. ve 10. seviyede görünüş değiştirir.
- GPS ile koşu kaydı: mesafe, süre, tempo, kilometre bölmeleri.
- Koşunun 3D harita turu.
- 16 rozet ve güvercinin takabildiği 10 eşya.
- Koşunun GIF ya da video olarak paylaşımı.

Durum: ilk sürümün özellikleri hazır, [gerçek telefonda deneme](docs/telefon-testi.md) bekliyor.

- [İlk sürüm tasarımı](docs/superpowers/specs/2026-12-27-kosu-app-design.md)

## Simülatörde çalıştırma

Xcode ile `Kosu.xcodeproj` dosyasını aç, bir iPhone simülatörü seç ve çalıştır. Simülatör adım saymaz; Xcode'da Product > Scheme > Edit Scheme > Arguments bölümüne `-fakeSteps 8000` eklersen 8.000 adım atılmış gibi açılır.

## iPhone'a yükleme

iOS 18 ya da üstü gerekir. Ücretsiz Apple hesabı yeterli.

1. Xcode > Settings > Accounts bölümünde Apple hesabını ekle.
2. Telefonu kabloyla bağla ve telefonda Ayarlar > Gizlilik ve Güvenlik > Geliştirici Modu'nu aç.
3. Xcode'da proje > Kosu hedefi > Signing & Capabilities bölümünde takımını seç. `com.codcreater1.kosu` kimliği başka bir hesaba kayıtlıysa sonuna kendi adını ekle. Bu iki değişikliği commit etme.
4. Üstten telefonunu seç ve çalıştır.
5. Telefon güvenmediğini söylerse Ayarlar > Genel > VPN ve Aygıt Yönetimi bölümünden hesabına güven.

Ücretsiz hesapla yüklenen uygulama 7 gün sonra açılmaz. Xcode'dan yeniden yüklersen kayıtların durur; uygulamayı silersen kayıtlar da silinir.

## Testler

```bash
swift test --package-path KosuKit
```
