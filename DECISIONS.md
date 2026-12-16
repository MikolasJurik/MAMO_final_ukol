# Rozhodnutí a předpoklady

Rozhodnutí, která doplňují nebo zpřesňují PLAN.md. Každé rozhodnutí uvádí, kdo ho navrhl, proč a jaký má dopad. Rozhodnutí se stavem „návrh“ musí odsouhlasit tým.

| ID | Rozhodnutí | Navrhl | Stav |
|---|---|---|---|
| D1 | Datové skripty v Pythonu | Osoba 2 | návrh |
| D2 | Zdroje českých dat | Osoba 2 | návrh |
| D3 | Čtvrtletní průměr sazby přes denní řadu | Osoba 2 | návrh |
| D4 | Okno HP filtru 2000Q1-2019Q4 | Osoba 2 | návrh |
| D5 | Sezónní očištění cenového indexu metodou X-13ARIMA-SEATS (dříve STL) | Osoba 2 | návrh |
| D6 | Formát vstupního CSV pro Dynare | Osoba 2 | návrh, ověří Osoba 3 |
| D7 | Odhad autokorelace: klasická ACF | Osoba 2 (po nezávislé kontrole) | návrh, týká se i Osoby 4 |
| D8 | Surová data zmrazena k vintage 12. 12. 2026 (ČR) a 16. 12. 2026 (EA) | Osoba 2 | návrh |
| D9 | Známá omezení transformace (do paperu) | Osoba 2 | návrh, zapracuje Osoba 1 |
| D10 | Data EA stahuje Osoba 2, kontroluje Osoba 4 | Osoba 2 | návrh, odsouhlasí Osoba 4 |
| D11 | Eurozóna v proměnlivém složení, sazba MRO včetně minimální nabídkové sazby | Osoba 2 | návrh, ověří Osoba 4 |

## D1 Datové skripty v Pythonu

Stažení a transformace dat jsou v Pythonu (`data_raw/download_cz.py`, `data_transformed/transform_data.py`). Testováno na Python 3.14.7, pandas 3.0.5, numpy 2.5.2, statsmodels 0.15.0, X-13ARIMA-SEATS 1.1 build 62 (D5). Stejný transformační skript se použije pro ČR i EA (`python data_transformed/transform_data.py CZ|EA`). Data EA stahuje `data_raw/download_ea.py` (D10).

## D2 Zdroje českých dat

- **HDP:** Eurostat `namq_10_gdp` místo přímého stažení z ČSÚ. Data do Eurostatu dodává ČSÚ, hodnoty jsou shodné a Eurostat má stabilní API, takže je stažení replikovatelné.
- **CPI:** OECD MEI přes FRED (`CZECPIALLMINMEI`), původní zdroj ČSÚ. Řada končí 2025-04, pro vzorek do 2019 to nevadí. Plán požaduje CPI, proto se nepoužívá HICP ČR.
- **Repo sazba:** oficiální historie 2T repo sazby z webu ČNB. ARAD ČNB by vyžadoval API klíč.

Podrobnosti v `data_dictionary.md`.

## D3 Čtvrtletní průměr sazby přes denní řadu

ČNB publikuje jen data změn sazby. Ze seznamu změn se vytvoří denní schodovitá řada (sazba platí od dne změny do další změny) a ta se zprůměruje přes kalendářní dny čtvrtletí. Je to přesnější než průměr tří měsíčních hodnot. Stejný postup se používá i pro sazbu MRO ECB, která se také mění skokově (D11).

## D4 Okno HP filtru 2000Q1-2019Q4

Plán říká aplikovat HP filtr na celou dodanou délku surových dat, která má být pokud možno 2000Q1-2019Q4. Staženo je sice 1995-2026, ale filtr běží na 2000Q1-2019Q4: covidové roky by zbytečně pohnuly trendem a okno je stejné pro ČR i EA. Základní vzorek 2001Q1-2012Q4 leží uvnitř okna, takže je omezen problém koncových bodů HP filtru. Okno se mění konstantami `HP_START`, `HP_END` ve skriptu.

## D5 Sezónní očištění cenového indexu metodou X-13ARIMA-SEATS

**Problém:** CPI ČR (stejně jako HICP) není sezónně očištěný. Anualizovaná mezičtvrtletní inflace má v 2001-2012 průměr v Q1 6,7 %, ale v Q4 -0,4 % (lednové změny regulovaných cen a DPH). Řada pak má autokorelaci 0,00 a model s inflační setrvačností by sezónní vzor vysvětloval jako nabídkové šoky.

**Řešení (od 16. 12. 2026):** měsíční cenový index se sezónně očistí programem X-13ARIMA-SEATS (U.S. Census Bureau, verze 1.1 build 62) a teprve potom se zprůměruje na čtvrtletí a spočítá se inflace. Nastavení:

- okno 1999-10 až 2019-12 (měsíce okna HP filtru plus předchozí čtvrtletí),
- multiplikativní model (logaritmická transformace),
- automatický výběr regARIMA modelu, automatická detekce odlehlých hodnot (aditivní AO a posuny úrovně LS),
- dekompozice X-11, bez efektu pracovních dnů (u cenového indexu nedává smysl).

Odlehlé hodnoty se při odhadu sezónní složky vyřadí, ale v očištěné řadě zůstávají, takže jednorázové cenové skoky nejsou považovány za sezónnost. Pro ČR X-13 zvolil model (1 1 0)(0 1 1) a jako odlehlou hodnotu označil posun úrovně v lednu 2008 (`LS2008.Jan`, t = 6,0). Skok v lednu 2012 jako odlehlou hodnotu neoznačil, ale sezónní faktor pro leden se v letech 2005-2014 drží mezi 1,0028 a 1,0040, takže jej do sezónnosti nepřenáší. Úplný výstup X-13 je v `data_transformed/cz_x13_output.txt`.

Oficiální SA řada CPI pro ČR neexistuje, proto se stejná metoda používá i pro EA, aby byly obě ekonomiky srovnatelné. Výsledek pro EA je zkontrolován proti oficiálnímu SA HICP ECB (`ICP.M.U2.Y.000000.3.INX`), viz níže.

**Program X-13 není v repozitáři.** Hotová data (`XX_obs.csv` a ostatní výstupy) v gitu jsou, takže pro práci s nimi program potřeba není. Pouze pro nový běh `transform_data.py` je nutné stáhnout `x13as_ascii-v1-1-b62.zip` z https://www2.census.gov/software/x-13arima-seats/x13as/windows/program-archives/ a rozbalit do `tools/x13as/` (Windows). Na Linuxu nebo macOS je potřeba binárka `x13as` a cesta k její složce v proměnné prostředí `X13PATH`. Skript při chybějícím programu vypíše tento návod.

**Dopad (ČR, 2001Q1-2012Q4):**

| | Bez očištění | X-13 (použito) | STL robustní (dříve) |
|---|---|---|---|
| SD inflace | 3,62 | 2,41 | 2,57 |
| Autokorelace lag 1 (klasická ACF, D7) | 0,00 | 0,41 | 0,36 |
| Průměr | 2,45 | 2,43 | 2,44 |
| Průměr Q1 / Q2 / Q3 / Q4 | 6,7 / 2,1 / 1,4 / -0,4 | 3,0 / 2,3 / 2,3 / 2,0 | 3,6 / 2,7 / 2,3 / 1,2 |
| p-hodnota F-testu sezónních dummy | 0,000 | 0,820 | 0,151 |
| totéž bez 2008Q1 a 2012Q1 | 0,000 | 0,916 | 0,323 |

Po vyřazení skoků 2008Q1 a 2012Q1 vychází u X-13 průměr Q1 1,8 % proti celkovému průměru 2,15 %, tedy mírně nižší, ale zdaleka ne významně. X-13 tak odstraňuje sezónnost rovnoměrněji než robustní STL, u které zůstávalo Q4 zhruba o 1 p.b. níže.

**Proč nejdřív STL a pak přechod na X-13:** STL byla původně zvolena, protože nevyžaduje externí program. Rozbor citlivosti ukázal její slabiny: robustní varianta nedočišťovala Q4 a s nulovou vahou vyřadila 9 z 81 čtvrtletí, nerobustní varianta naopak rozprostírala skoky z DPH do Q1 všech let (průměr Q1 bez skoků 1,55 % proti 2,20 %). X-13ARIMA-SEATS je standardní metoda statistických úřadů a centrálních bank, odlehlé hodnoty modeluje explicitně a ve výsledné řadě nezůstává statisticky významná sezónnost. Neočištěná inflace (`inflationq_nsa`) a varianta s robustní STL (`inflationq_stl`) zůstávají pro kontrolu v `cz_transformed_full.csv`. STL lze uvést jako citlivostní variantu v robustnosti.

Volba metody ovlivní hlavně SD a autokorelaci inflace, a tím odhad `sd_supply` a datové momenty.

**Eurozóna (2001Q1-2012Q4):** HICP EA má jiný sezónní vzor než CPI ČR (nízké Q1 a Q3 kvůli výprodejům, vysoké Q2): neočištěná inflace má průměr Q1 0,96 % a Q2 4,99 %, autokorelaci -0,45 a p-hodnotu F-testu 0,000. Po očištění X-13 (model (1 1 0)(0 1 1), bez odlehlých hodnot) je SD 1,14, autokorelace 0,36, průměry čtvrtletí 2,0-2,2 % a p-hodnota 0,974. Robustní STL by dala SD 1,33, autokorelaci 0,12 a p = 0,102. Oficiální SA HICP ECB koreluje s naší řadou 0,90 (se STL 0,87), podrobnosti v `data_dictionary.md`.

## D6 Formát vstupního CSV pro Dynare

`XX_obs.csv` má podle plánu sloupce `date, outputgap, inflationq, interest`, datum ve formátu `2001Q1`. Dynare by měl soubor načíst přes dseries. Osoba 3 ověří ve své verzi Dynare; pokud sloupec `date` vadí, doplní se do skriptu varianta bez něj.

## D7 Odhad autokorelace: klasická ACF

Autokorelace lag 1 v datových momentech (`data_moments.py`, funkce `acf1`) se počítá jako klasická ACF: $\sum_t (x_t-\bar x)(x_{t-1}-\bar x) / \sum_t (x_t-\bar x)^2$, se společným průměrem a rozptylem celé řady. Původně byla použita `pandas.Series.autocorr()`, tj. Pearsonova korelace dvou posunutých podvzorků, každého s vlastním průměrem. Ta u řad s trendem uvnitř vzorku vychází výrazně výš:

| Autokorelace lag 1, ČR 2001Q1-2012Q4 (data se STL, před přechodem na X-13) | pandas `autocorr` (původně) | klasická ACF (nyní) |
|---|---|---|
| outputgap | 0,926 | 0,915 |
| inflationq | 0,362 | 0,359 |
| interest | 0,974 | 0,894 |

Klasická ACF odpovídá definici populační autokorelace, kterou vrací Dynare. **Pro modelové momenty ze simulace (část 11.1) se musí použít stejná funkce `acf1`**, a to pro ČR i EA, jinak srovnání data vs. model není konzistentní.

## D8 Surová data zmrazena k vintage 12. 12. 2026 (ČR) a 16. 12. 2026 (EA)

`download_cz.py` i `download_ea.py` při spuštění surové CSV přepíšou. Eurostat HDP průběžně reviduje, takže nový běh by mohl tiše změnit výsledky. Pro replikaci se proto používají CSV uložená v gitu (vintage v `download_log_cz.json` a `download_log_ea.json`) a skripty pro stažení se znovu nespouštějí. Oba skripty také ověřují, že Eurostat vrátil právě jednu řadu (jinak by indexování JSON-stat přiřadilo hodnoty ke špatným čtvrtletím). Kontrolní stažení 13. 12. 2026 dalo pro 2000-2019 shodné hodnoty HDP.

## D9 Známá omezení transformace (do paperu)

1. **Dvoustranné filtry.** HP filtr i sezónní očištění (X-13, klouzavé průměry X-11) jsou dvoustranné, takže hodnoty za 2001-2012 částečně využívají data z let 2013-2019. To je u ex post analýzy standardní postup, v paperu stačí jedna věta.
2. **Centrování a reálná úroková sazba.** Každá řada se centruje svým průměrem, jak určuje plán (ČR: inflace 2,43 %, sazba 2,28 %; EA: inflace 2,10 %, sazba 2,39 %). Průměrná reálná sazba ve vzorku je tak v ČR zhruba -0,15 % a v EA zhruba +0,3 % ročně, kdežto $\beta = 0{,}9913$ implikuje steady-state reálnou sazbu zhruba 3,5 % ročně. Model pracuje s odchylkami, takže to odhad neovlivní, ale jde o pravděpodobný dotaz u obhajoby a patří to do části o omezeních.
3. **Tendry ECB.** V období 6/2000-10/2008 ECB prováděla hlavní refinanční operace jako tendry s proměnnou sazbou a vyhlašovala jen minimální nabídkovou sazbu. Používáme ji (D11), skutečné sazby v tendrech byly mírně vyšší.

## D10 Data EA stahuje Osoba 2, kontroluje Osoba 4

PLAN.md původně svěřil surová data EA Osobě 4 a kontrolu jejich transformace Osobě 2. Protože transformační skript, sezónní očištění X-13 i stahovací postup už existovaly pro ČR, připravila data EA Osoba 2 stejným postupem (`data_raw/download_ea.py`, `transform_data.py EA`, `data_moments.py EA`). Tím odpadá i nutnost, aby Osoba 4 instalovala X-13. Role kontroly se prohazují: **Osoba 4 kontroluje data EA i ČR** (zdroje, agregát eurozóny, sazbu MRO, transformaci a momenty), aby žádná datová řada nezůstala bez nezávislé kontroly. Osobě 4 zůstává odhad EA a všechno další podle plánu.

## D11 Eurozóna v proměnlivém složení, sazba MRO včetně minimální nabídkové sazby

- **Agregát:** HDP i HICP za eurozónu v proměnlivém složení (Eurostat `geo=EA`: EA12 v roce 2001, EA13 2007, EA15 2008, EA16 2009, EA17 2011 atd.). Odpovídá oblasti, pro kterou ECB v daném čase dělala měnovou politiku, a na HICP v tomto složení ECB definuje inflační cíl. Alternativa s pevným složením (EA19, EA20) by do vzorku 2001-2012 zahrnula i země, které tehdy euro neměly. Obě řady (HDP i HICP) používají stejný agregát.
- **Sazba MRO:** ECB Data Portal má dvě řady: pevnou sazbu (`MRR_FR`, do 27. 6. 2000 a od 15. 10. 2008) a minimální nabídkovou sazbu při tendrech s proměnnou sazbou (`MRR_MBR`, 28. 6. 2000 až 14. 10. 2008). Řady se nepřekrývají a skript je spojí do jednoho seznamu změn (sloupec `source`). Minimální nabídková sazba byla v tomto období oficiálně vyhlašovanou měnověpolitickou sazbou ECB. Skutečné průměrné sazby v tendrech byly o něco vyšší, proto tuto volbu uvádíme mezi omezeními (D9). PLAN.md vylučuje EURIBOR bez rozhodnutí celého týmu.
- **HICP:** tabulka Eurostatu `prc_hicp_midx` (index 2015 = 100) končí 2025-12. Pro okno 1999-2019 to nevadí.

