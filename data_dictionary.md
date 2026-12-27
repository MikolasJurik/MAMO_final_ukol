# Datový slovník

Všechny hlavní řady jsou z Eurostatu, staženy 2026-12-27 skriptem `data_raw/download_data.py`. Přesné URL jsou v `data_raw/download_log.json`, zdůvodnění voleb v `DECISIONS.md`. Hodnoty se při stažení neupravují; sloupec `flag` nese příznak Eurostatu.

## Surové řady: Česká republika

| | Reálný HDP | Cenový index | Krátká úroková sazba |
|---|---|---|---|
| **Soubor** | `cz_gdp_real_sa.csv` | `cz_hicp_monthly.csv` | `cz_rate_3m_monthly.csv` |
| **Tabulka Eurostatu** | `namq_10_gdp` | `prc_hicp_midx` | `irt_st_m` |
| **Kód řady** | geo=CZ, na_item=B1GQ, unit=CLV20_MNAC, s_adj=SCA | geo=CZ, coicop=CP00, unit=I15 | geo=CZ, int_rt=IRT_M3 |
| **Obsah** | HDP v tržních cenách, zřetězené objemy 2020 | HICP, všechny položky | 3M PRIBOR |
| **Jednotky** | mil. CZK, ceny roku 2020 | index, 2015 = 100 | % p.a. |
| **Frekvence** | čtvrtletní | měsíční | měsíční |
| **Sezónní očištění** | ano, sezónně a kalendářně (SCA) | ne, očištěno v transformaci (X-13) | netýká se |
| **Období, počet** | 1995Q1 až 2026Q3, 127 | 1996-01 až 2025-12, 360 | 1993-01 až 2026-11, 407 |
| **Aktualizace Eurostatu** | 2026-12-23 | 2026-02-06 | 2026-12-17 |

## Surové řady: eurozóna

| | Reálný HDP | Cenový index | Krátká úroková sazba |
|---|---|---|---|
| **Soubor** | `ea_gdp_real_sa.csv` | `ea_hicp_monthly.csv` | `ea_rate_3m_monthly.csv` |
| **Tabulka Eurostatu** | `namq_10_gdp` | `prc_hicp_midx` | `irt_st_m` |
| **Kód řady** | geo=EA12, na_item=B1GQ, unit=CLV20_MEUR, s_adj=SCA | geo=EA, coicop=CP00, unit=I15 | geo=EA, int_rt=IRT_M3 |
| **Obsah** | HDP v tržních cenách, zřetězené objemy 2020 | HICP, všechny položky | 3M EURIBOR |
| **Jednotky** | mil. EUR, ceny roku 2020 | index, 2015 = 100 | % p.a. |
| **Frekvence** | čtvrtletní | měsíční | měsíční |
| **Sezónní očištění** | ano, sezónně a kalendářně (SCA) | ne, očištěno v transformaci (X-13) | netýká se |
| **Období, počet** | 1995Q1 až 2026Q3, 127 | 1996-01 až 2025-12, 360 | 1990-01 až 2026-11, 443 |
| **Aktualizace Eurostatu** | 2026-12-23 | 2026-02-06 | 2026-12-17 |

HDP je v pevném složení EA12, HICP v proměnlivém složení (`DECISIONS.md`, D11).

## Kontrolní řady (do odhadu nevstupují)

| Soubor | Obsah | Zdroj | Období, počet změn |
|---|---|---|---|
| `cz_policy_rate_changes.csv` | 2T repo sazba ČNB, dny změn, % p.a. | web ČNB | 1995-12-08 až 2026-11-06, 118 |
| `ea_policy_rate_changes.csv` | sazba MRO ECB, dny změn, % p.a.; 28. 6. 2000 až 14. 10. 2008 minimální nabídková sazba | ECB Data Portal, `MRR_FR` a `MRR_MBR` | 1999-01-01 až 2026-12-23, 63 |

## Transformované řady (`data_transformed/`, xx = cz, ea)

| Proměnná | Definice | Jednotky | V modelu |
|---|---|---|---|
| `outputgap` | 100 × cyklická složka HP filtru (λ = 1600) z log reálného HDP, okno 2000Q1-2019Q4 | % odchylka od trendu | `outputgap = x` |
| `inflationq` | 400 × Δ log čtvrtletního průměru HICP očištěného X-13ARIMA-SEATS | % ročně | `inflationq = 4*pi` |
| `interest` | čtvrtletní průměr měsíční 3M sazby | % p.a. | `interest = 4*i` |

| Soubor | Obsah |
|---|---|
| `xx_obs.csv` | `date, outputgap, inflationq, interest`, 2001Q1-2012Q4 (48 čtvrtletí), centrováno. **Vstup pro Dynare.** |
| `xx_transformed_full.csv` | tytéž řady necentrované za 2000Q1-2019Q4 a kontrolní `inflationq_stl`, `inflationq_nsa`, `interest_policy` |
| `xx_sample_means.csv` | průměry za 2001Q1-2012Q4 před centrováním |
| `xx_x13_output.txt` | úplný výstup X-13ARIMA-SEATS |

Průměry před centrováním: ČR `outputgap` 0,058; `inflationq` 2,276; `interest` 2,541. EA `outputgap` 0,073; `inflationq` 2,101; `interest` 2,517.

## Výstupy (`results/data/`)

`xx_data_moments.csv` (momenty), `data_moments.tex` (společná tabulka), `robustness_moments.csv` (momenty kontrolních variant), grafy `data_series`, `inflation_sa_vs_nsa`, `rate_3m_vs_policy` (PDF a PNG).
