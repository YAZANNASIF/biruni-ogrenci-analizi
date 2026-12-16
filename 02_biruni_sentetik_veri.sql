-- 02_biruni_sentetik_veri.sql
-- Eğitim demosu: Biruni Üniversitesi'ne ait gerçek öğrenci verisi değildir.
BEGIN;
SELECT setseed(0.42);

CREATE TEMP TABLE biruni_demo_ogrenci ON COMMIT DROP AS
SELECT y.yil, n.no, 0.30 + 0.65 * random() AS devam_egilimi
FROM (VALUES ('2024-2025'), ('2025-2026')) AS y(yil)
CROSS JOIN generate_series(1, 80) AS n(no)
ORDER BY y.yil, n.no;

CREATE TEMP TABLE biruni_demo_katilim ON COMMIT DROP AS
SELECT o.yil, o.no, s.oturum_no,
       random() < o.devam_egilimi AS katildi
FROM biruni_demo_ogrenci o
CROSS JOIN generate_series(1, 12) AS s(oturum_no)
ORDER BY o.yil, o.no, s.oturum_no;

INSERT INTO ogrenci_analiz.ogrenci (kohort, kaynak_ogrenci_no)
SELECT 'BIRUNI_SENTETIK_' || yil, no FROM biruni_demo_ogrenci
ON CONFLICT DO NOTHING;

INSERT INTO ogrenci_analiz.ders_acilisi (ders_kodu, ders_adi, akademik_yil)
VALUES ('BIRUNI-SIM-VY', 'Veritabanı Yönetimi (Sentetik Demo)', '2024-2025'),
       ('BIRUNI-SIM-VY', 'Veritabanı Yönetimi (Sentetik Demo)', '2025-2026')
ON CONFLICT DO NOTHING;

INSERT INTO ogrenci_analiz.ders_kaydi (acilis_id, ogrenci_id, final_notu)
SELECT d.acilis_id, o.ogrenci_id,
       round(least(10.0, greatest(0.0,
                 1.5 + 4.5 * avg(k.katildi::int)
                     + 2.0 * s.devam_egilimi + (random() - 0.5) * 4
       ))::numeric, 2)
FROM biruni_demo_ogrenci s
JOIN biruni_demo_katilim k ON k.yil = s.yil AND k.no = s.no
JOIN ogrenci_analiz.ogrenci o
  ON o.kohort = 'BIRUNI_SENTETIK_' || s.yil AND o.kaynak_ogrenci_no = s.no
JOIN ogrenci_analiz.ders_acilisi d
  ON d.akademik_yil = s.yil AND d.ders_kodu = 'BIRUNI-SIM-VY'
GROUP BY d.acilis_id, o.ogrenci_id, s.devam_egilimi
ON CONFLICT DO NOTHING;

INSERT INTO ogrenci_analiz.oturum (acilis_id, oturum_no)
SELECT d.acilis_id, s.oturum_no
FROM ogrenci_analiz.ders_acilisi d
CROSS JOIN generate_series(1, 12) AS s(oturum_no)
WHERE d.ders_kodu = 'BIRUNI-SIM-VY'
  AND d.akademik_yil IN ('2024-2025', '2025-2026')
ON CONFLICT DO NOTHING;

INSERT INTO ogrenci_analiz.katilim (acilis_id, ogrenci_id, oturum_no, katildi)
SELECT d.acilis_id, o.ogrenci_id, k.oturum_no, k.katildi
FROM biruni_demo_katilim k
JOIN ogrenci_analiz.ogrenci o
  ON o.kohort = 'BIRUNI_SENTETIK_' || k.yil AND o.kaynak_ogrenci_no = k.no
JOIN ogrenci_analiz.ders_acilisi d
  ON d.akademik_yil = k.yil AND d.ders_kodu = 'BIRUNI-SIM-VY'
ON CONFLICT DO NOTHING;

COMMIT;

-- Beklenen: iki satır; her yılda 80 öğrenci ve 960 katılım kaydı.
SELECT d.akademik_yil,
       count(DISTINCT dk.ogrenci_id) AS ogrenci_sayisi,
       count(k.oturum_no) AS katilim_kaydi,
       count(k.oturum_no) FILTER (WHERE NOT k.katildi) AS devamsizlik_sayisi
FROM ogrenci_analiz.ders_acilisi d
JOIN ogrenci_analiz.ders_kaydi dk USING (acilis_id)
LEFT JOIN ogrenci_analiz.katilim k USING (acilis_id, ogrenci_id)
WHERE d.ders_kodu = 'BIRUNI-SIM-VY'
  AND d.akademik_yil IN ('2024-2025', '2025-2026')
GROUP BY d.akademik_yil
ORDER BY d.akademik_yil;
