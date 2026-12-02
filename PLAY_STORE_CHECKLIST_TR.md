# RLIVE — Google Play yayın kontrol listesi

## Mevcut teknik durum
- Flutter Android kaynak kodu ve Supabase e-posta/telefon kimlik doğrulama ekranları mevcut.
- RLIVE sinyal sunucusunun /health kontrolü çalışıyor.
- GitHub Actions'ta Android debug APK derlemesi 2 Aralık 2026 tarihinde başarılı oldu.
- Bu başarı, iki gerçek telefon arasında görüşmenin uçtan uca test edildiği veya uygulamanın mağazaya hazır olduğu anlamına gelmez.
- Özel odalar, canlı yayın, kullanıcı profili yönetimi, engelleme/şikâyet ve yönetim moderasyonu tamamlanmış ürün özellikleri değildir.
- Üretim TURN altyapısı ve gerçek ağ koşullarında görüşme testi gereklidir.

## Uygulama kimliği ve sürüm
- Kalıcı Android applicationId: com.rlive.app
- Hedef SDK: 36
- İlk mağaza sürümü için versionName/versionCode Play Console'da son kez doğrulanmalıdır.
- ApplicationId yayınlandıktan sonra değiştirilmemelidir.

## İmzalama ve AAB
GitHub > Settings > Secrets and variables > Actions bölümüne şu repository secrets eklenmelidir:
- ANDROID_KEYSTORE_BASE64: Play upload keystore dosyasının base64 içeriği
- ANDROID_KEY_ALIAS: keystore alias
- ANDROID_KEY_PASSWORD: alias parolası
- ANDROID_STORE_PASSWORD: keystore parolası
- SUPABASE_URL: Supabase proje URL'si
- SUPABASE_ANON_KEY: Supabase publishable/anon istemci anahtarı

Keystore ve parolaları sohbete, kaynak koda veya herkese açık depoya koymayın. Keystore yedeklenmeli; kaybedilirse güncelleme imzalama süreci sorun çıkarabilir. Google Play App Signing etkinleştirilmelidir.

İmzalı Android App Bundle üretmek için GitHub Actions > RLIVE Play Store release bundle > Run workflow kullanılır. Workflow secrets olmadan AAB üretmez.

## Play Console'da tamamlanacaklar
- Geliştirici hesabı kimlik/ödeme/doğrulama adımları
- Uygulama adı, kısa ve uzun açıklama, kategori, iletişim e-postası
- 512x512 mağaza simgesi, telefon ekran görüntüleri, özellik grafiği
- Gizlilik politikası URL'si ve uygulama içinden erişim
- Data safety formu; SDK'lar ve gerçek veri akışına göre doğru beyan
- Reklam beyanı, içerik derecelendirmesi, hedef kitle ve yaş beyanları
- Uygulama erişim talimatları ve inceleme hesabı
- Veri silme URL'si ve uygulama içinden hesap silme akışı
- İçerik derecelendirmesi ve kullanıcı üretimli içerik güvenlik açıklamaları

## Zorunlu ürün güvenliği — yayın engelleyiciler
RLIVE rastgele bire bir görüntülü sohbet ve kullanıcı üretimli canlı içerik hedeflediğinden aşağıdakiler çalışır halde olmadan herkese açık sürüm yayımlanmamalıdır:
- Etkin kullanıcı şikâyeti ve engelleme akışı
- Şikâyetlerin inceleneceği moderasyon paneli ve yanıt süreci
- Taciz, çıplaklık, cinsel içerik, tehdit ve reşit olmayanların güvenliği için politika ve uygulanan önlemler
- Yaş sınırı / yaş doğrulama yaklaşımı ve hukuki değerlendirme
- Kullanım koşulları ve gizlilik politikası
- Hesabı ve ilişkili kişisel verileri silme mekanizması
- Oturum doğrulama, kötüye kullanım önleme, hız sınırı ve sunucu güvenliği
- TURN sunucusu, bağlantı izleme ve iki veya daha fazla fiziksel cihazda test
- KVKK/GDPR kapsamındaki veri saklama, silme, yurt dışı aktarım ve kullanıcı hakları değerlendirmesi

## Test süreci
Yeni kişisel Play geliştirici hesapları için Google'ın kapalı test şartı uygulanıyorsa en az 12 test kullanıcısı kesintisiz 14 gün boyunca teste katılmalıdır. Hesap türüne ve Play Console'daki güncel koşullara göre gereklilik doğrulanmalıdır.

## Yayın kararı
Bu listedeki güvenlik ve işlev maddeleri tamamlanıp fiziksel cihaz testleri geçmeden uygulama Production kanalına gönderilmemelidir. Debug APK, imzalı release AAB ile aynı şey değildir.
