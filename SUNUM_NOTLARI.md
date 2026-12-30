# Sunum notları – Sosyal Alan

## Projenin amacı

Kullanıcıların hesap oluşturabildiği, giriş yapabildiği, gönderi paylaşabildiği, gönderileri beğenebildiği, başka kullanıcıları takip edebildiği ve profil bilgilerini görüntüleyebildiği temel bir sosyal medya uygulaması.

## Kullanılan teknolojiler

- Flutter / Dart: kullanıcı arayüzü
- Python / FastAPI: REST API
- Microsoft SQL Server: kalıcı veri saklama
- pyodbc: Python ile SQL Server bağlantısı

## Veritabanı tasarımı

- `Users`: kullanıcı hesabı ve temel kullanıcı bilgileri
- `Posts`: kullanıcı gönderileri
- `Likes`: gönderi beğenileri; aynı kullanıcının aynı gönderiyi tekrar beğenmesini engelleyen benzersiz kısıt içerir
- `Followers`: takipçi–takip edilen ilişkileri; kendi kendini takip etmeyi engelleyen kısıt içerir

## Veritabanı programlama nesneleri

- `trg_PreventSelfLike`: kullanıcının kendi gönderisini beğenmesini engelleyen trigger
- `sp_GetFollowingFeed`: takip edilen kullanıcıların gönderilerini listeleyen stored procedure
- `transactions.sql`: COMMIT ve ROLLBACK davranışını örnekleyen transaction senaryoları

## Canlı demo akışı

1. Giriş ekranını ve test hesabı seçeneğini göster.
2. Giriş yapıp ana akışta tüm gönderileri görüntüle.
3. Bir gönderiyi beğen ve beğeniyi geri çek.
4. Yeni bir metin gönderisi paylaş.
5. Başka bir kullanıcı ID'si ile takip işlemi yap.
6. Takip ettiklerim akışına geç.
7. Profil ekranında gönderi, takipçi ve takip sayılarını göster.
8. Kendi gönderini sil.
9. İstersen `/docs` üzerinden FastAPI endpoint'lerini ve SSMS üzerinden tabloları göster.

## Sunum öncesi dikkat

- Önce SQL Server ve veritabanını, sonra FastAPI backend'i, en son Flutter uygulamasını başlat.
- Test hesapları `sql/veri_eklenmesi.sql` içindeki örnek kullanıcılarla eşleşecek şekilde ayarlanmıştır.
- API ve veritabanı yerel makinede çalışır. Başka bir bilgisayarda demo yapılacaksa `kBaseUrl` ve SQL Server bağlantı ayarları o bilgisayara göre düzenlenmelidir.
- Bu bir ders demosudur. Gerçek kullanıma açılmadan önce parolalar güçlü bir hash algoritmasıyla saklanmalı, kimlik doğrulama/oturum yönetimi eklenmeli ve API yetkilendirmesi sunucu tarafında kapsamlı biçimde uygulanmalıdır.
