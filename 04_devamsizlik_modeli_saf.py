# 04_devamsizlik_modeli_saf.py | Biruni için sentetik eğitim demosu
from datetime import datetime, timezone
from getpass import getpass
from math import exp

import psycopg
# İkili lojistik regresyon; yalnızca Python standart kütüphanesini kullanır.
def sigmoid(z):
    return 1.0 / (1.0 + exp(-max(-60.0, min(60.0, z))))


def fit_logistic(xs, ys):
    # İlk altı oturumun katılım sayısını [-1, 1] aralığına ölçekle.
    rates = [x / 3.0 - 1.0 for x in xs]
    w = b = 0.0
    for _ in range(1500):
        errors = [sigmoid(w * x + b) - y for x, y in zip(rates, ys)]
        w -= 0.35 * (sum(e * x for e, x in zip(errors, rates)) / len(ys) + 0.01 * w)
        b -= 0.35 * sum(errors) / len(ys)
    return w, b


def accuracy(actual, predictions):
    return sum(a == p for a, p in zip(actual, predictions)) / len(actual)


def confusion(actual, predictions):
    cells = [[0, 0], [0, 0]]
    for a, p in zip(actual, predictions):
        cells[a][p] += 1
    return cells


def macro_f1(cells):
    scores = []
    for label in (0, 1):
        tp = cells[label][label]
        fp = cells[1 - label][label]
        fn = cells[label][1 - label]
        denom = 2 * tp + fp + fn
        scores.append(2 * tp / denom if denom else 0.0)
    return sum(scores) / 2.0

SQL = """
SELECT d.akademik_yil, dk.acilis_id, dk.ogrenci_id,
       count(*) FILTER (WHERE gecmis.katildi) AS ilk_alti_katilim,
       CASE WHEN hedef.katildi THEN 0 ELSE 1 END AS hedef
FROM ogrenci_analiz.ders_kaydi dk
JOIN ogrenci_analiz.ders_acilisi d USING (acilis_id)
JOIN ogrenci_analiz.ogrenci o USING (ogrenci_id)
JOIN ogrenci_analiz.katilim gecmis
  ON gecmis.acilis_id = dk.acilis_id AND gecmis.ogrenci_id = dk.ogrenci_id
JOIN ogrenci_analiz.katilim hedef
  ON hedef.acilis_id = dk.acilis_id AND hedef.ogrenci_id = dk.ogrenci_id
  AND hedef.oturum_no = 7
WHERE d.ders_kodu = 'BIRUNI-SIM-VY'
  AND o.kohort = 'BIRUNI_SENTETIK_' || d.akademik_yil
  AND d.akademik_yil IN ('2024-2025', '2025-2026')
  AND gecmis.oturum_no BETWEEN 1 AND 6
GROUP BY d.akademik_yil, dk.acilis_id, dk.ogrenci_id, hedef.katildi
HAVING count(*) = 6
ORDER BY d.akademik_yil, dk.ogrenci_id
"""

db = input("Veritabani adi [ogrenci_taslak]: ").strip() or "ogrenci_taslak"
password = getpass("PostgreSQL postgres sifresi: ")
run_id = "devamsizlik_lr_saf_v1_" + datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%f")

with psycopg.connect(
    host="localhost", port=5432, dbname=db, user="postgres",
    password=password, connect_timeout=5,
) as conn:
    rows = conn.execute(SQL).fetchall()
    train = [r for r in rows if r[0] == "2024-2025"]
    test = [r for r in rows if r[0] == "2025-2026"]
    if len(train) != 80 or len(test) != 80:
        raise SystemExit(f"Beklenen 80/80 kayit bulunamadi: {len(train)}/{len(test)}")

    # 7. oturum yalnızca hedefi üretir; modelin girdisi değildir.
    x_train, y_train = [r[3] for r in train], [r[4] for r in train]
    x_test, y_test = [r[3] for r in test], [r[4] for r in test]
    if len(set(y_train)) < 2:
        raise SystemExit("Egitim grubunda iki sinif da bulunmali.")

    w, b = fit_logistic(x_train, y_train)
    probabilities = [sigmoid(w * (x / 3.0 - 1.0) + b) for x in x_test]
    predicted = [int(p >= 0.5) for p in probabilities]
    majority = int(sum(y_train) > len(y_train) / 2)
    baseline = [majority] * len(test)
    cells = confusion(y_test, predicted)

    with conn.cursor() as cur:
        cur.executemany(
            """
            INSERT INTO ogrenci_analiz.tahmin
                (acilis_id, ogrenci_id, tur, hedef_oturum_no, model_surumu, olasilik)
            VALUES (%s, %s, 'devamsizlik', 7, %s, %s)
            """,
            [
                (r[1], r[2], run_id, round(float(p), 5))
                for r, p in zip(test, probabilities)
            ],
        )
    saved = conn.execute(
        "SELECT count(*) FROM ogrenci_analiz.tahmin WHERE model_surumu = %s",
        (run_id,),
    ).fetchone()[0]
    if saved != len(test):
        raise RuntimeError("Tahmin kayit sayisi beklenen degerle eslesmedi.")

print(f"Egitim: {len(train)} | Test: {len(test)}")
print("Hedef: 7. oturum (0 = katildi, 1 = katilmadi)")
print(f"Model dogrulugu: {accuracy(y_test, predicted):.3f}")
print(f"Cogunluk taban cizgisi: {accuracy(y_test, baseline):.3f}")
print(f"Makro F1: {macro_f1(cells):.3f}")
print(f"Karisiklik matrisi (satir: gercek, sutun: tahmin, 0/1): {cells}")
print(f"PostgreSQL'e kaydedilen tahmin: {saved}")
print(f"Model surumu: {run_id}")
print("Sonuclar yalnizca sentetik veri icindir.")
