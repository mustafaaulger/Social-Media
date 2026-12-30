Markdown
# Social-Media

**FastAPI** backend, **Flutter** frontend ve **SQL Server** (`pyodbc`) veritabanı ile geliştirilmiş sosyal medya uygulaması.

## Klasör Yapısı

```text
Social-Media/
├── README.md
├── .gitignore
├── backend/
│   ├── main.py
│   ├── database.py
│   └── requirements.txt
├── frontend/
│   └── lib/main.dart
└── sql/
Özellikler
Kullanıcı kayıt (/register) ve giriş (/login)

Profil görüntüleme (/profile/{user_id}) ve kullanıcı listesi (/users)

Gönderi listeleme (/posts), oluşturma (/posts) ve silme (/posts/{post_id})

Beğeni ekleme (/likes), geri çekme (DELETE /likes) ve animasyonlu kalp geçişi

Takip etme (/follows) ve takip edilenler akışı (/feed/{user_id} — sp_GetFollowingFeed)

Kendi gönderisini beğenmeyi engelleyen SQL Server tetikleyicisi (trg_PreventSelfLike)

Kurulum ve Çalıştırma
1. Depoyu Klonla
Bash
git clone [https://github.com/mustafaaulger/Social-Media.git](https://github.com/mustafaaulger/Social-Media.git)
cd Social-Media
2. Veritabanı (SQL Server)
SSMS ile yerel SQL Server'a bağlan.

sql/ altındaki betikleri sırayla çalıştır.

backend/database.py içindeki sunucu adı, veritabanı adı ve ODBC sürücüsünü (ODBC Driver 17 for SQL Server / 18) kendi ortamına göre ayarla.

3. Backend (FastAPI)
Bash
cd backend
pip install -r requirements.txt
uvicorn main:app --reload --port 8000
4. Frontend (Flutter)
Bash
cd frontend
flutter pub get
flutter run
frontend/lib/main.dart içindeki kBaseUrl değerini ortama göre kontrol et (http://127.0.0.1:8000 veya Android emülatör için http://10.0.2.2:8000).
