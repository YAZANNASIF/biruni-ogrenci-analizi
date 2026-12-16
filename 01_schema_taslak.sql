-- 01_schema_taslak.sql
-- Veritabanı Yönetimi: başarı ve devamsızlık tahmini
BEGIN;

CREATE SCHEMA IF NOT EXISTS ogrenci_analiz;

CREATE TABLE IF NOT EXISTS ogrenci_analiz.ogrenci (
    ogrenci_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kohort text NOT NULL,
    kaynak_ogrenci_no integer NOT NULL,
    UNIQUE (kohort, kaynak_ogrenci_no)
);

CREATE TABLE IF NOT EXISTS ogrenci_analiz.ders_acilisi (
    acilis_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ders_kodu text NOT NULL,
    ders_adi text NOT NULL,
    akademik_yil text NOT NULL,
    UNIQUE (ders_kodu, akademik_yil)
);

CREATE TABLE IF NOT EXISTS ogrenci_analiz.ders_kaydi (
    acilis_id bigint REFERENCES ogrenci_analiz.ders_acilisi,
    ogrenci_id bigint REFERENCES ogrenci_analiz.ogrenci,
    final_notu numeric(4,2) CHECK (final_notu BETWEEN 0 AND 10),
    PRIMARY KEY (acilis_id, ogrenci_id)
);

CREATE TABLE IF NOT EXISTS ogrenci_analiz.oturum (
    acilis_id bigint REFERENCES ogrenci_analiz.ders_acilisi,
    oturum_no smallint CHECK (oturum_no > 0),
    PRIMARY KEY (acilis_id, oturum_no)
);

-- Gerçekleşmeyen oturumlar için katılım kaydı eklenmez.
CREATE TABLE IF NOT EXISTS ogrenci_analiz.katilim (
    acilis_id bigint,
    ogrenci_id bigint,
    oturum_no smallint,
    katildi boolean NOT NULL,
    PRIMARY KEY (acilis_id, ogrenci_id, oturum_no),
    FOREIGN KEY (acilis_id, ogrenci_id)
        REFERENCES ogrenci_analiz.ders_kaydi,
    FOREIGN KEY (acilis_id, oturum_no)
        REFERENCES ogrenci_analiz.oturum
);

-- Başarı için pozitif sınıf geçme, devamsızlık için gelmemedir.
CREATE TABLE IF NOT EXISTS ogrenci_analiz.tahmin (
    tahmin_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    acilis_id bigint NOT NULL,
    ogrenci_id bigint NOT NULL,
    tur text NOT NULL CHECK (tur IN ('basari', 'devamsizlik')),
    hedef_oturum_no smallint,
    model_surumu text NOT NULL,
    olasilik numeric(6,5) NOT NULL CHECK (olasilik BETWEEN 0 AND 1),
    olusturma_zamani timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (acilis_id, ogrenci_id)
        REFERENCES ogrenci_analiz.ders_kaydi,
    FOREIGN KEY (acilis_id, hedef_oturum_no)
        REFERENCES ogrenci_analiz.oturum,
    CHECK ((tur = 'basari' AND hedef_oturum_no IS NULL)
        OR (tur = 'devamsizlik' AND hedef_oturum_no IS NOT NULL))
);

COMMIT;

-- Kurulumu doğrula: altı tablo listelenmeli.
SELECT tablename
FROM pg_catalog.pg_tables
WHERE schemaname = 'ogrenci_analiz'
ORDER BY tablename;
