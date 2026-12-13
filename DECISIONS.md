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
| D7 | Odhad autokorelace: klasická ACF | Osoba 2 (po nezávislé kontrole) | návrh, týká se i Osoby 4 |
| D8 | Surová data zmrazena k vintage 12. 12. 2026 | Osoba 2 | návrh |
| D9 | Známá omezení transformace (do paperu) | Osoba 2 | návrh, zapracuje Osoba 1 |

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
| Autokorelace lag 1 (klasická ACF, D7) | 0,00 | 0,36 |
| Průměr | 2,45 | 2,44 |
| p-hodnota F-testu sezónních dummy | 0,000 | 0,151 |

Zbylý vyšší průměr Q1 po očištění tvoří jednorázové šoky 2008Q1 a 2012Q1 (zvýšení DPH a regulovaných cen). Bez nich je p-hodnota 0,32. Robustní STL je nechává v datech jako skutečné šoky, nikoli jako sezónnost. Neočištěná inflace je pro kontrolu uložena ve sloupci `inflationq_nsa` v `cz_transformed_full.csv`.

Po očištění zůstává průměr Q1 3,6 % proti Q4 1,2 % (Q2 2,7 %, Q3 2,3 %). Rozdíl není statisticky významný a tvoří ho z velké části právě šoky 2008Q1 a 2012Q1. V paperu to uvést.

**Citlivost na robustní variantu STL (ČR, 2001Q1-2012Q4):**

| | STL robustní (použito) | STL nerobustní |
|---|---|---|
| SD inflace | 2,57 | 2,32 |
| Autokorelace lag 1 | 0,36 | 0,50 |
| Průměr Q1 / Q4 | 3,6 / 1,2 | 2,6 / 2,2 |
| p-hodnota F-testu sezónních dummy | 0,151 | 0,976 |

Ani jedna varianta není jednoznačně lepší. Kontrola po vyřazení skoků 2008Q1 a 2012Q1 (průměr inflace podle čtvrtletí):

| Bez 2008Q1 a 2012Q1 | Průměr | Q1 | Q2 | Q3 | Q4 | p-hodnota |
|---|---|---|---|---|---|---|
| STL robustní | 2,15 | 2,45 | 2,74 | 2,26 | 1,20 | 0,323 |
| STL nerobustní | 2,20 | 1,55 | 2,57 | 2,41 | 2,19 | 0,681 |

- **Nerobustní STL přečišťuje Q1.** Skoky z DPH započítá do sezónní složky (průměrný efekt na inflaci v Q1 je 4,2 p.b. proti 3,2 p.b. u robustní varianty), takže v běžných letech vychází inflace v Q1 zhruba o 1 p.b. nižší, než by měla. Vysoké p = 0,976 je dané hlavně tím, že vysoké hodnoty z let 2008 a 2012 rozprostře do všech Q1.
- **Robustní STL nedočišťuje Q4.** Q1 v běžných letech sedí na průměru, ale Q4 vychází zhruba o 1 p.b. níž. Navíc s nulovou vahou (< 0,1) vyřadí 9 z 81 čtvrtletí (2001Q3, 2003Q3, 2003Q4, 2006Q4, 2007Q1, 2008Q1-Q3, 2012Q1), z nichž ne všechna odpovídají známé jednorázové události.
- Nejčistším řešením by byl X-13ARIMA-SEATS s explicitními dummy proměnnými pro změny DPH a regulovaných cen.

Závěr: robustní varianta zůstává základní, protože jednorázové cenové skoky nechá v datech jako nabídkové šoky, což odpovídá interpretaci modelu, a nesnižuje inflaci v Q1 běžných let. Zbytková sezónnost v Q4 je její známá slabina. Volba ovlivní hlavně SD a autokorelaci inflace, a tím odhad `sd_supply` a datové momenty. Nerobustní STL (případně X-13) se uvede jako citlivostní varianta v robustnosti, pokud zbyde čas.

## D6 Formát vstupního CSV pro Dynare

`XX_obs.csv` má podle plánu sloupce `date, outputgap, inflationq, interest`, datum ve formátu `2001Q1`. Dynare by měl soubor načíst přes dseries. Osoba 3 ověří ve své verzi Dynare; pokud sloupec `date` vadí, doplní se do skriptu varianta bez něj.

## D7 Odhad autokorelace: klasická ACF

Autokorelace lag 1 v datových momentech (`data_moments.py`, funkce `acf1`) se počítá jako klasická ACF: $\sum_t (x_t-\bar x)(x_{t-1}-\bar x) / \sum_t (x_t-\bar x)^2$, se společným průměrem a rozptylem celé řady. Původně byla použita `pandas.Series.autocorr()`, tj. Pearsonova korelace dvou posunutých podvzorků, každého s vlastním průměrem. Ta u řad s trendem uvnitř vzorku vychází výrazně výš:

| Autokorelace lag 1, ČR 2001Q1-2012Q4 | pandas `autocorr` (původně) | klasická ACF (nyní) |
|---|---|---|
| outputgap | 0,926 | 0,915 |
| inflationq | 0,362 | 0,359 |
| interest | 0,974 | 0,894 |

Klasická ACF odpovídá definici populační autokorelace, kterou vrací Dynare. **Pro modelové momenty ze simulace (část 11.1) se musí použít stejná funkce `acf1`**, a to pro ČR i EA, jinak srovnání data vs. model není konzistentní.

## D8 Surová data zmrazena k vintage 12. 12. 2026

`download_cz.py` při spuštění surové CSV přepíše. Eurostat HDP průběžně reviduje, takže nový běh by mohl tiše změnit výsledky. Pro replikaci se proto používají CSV uložená v gitu (vintage v `download_log_cz.json`) a skript pro stažení se znovu nespouští. Skript nově také ověřuje, že Eurostat vrátil právě jednu řadu (jinak by indexování JSON-stat přiřadilo hodnoty ke špatným čtvrtletím). Kontrolní stažení 13. 12. 2026 dalo pro 2000-2019 shodné hodnoty HDP.

## D9 Známá omezení transformace (do paperu)

1. **Dvoustranné filtry.** HP filtr i STL jsou dvoustranné, takže hodnoty za 2001-2012 částečně využívají data z let 2013-2019. To je u ex post analýzy standardní postup, v paperu stačí jedna věta.
2. **Centrování a reálná úroková sazba.** Každá řada se centruje svým průměrem (inflace 2,44 %, sazba 2,28 %), jak určuje plán. Průměrná reálná sazba ve vzorku je tak zhruba 0 % ročně, kdežto $\beta = 0{,}9913$ implikuje steady-state reálnou sazbu zhruba 3,5 % ročně. Model pracuje s odchylkami, takže to odhad neovlivní, ale jde o pravděpodobný dotaz u obhajoby a patří to do části o omezeních.
3. **Tendry ECB (kontrola EA).** V období 6/2000-10/2008 ECB prováděla hlavní refinanční operace jako tendry s proměnnou sazbou a sazba MRO byla jen minimální nabídková sazba. Uvést v datovém slovníku EA.
