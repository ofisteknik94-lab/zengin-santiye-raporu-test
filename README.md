# Zengin İzolasyon – Şantiye Raporu (İcmal aktarım test sürümü)

Bu paket mevcut çalışan şantiye raporu uygulamasının ayrı test kopyasıdır. Canlı uygulamanın dosyaları değiştirilmemiştir.

## Bu sürümde
- Mevcut rapor formu, fotoğraf seçimi ve PDF oluşturma akışı korunmuştur.
- PDF hazırlandıktan sonra tarih, şantiye, şantiye şefi, personel/çalışma metni, malzeme metni ve fotoğraf adedi Supabase'e aktarılır.
- Aynı şantiye ve aynı tarihe ait rapor yeniden gönderildiğinde aynı `report_key` kullanılır; veritabanındaki upsert fonksiyonu kaydı günceller.
- İnternet / aktarım hatasında rapor tarayıcıda bekleyenler listesine alınır ve bağlantı geldiğinde tekrar gönderilir.
- Fotoğrafların kendisi Supabase'e yüklenmez; PDF paylaşım akışı aynen devam eder.
- Service worker önbelleği v20'ye yükseltilmiştir.

## Supabase bağlantısı
Bu test kopyası, proje URL'sini ve `sb_publishable_...` anahtarını kullanır. Publishable key tarayıcıda kullanılmak üzere tasarlanmıştır. `service_role` / secret key kesinlikle bu dosyaya eklenmemelidir.

Aktarım, mevcut veritabanında bulunan `public.upsert_daily_report` RPC fonksiyonunu çağırır ve şu parametreleri gönderir:
`p_report_key`, `p_report_date`, `p_site_name`, `p_supervisor_name`, `p_personnel_text`, `p_materials_text`, `p_photo_count`.

## GitHub'a yükleme
1. Bu ZIP'i bilgisayarınıza çıkarın.
2. `zengin-santiye-raporu-test` GitHub deposunu açın.
3. Add file → Upload files ile ZIP içindeki dosyaları (klasörün kendisini değil) depo köküne yükleyin.
4. Commit changes yapın.
5. GitHub Actions'ta Pages build işleminin yeşil tikle tamamlanmasını bekleyin.

Test adresi:
`https://ofisteknik94-lab.github.io/zengin-santiye-raporu-test/`

## Önemli test
Önce test adresinden örnek bir rapor PDF'i oluşturun. Ardından Supabase SQL Editor'da:
```sql
select report_key, report_date, site_name, supervisor_name, personnel_text, materials_text, photo_count, updated_at
from public.daily_report_sync
order by updated_at desc
limit 20;
```
Kayıt görünmeden canlı uygulamayı değiştirmeyin.

Not: `upsert_daily_report` fonksiyonunun anon rolüne execute izni ve `daily_report_sync` tablosunun RPC fonksiyonunca yazılabilir olması gerekir. Yetki hatası görülürse hata metnini paylaşın; canlı uygulamaya dokunmadan düzeltelim.


## v20 – Yapılandırılmış günlük kayıt
- Şantiye seçimi, kullanıcının onayladığı güncel 65 kayıtla sınırlandırılmıştır.
- Şantiye seçilince ilgili şantiye şefi otomatik gelir.
- Personel satırları kişi bazında tutulur: ad, başlangıç/bitiş saati ve yevmiye.
- Malzeme satırları malzeme, birim ve miktar alanlarını ayrı tutar.
- Personel ve malzeme ayrıntıları mevcut RPC'nin metin alanlarına JSON biçiminde gönderilir; mevcut tablo/fonksiyon imzası değiştirilmez.
- Eski serbest metin rapor kayıtları geriye dönük olarak korunur.
- Malzeme seçenekleri başlangıç listesi olarak eklenmiştir; “Diğer” seçeneğiyle listede olmayan malzeme de yazılabilir. Birim seçenekleri uygulama içindeki UNIT_MASTER listesindedir.


v22: PDF rapor kapağında personel ve malzeme tabloları ayrı çizilir; servis çalışanı önbellek anahtarı yenilendi.


## v23 – Yapılandırılmış personel ve malzeme aktarımı
- Mevcut `daily_report_sync` aktarımı korunur.
- Aynı rapor, `icmal_reports`, `icmal_report_personnel` ve `icmal_report_materials` tablolarına da ayrı kayıtlar olarak aktarılır.
- Aynı şantiye/tarih raporu tekrar gönderildiğinde rapor anahtarı üzerinden güncellenir; eski personel ve malzeme satırları yenileriyle değiştirilir.
- Supabase SQL Editor'da `supabase_icmal_kurulum.sql` dosyasının tamamı çalıştırılmalıdır.
- Servis çalışanı önbelleği v23'e yükseltilmiştir.
