# Rozhodnutí a předpoklady

Rozhodnutí, která doplňují nebo zpřesňují PLAN.md. Každé rozhodnutí uvádí, kdo ho navrhl, proč a jaký má dopad. Rozhodnutí se stavem „návrh“ musí odsouhlasit tým.

| ID | Rozhodnutí | Navrhl | Stav |
|---|---|---|---|
| D1 | Datové skripty v Pythonu | Osoba 2 | návrh |
| D2 | Zdroje českých dat | Osoba 2 | návrh |
| D3 | Čtvrtletní průměr sazby přes denní řadu | Osoba 2 | návrh |
| D4 | Okno HP filtru 2000Q1-2019Q4 | Osoba 2 | návrh |
| D5 | Sezónní očištění cenového indexu metodou STL | Osoba 2 | návrh |
| D6 | Formát vstupního CSV pro Dynare | Osoba 2 | návrh, ověří Osoba 3 |

## D1 Datové skripty v Pythonu

Stažení a transformace dat jsou v Pythonu (`data_raw/download_cz.py`, `data_transformed/transform_data.py`). Testováno na Python 3.14.7, pandas 3.0.5, numpy 2.5.2, statsmodels 0.15.0. Stejný transformační skript se použije pro ČR i EA (`python data_transformed/transform_data.py CZ|EA`), Osoba 4 jen doplní konfiguraci vstupních souborů EA.

## D2 Zdroje českých dat

- **HDP:** Eurostat `namq_10_gdp` místo přímého stažení z ČSÚ. Data do Eurostatu dodává ČSÚ, hodnoty jsou shodné a Eurostat má stabilní API, takže je stažení replikovatelné.
- **CPI:** OECD MEI přes FRED (`CZECPIALLMINMEI`), původní zdroj ČSÚ. Řada končí 2025-04, pro vzorek do 2019 to nevadí. Plán požaduje CPI, proto se nepoužívá HICP ČR.
- **Repo sazba:** oficiální historie 2T repo sazby z webu ČNB. ARAD ČNB by vyžadoval API klíč.

Podrobnosti v `data_dictionary.md`.

## D3 Čtvrtletní průměr sazby přes denní řadu

ČNB publikuje jen data změn sazby. Ze seznamu změn se vytvoří denní schodovitá řada (sazba platí od dne změny do další změny) a ta se zprůměruje přes kalendářní dny čtvrtletí. Je to přesnější než průměr tří měsíčních hodnot. Stejný postup se hodí i pro sazbu MRO ECB, která se také mění skokově.

## D4 Okno HP filtru 2000Q1-2019Q4

Plán říká aplikovat HP filtr na celou dodanou délku surových dat, která má být pokud možno 2000Q1-2019Q4. Staženo je sice 1995-2026, ale filtr běží na 2000Q1-2019Q4: covidové roky by zbytečně pohnuly trendem a okno je stejné pro ČR i EA. Základní vzorek 2001Q1-2012Q4 leží uvnitř okna, takže je omezen problém koncových bodů HP filtru. Okno se mění konstantami `HP_START`, `HP_END` ve skriptu.

## D5 Sezónní očištění cenového indexu metodou STL

**Problém:** CPI ČR (stejně jako HICP) není sezónně očištěný. Anualizovaná mezičtvrtletní inflace má v 2001-2012 průměr v Q1 6,7 %, ale v Q4 -0,4 % (lednové změny regulovaných cen a DPH). Řada pak má autokorelaci 0,00 a model s inflační setrvačností by sezónní vzor vysvětloval jako nabídkové šoky.

**Řešení:** log čtvrtletního cenového indexu se před výpočtem inflace sezónně očistí metodou STL (statsmodels, period = 4, robust = True), odhadnuto na okně 1999Q4-2019Q4. Oficiální SA řada CPI pro ČR neexistuje, proto se stejná metoda použije i pro EA, aby byly obě ekonomiky srovnatelné. Pro EA lze výsledek zkontrolovat proti SA HICP ECB (`ICP.M.U2.Y.000000.3.INX`).

**Dopad (ČR, 2001Q1-2012Q4):**

| | Bez očištění | STL |
|---|---|---|
| SD inflace | 3,62 | 2,57 |
| Autokorelace lag 1 | 0,00 | 0,36 |
| Průměr | 2,45 | 2,44 |
| p-hodnota F-testu sezónních dummy | 0,000 | 0,151 |

Zbylý vyšší průměr Q1 po očištění tvoří jednorázové šoky 2008Q1 a 2012Q1 (zvýšení DPH a regulovaných cen). Bez nich je p-hodnota 0,32. Robustní STL je nechává v datech jako skutečné šoky, nikoli jako sezónnost. Neočištěná inflace je pro kontrolu uložena ve sloupci `inflationq_nsa` v `cz_transformed_full.csv`.

## D6 Formát vstupního CSV pro Dynare

`XX_obs.csv` má podle plánu sloupce `date, outputgap, inflationq, interest`, datum ve formátu `2001Q1`. Dynare by měl soubor načíst přes dseries. Osoba 3 ověří ve své verzi Dynare; pokud sloupec `date` vadí, doplní se do skriptu varianta bez něj.
