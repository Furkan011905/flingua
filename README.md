# LinguaKey (iOS Türkçe → İngilizce Öğrenme Klavyesi)

Türkçe yazarken mesajların karşı tarafa **tamamen Türkçe** gitmesini sağlayan, aynı anda klavyenin üst çubuğunda **0 ms anlık İngilizce karşılığını** gösteren ve cümle bittiğinde/duraksadığında **bağlama göre cümle yapısını düzelten** iOS klavye uygulaması.

## Mimari

1. **Katman 1 — Anlık Yerel Motor (`InstantLocalTranslator`):**
   - `tr_en_dictionary.json` üzerindeki gömülü sözlük + kalıp eşleştirici + Türkçe ek çözümleme ile **0 ms** gecikmeyle her tuş vuruşunda anında İngilizce önizleme üretir.
   - iOS Keyboard Extension'ın ~48 MB RAM sınırına takılmamak için hafif bellek ayak iziyle çalışır.
2. **Katman 2 — Bağlamsal Cümle Düzeltici (`ContextualRefiner` + `HybridTranslationCoordinator`):**
   - Cümle sonunda (`.`, `?`, `!`, `↵`) veya ~600 ms yazma duraksamasında aktif olur.
   - Seçilen sağlayıcıyla (Gemini Flash-Lite veya OpenAI GPT-4o-mini) anlamı birebir koruyarak doğal İngilizce cümle yapısına çevirir.
   - Öğrenilen Türkçe ↔ İngilizce cümleleri App Group (`group.com.linguakey.shared`) üzerinden ana uygulamadaki **Öğrenilenler** sekmesine kaydeder.

## Mac / Xcode ile Çalıştırma

```bash
brew install xcodegen
xcodegen generate
open LinguaKey.xcodeproj
```

1. Xcode'da `LinguaKeyApp` ve `LinguaKeyKeyboard` hedeflerinin **Signing & Capabilities** sekmesinden kendi Apple Developer Team'ini seç.
2. iPhone'a yükledikten sonra **Ayarlar → Genel → Klavye → Klavyeler → Yeni Klavye Ekle → LinguaKey** yolundan etkinleştir.
3. Bağlamsal düzeltme ve geçmiş kaydı için **Tam Erişime İzin Ver**'i aç.

> **Not:** Windows üzerinden geliştirme yapıyorsan `.github/workflows/ios-build.yml` dosyası sayesinde GitHub'a pushladığında macOS runner üzerinde otomatik derleme doğrulaması çalışır.
