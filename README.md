# NEXUS AI - temiz Flutter başlangıç paketi

Bu paket, sayaç projesi değildir. Ana ekran, Gemini API sohbeti, konuşmayı yazıya çevirme, yanıtı sesli okuma, yerel görev listesi, kullanıcı kontrollü hafıza ve ayarlar içerir.

## Kurulum
1. ZIP'i çıkar.
2. VS Code terminalinde bu klasöre gir.
3. `flutter create . --org com.nexusai` komutunu çalıştır. Mevcut lib/main.dart dosyasını değiştirmemelidir; sorarsa mevcut dosyaları koru.
4. `flutter pub get`
5. `flutter build apk --release`
6. APK: `build/app/outputs/flutter-apk/app-release.apk`

## AI bağlantısı
Uygulamayı aç > sağ üst Ayarlar > Gemini API anahtarını ve model adını gir > Kaydet.
Model adı varsayılan `gemini-3.8-flash` olarak ayarlanmıştır; hesabında erişilebilir model adını Google AI Studio dokümantasyonundan doğrula.
API anahtarı cihazda SharedPreferences içinde saklanır. Bu yalnızca kişisel test için uygundur; APK'yı başkalarıyla paylaşacaksan API çağrısını güvenli bir backend üzerinden yap.

## Ses
İlk mikrofon kullanımında Android mikrofon izni isteyecektir. Ses tanıma, cihazın/Android'in desteklediği konuşma tanıma servisine bağlıdır.

## Not
Bu, çalışan bir başlangıç sürümüdür; bulut senkronizasyonu, takvim entegrasyonu, gerçek zamanlı arka plan dinleme ve gelişmiş otomatik hafıza çıkarımı içermez. Hafıza, kullanıcı açıkça `Hatırla:` yazarak veya Hafıza sekmesinden ekleyerek kaydedilir.
