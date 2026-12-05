# Zengin İzolasyon – Günlük Rapor + Aylık İcmal V25

Bu sürüm V24 test paketinin üzerine arama destekli seçim ekler.

## Günlük rapor ekranı
- Şantiye alanı artık yazdıkça öneri gösterir. Örneğin `şeh` yazınca Kocaeli Şehir Hastanesi kaydı önerilerde görünür.
- Malzeme alanı da yazdıkça öneri gösterir. Örneğin `645` yazınca MasterJoint 645 ve Sika Igolflex-645 W2B gibi listede bulunan eşleşmeler önerilir.
- Şantiye şefi bağımsız seçilir; şantiye seçimi şefi otomatik doldurmaz.
- Öneriler Supabase ortak ana listelerinden yüklenir; yönetim ekranındaki ekleme/düzenlemeler seçeneklere yansır.

## GitHub test deposuna yükleme
Yalnızca `zengin-santiye-raporu-test` deposunda `index.html` dosyasını bu paketteki `index.html` ile değiştirin. `icmal.html`, `supabase_v24_master.sql` ve diğer dosyalar aynı kalabilir. Canlı `zengin-santiye-raporu` deposuna yüklemeyin.
