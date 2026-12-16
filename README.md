# Öğrenci Başarısı ve Devamsızlık Tahmini
Veritabanı Yönetimi dersi için yerel PostgreSQL + Python prototipi. Deneylerde Biruni Üniversitesi’ne ait gerçek kayıtlar değil, SQL ile üretilen sentetik kayıtlar kullanılır.

## Kurulum
1. PostgreSQL 18 üzerinde `ogrenci_taslak` adında veritabanı oluşturun.
2. pgAdmin Query Tool ile bu veritabanına bağlanın; `01_schema_taslak.sql` ve `02_biruni_sentetik_veri.sql` dosyalarını sırayla çalıştırın. 160 sentetik öğrenci ve 1.920 katılım kaydı oluşur.
3. Paketi çıkardığınız dizinde PowerShell açın:
```powershell
py -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe 03_basari_modeli_saf.py
.\.venv\Scripts\python.exe 04_devamsizlik_modeli_saf.py
```
4. Veritabanı adı varsayılanla aynıysa Enter’a basın. Parolayı yalnızca yerel terminalde girin. Her model ayrı bir sürümle 80 tahmin kaydeder.
5. Sonuçları görmek için pgAdmin’de `05_tahminleri_goster.sql` dosyasını çalıştırın.

## Sonuçlar
| Model | Doğruluk | Çoğunluk çizgisi | Makro F1 |
|---|---:|---:|---:|
| Başarı | %72,5 | %65,0 | 0,693 |
| 7. oturum devamsızlığı | %70,0 | %66,25 | 0,586 |

Eğitim: 2024–2025 kohortu. Test: 2025–2026 kohortu. Girdi: ilk altı oturumdaki katılım sayısı. Başarı etiketi: final notu ≥ 5/10 (demo eşiği). Devamsızlık etiketi: yedinci oturuma katılmama. Model olasılıkları `ogrenci_analiz.tahmin` tablosunda saklanır.

Bu sonuçlar sentetik veriyle sınırlıdır. Devamsızlık modeli gerçek 27 sentetik devamsızlık olayının 7’sini tespit etmiştir.
