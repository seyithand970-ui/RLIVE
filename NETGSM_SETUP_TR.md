# RLIVE - Netgsm OTP SMS kurulumu

Twilio yerine Türkiye içi OTP SMS için Netgsm özel sağlayıcı bağlantısı.

## 1. Netgsm hesabı
- Netgsm hesabı açın ve SMS/OTP hizmetini etkinleştirin.
- OTP SMS paketi ve hesabınız için gerekli gönderici başlığını (sender/originator) tanımlatın.
- Online İşlemler'de API erişimini açın ve SMS API yetkili bir API alt kullanıcısı oluşturun.
- Netgsm abone kullanıcı adını, API alt kullanıcı şifresini ve onaylı gönderici başlığını hazırlayın.
- OTP servisi yalnızca Türkiye cep telefonlarına (+90) gönderim yapar; yurt dışı numaralar bu entegrasyonla desteklenmez.

## 2. Supabase Edge Function
Bu klasördeki `functions/send_sms/index.ts` fonksiyonunu Supabase projenize deploy edin:
```bash
supabase functions deploy send_sms --no-verify-jwt
```
Supabase Auth hook isteği JWT öncesi geldiği için JWT doğrulaması kapalıdır; fonksiyon Standard Webhooks imzasını doğrular.

## 3. Edge Function secrets
```bash
supabase secrets set \
  SEND_SMS_HOOK_SECRET='v1,whsec_<üretilen-gizli-değer>' \
  NETGSM_USERNAME='<Netgsm-abone-numarası>' \
  NETGSM_PASSWORD='<API-alt-kullanıcı-şifresi>' \
  NETGSM_SENDER='<onaylı-gönderici-başlığı>'
```
Webhook secret üretmek için güvenli bir terminalde:
```bash
openssl rand -base64 32
```
Değeri `v1,whsec_` önekiyle birleştirin. Secret ve Netgsm şifresini GitHub'a, uygulamaya veya sohbete koymayın.

## 4. Supabase Auth Hook
Supabase Dashboard > Authentication > Hooks bölümünde **Send SMS** hook'unu etkinleştirin.
- Hook type: HTTP
- URL: `https://vjqfkfdciglskjhmonmh.supabase.co/functions/v1/send_sms`
- Secret: aynı `v1,whsec_...` değeri

Phone provider açık kalmalı; SMS OTP testini gerçek numarayla ancak Netgsm hesabı/paketi hazır olduktan sonra yapın.

## 5. Önemli sınırlar
- Bu entegrasyon sadece Türkiye (+90) cep numaralarını kabul eder.
- Netgsm OTP SMS ayrı paket/servis ve API yetkisi gerektirir.
- 202 yanıtı SMS'in operatöre iletildiği anlamına gelir; telefona teslim garantisi değildir.
- Önce Netgsm sandbox ile API akışını test edin; sandbox gerçek SMS göndermez.
- Supabase hook'u dashboard'da etkinleştirilmeden telefon OTP çalışmaz.
