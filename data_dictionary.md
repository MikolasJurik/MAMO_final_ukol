# Datový slovník

Popis surových a transformovaných dat podle PLAN.md, krok 4 (část 7.1). Obě části připravila Osoba 2, část za eurozónu kontroluje Osoba 4 (`DECISIONS.md`, D10).

## Česká republika

Vintage: staženo 12. 12. 2026 (21:00 UTC) skriptem `data_raw/download_cz.py`. Přesné URL a čas stažení jsou v `data_raw/download_log_cz.json`.

### Surové řady (`data_raw/`)

| | Reálný HDP | Cenový index | Krátká úroková sazba |
|---|---|---|---|
| **Soubor** | `cz_gdp_real_sa.csv` | `cz_cpi_monthly.csv` | `cz_repo_changes.csv` |
| **Přesný název** | Gross domestic product at market prices, chain linked volumes (2020), million units of national currency | Consumer Price Indices: All items, Czechia (OECD Main Economic Indicators) | 2T repo sazba ČNB |
| **Původní zdroj** | ČSÚ, čtvrtletní národní účty | ČSÚ, index spotřebitelských cen | ČNB |
| **Odkud staženo** | Eurostat API, tabulka `namq_10_gdp` | FRED (St. Louis Fed), přebírá OECD MEI | web ČNB, historie repo sazby (`vyvoj_repo_historie.txt`) |
| **Kód řady** | `namq_10_gdp`: geo=CZ, na_item=B1GQ, unit=CLV20_MNAC, s_adj=SCA | `CZECPIALLMINMEI` | není (soubor ČNB) |
| **Jednotky** | mil. Kč, stálé ceny roku 2020 (zřetězené objemy) | index, 2015 = 100 | % p.a. |
| **Frekvence** | čtvrtletní | měsíční | data změn sazby (sazba platí od uvedeného dne do další změny) |
| **Sezónní očištění** | ano, sezónně a kalendářně očištěno (SCA) | ne | nerelevantní |
| **Vintage zdroje** | aktualizace Eurostatu 9. 12. 2026 | řada ukončena OECD, poslední hodnota 2025-04 | aktuální k 12. 12. 2026 |
| **První období** | 1995Q1 | 1991-01 | 1995-12-08 |
| **Poslední období** | 2026Q3 | 2025-04 | 2026-11-06 |
| **Počet pozorování** | 127 čtvrtletí | 412 měsíců | 118 změn |
| **Úpravy při stažení** | žádné; sloupec `flag` nese příznak Eurostatu (pro 2000-2019 prázdný) | žádné | převod data na ISO formát a desetinné čárky na tečku |

Kontrola věrohodnosti: HDP 2000Q1 = 897,6 mld. Kč, 2019Q4 = 1 553,7 mld. Kč; CPI 2000-01 = 71,6, 2019-12 = 109,4; repo sazba 0,05 % od 2. 11. 2012 odpovídá historii ČNB.

### Transformované řady (`data_transformed/`)

Vytváří je `data_transformed/transform_data.py CZ`. Postup a jeho zdůvodnění jsou v `DECISIONS.md`.

| Proměnná | Definice | Jednotky | Proměnná v modelu |
|---|---|---|---|
| `outputgap` | 100 × cyklická složka HP filtru (λ = 1600) z log reálného HDP, filtr na okně 2000Q1-2019Q4 | % odchylka HDP od trendu | `outputgap = x` |
| `inflationq` | 400 × Δ log CPI; měsíční CPI sezónně očištěno X-13ARIMA-SEATS (D5), pak zprůměrováno na čtvrtletí | p.b. ročně (anualizovaná mezičtvrtletní inflace) | `inflationq = 4*pi` |
| `interest` | čtvrtletní průměr denní hodnoty 2T repo sazby (kalendářní dny) | % p.a. | `interest = 4*i` |

| Soubor | Obsah |
|---|---|
| `cz_obs.csv` | `date, outputgap, inflationq, interest`, 2001Q1-2012Q4 (48 čtvrtletí), centrováno na nulový průměr. Vstup pro Dynare. |
| `cz_transformed_full.csv` | stejné řady necentrované za 2000Q1-2019Q4 a navíc `inflationq_stl` (inflace očištěná robustní STL, pro robustnost) a `inflationq_nsa` (inflace bez sezónního očištění, pro kontrolu) |
| `cz_x13_output.txt` | úplný výstup X-13ARIMA-SEATS (zvolený model, odlehlé hodnoty, diagnostika) |
| `cz_sample_means.csv` | průměry za 2001Q1-2012Q4 před centrováním |

Průměry před centrováním (2001Q1-2012Q4): `outputgap` 0,058; `inflationq` 2,426; `interest` 2,276.

## Eurozóna

Připravila Osoba 2, kontroluje Osoba 4 (`DECISIONS.md`, D10). Vintage: staženo 16. 12. 2026 (12:57 UTC) skriptem `data_raw/download_ea.py`. Přesné URL a čas stažení jsou v `data_raw/download_log_ea.json`.

Všechny řady jsou za **eurozónu v proměnlivém složení** (EA12 v roce 2001, EA13 2007, EA15 2008, EA16 2009, EA17 2011 atd.), tedy za oblast, pro kterou ECB v daném čase dělala měnovou politiku (`DECISIONS.md`, D11).

### Surové řady (`data_raw/`)

| | Reálný HDP | Cenový index | Krátká úroková sazba |
|---|---|---|---|
| **Soubor** | `ea_gdp_real_sa.csv` | `ea_hicp_monthly.csv` | `ea_mro_changes.csv` |
| **Přesný název** | Gross domestic product at market prices, chain linked volumes (2020), million euro | HICP, all-items (CP00), index 2015 = 100 | sazba hlavních refinančních operací ECB (MRO) |
| **Původní zdroj** | národní statistické úřady, agregace Eurostat | národní statistické úřady, agregace Eurostat | ECB |
| **Odkud staženo** | Eurostat API, tabulka `namq_10_gdp` | Eurostat API, tabulka `prc_hicp_midx` | ECB Data Portal API |
| **Kód řady** | `namq_10_gdp`: geo=EA, na_item=B1GQ, unit=CLV20_MEUR, s_adj=SCA | `prc_hicp_midx`: geo=EA, coicop=CP00, unit=I15 | `FM.D.U2.EUR.4F.KR.MRR_FR.LEV` (pevná sazba) a `FM.D.U2.EUR.4F.KR.MRR_MBR.LEV` (minimální nabídková sazba) |
| **Jednotky** | mil. EUR, stálé ceny roku 2020 (zřetězené objemy) | index, 2015 = 100 | % p.a. |
| **Frekvence** | čtvrtletní | měsíční | data změn sazby (sazba platí od uvedeného dne do další změny) |
| **Sezónní očištění** | ano, sezónně a kalendářně očištěno (SCA) | ne | nerelevantní |
| **Vintage zdroje** | aktualizace Eurostatu 9. 12. 2026 | aktualizace Eurostatu 6. 2. 2026; tabulka končí 2025-12 (index 2015 = 100) | aktuální k 16. 12. 2026 |
| **První období** | 1995Q1 | 1996-01 | 1999-01-01 |
| **Poslední období** | 2026Q3 | 2025-12 | 2026-09-16 |
| **Počet pozorování** | 127 čtvrtletí | 360 měsíců | 62 změn |
| **Úpravy při stažení** | žádné; sloupec `flag` nese příznak Eurostatu (pro 2000-2019 prázdný, 1995 označeno „e“ = odhad) | žádné; sloupec `flag` (pro 1999-2019 prázdný) | spojení dvou řad ECB do jednoho seznamu změn, sloupec `source` uvádí, ze které řady sazba pochází |

**Sazba MRO 2000-2008:** od 28. 6. 2000 do 14. 10. 2008 probíhaly hlavní refinanční operace jako tendry s proměnnou sazbou a ECB vyhlašovala minimální nabídkovou sazbu (18 změn v tomto období, `source = MRR_MBR`). Pro toto období používáme právě ji, protože to byla oficiálně vyhlašovaná měnověpolitická sazba ECB. Skutečné sazby v tendrech byly mírně vyšší.

Kontrola věrohodnosti: HDP 2000Q1 = 2 310 mld. EUR, 2019Q4 = 3 086 mld. EUR; HICP 2000-01 = 75,1, 2019-12 = 105,4; sazba MRO 4,75 % od 6. 10. 2000, 1,00 % od 13. 5. 2009 a 0,75 % od 11. 7. 2012 odpovídá historii ECB.

### Transformované řady (`data_transformed/`)

Vytváří je `data_transformed/transform_data.py EA` stejným postupem jako pro ČR.

| Proměnná | Definice | Jednotky | Proměnná v modelu |
|---|---|---|---|
| `outputgap` | 100 × cyklická složka HP filtru (λ = 1600) z log reálného HDP, filtr na okně 2000Q1-2019Q4 | % odchylka HDP od trendu | `outputgap = x` |
| `inflationq` | 400 × Δ log HICP; měsíční HICP sezónně očištěn X-13ARIMA-SEATS (D5), pak zprůměrován na čtvrtletí | p.b. ročně (anualizovaná mezičtvrtletní inflace) | `inflationq = 4*pi` |
| `interest` | čtvrtletní průměr denní hodnoty sazby MRO (kalendářní dny) | % p.a. | `interest = 4*i` |

| Soubor | Obsah |
|---|---|
| `ea_obs.csv` | `date, outputgap, inflationq, interest`, 2001Q1-2012Q4 (48 čtvrtletí), centrováno na nulový průměr. Vstup pro Dynare. |
| `ea_transformed_full.csv` | stejné řady necentrované za 2000Q1-2019Q4 a navíc `inflationq_stl` a `inflationq_nsa` (pro kontrolu) |
| `ea_x13_output.txt` | úplný výstup X-13ARIMA-SEATS |
| `ea_sample_means.csv` | průměry za 2001Q1-2012Q4 před centrováním |

Průměry před centrováním (2001Q1-2012Q4): `outputgap` 0,148; `inflationq` 2,101; `interest` 2,391.

**Kontrola sezónního očištění proti ECB:** oficiální sezónně očištěný HICP ECB (`ICP.M.U2.Y.000000.3.INX`) dává za 2001Q1-2012Q4 anualizovanou mezičtvrtletní inflaci s korelací 0,90 vůči naší řadě (průměrný absolutní rozdíl 0,47 p.b.; SD 1,28 proti našim 1,14; autokorelace 0,28 proti 0,36). ECB očišťuje HICP nepřímo po jednotlivých složkách, proto řady nejsou totožné. Vlastní očištění používáme kvůli stejné metodě pro ČR i EA.
