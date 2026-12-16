-- Her iki model için en son çalıştırmanın tahminlerini gösterir.
WITH son AS (
  SELECT DISTINCT ON (tur) tur, model_surumu
  FROM ogrenci_analiz.tahmin
  ORDER BY tur, tahmin_id DESC
)
SELECT t.tur, t.hedef_oturum_no, t.ogrenci_id, t.olasilik, t.model_surumu
FROM ogrenci_analiz.tahmin t
JOIN son s USING (tur, model_surumu)
ORDER BY t.tur, t.olasilik DESC, t.ogrenci_id;

-- Ders düzeyi: her bir açılışın sentetik özet göstergeleri.
-- pgAdmin'de ilk sorguyu görmek için ilgili SELECT bloğunu ayrı çalıştırın.
WITH devam AS (
  SELECT acilis_id, count(*) AS katilim_kaydi,
         round(100.0 * count(*) FILTER (WHERE NOT katildi) / count(*), 2)
           AS devamsizlik_yuzdesi
  FROM ogrenci_analiz.katilim GROUP BY acilis_id
), basari AS (
  SELECT acilis_id, count(*) AS ogrenci_sayisi,
         round(100.0 * count(*) FILTER (WHERE final_notu >= 5)
               / NULLIF(count(final_notu), 0), 2) AS basari_yuzdesi
  FROM ogrenci_analiz.ders_kaydi GROUP BY acilis_id
)
SELECT d.akademik_yil, d.ders_adi, b.ogrenci_sayisi, k.katilim_kaydi,
       b.basari_yuzdesi, k.devamsizlik_yuzdesi
FROM ogrenci_analiz.ders_acilisi d
JOIN basari b USING (acilis_id)
JOIN devam k USING (acilis_id)
WHERE d.ders_kodu = 'BIRUNI-SIM-VY'
ORDER BY d.akademik_yil;
