# Datový slovník

Popis surových a transformovaných dat podle PLAN.md, krok 4 (část 7.1). Českou část vyplňuje Osoba 2, část za eurozónu Osoba 4.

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
| `inflationq` | 400 × Δ log CPI; CPI zprůměrováno na čtvrtletí a sezónně očištěno metodou STL | p.b. ročně (anualizovaná mezičtvrtletní inflace) | `inflationq = 4*pi` |
| `interest` | čtvrtletní průměr denní hodnoty 2T repo sazby (kalendářní dny) | % p.a. | `interest = 4*i` |

| Soubor | Obsah |
|---|---|
| `cz_obs.csv` | `date, outputgap, inflationq, interest`, 2001Q1-2012Q4 (48 čtvrtletí), centrováno na nulový průměr. Vstup pro Dynare. |
| `cz_transformed_full.csv` | stejné řady necentrované za 2000Q1-2019Q4 a navíc `inflationq_nsa` (inflace bez sezónního očištění, pro kontrolu) |
| `cz_sample_means.csv` | průměry za 2001Q1-2012Q4 před centrováním |

Průměry před centrováním (2001Q1-2012Q4): `outputgap` 0,058; `inflationq` 2,440; `interest` 2,276.

## Eurozóna

Doplní Osoba 4 ve stejné struktuře (reálný HDP SCA, HICP, sazba hlavních refinančních operací ECB). Pro kontrolu sezónního očištění lze použít oficiální SA HICP ECB, řada `ICP.M.U2.Y.000000.3.INX`.

Poznámka k sazbě MRO: od 28. 6. 2000 do 14. 10. 2008 probíhaly hlavní refinanční operace jako tendry s proměnnou sazbou a ECB vyhlašovala jen minimální nabídkovou sazbu. Do sloupce „Úpravy“ uvést, která sazba byla pro toto období použita (viz `DECISIONS.md`, D9).
