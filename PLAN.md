
## 0. Zmrazené rozhodnutí projektu

| Položka | Závazné rozhodnutí |
|---|---|
| **Téma** | Srovnání reakce mezery výstupu, inflace a krátké úrokové sazby na monetární, poptávkový a nabídkový šok v České republice a eurozóně |
| **Model** | `NK_CGG99`, hybridní verze Clarida–Galí–Gertler (1999) z MacroModu, dodaný soubor `NK_CGG99.mod` |
| **Základní vzorek odhadu** | **2001Q1–2012Q4** pro obě ekonomiky |
| **Surová data** | dodat pokud možno 2000Q1–2019Q4; pro odhad se vybere základní okno 2001Q1–2012Q4 |
| **Pozorovatelné proměnné** | mezera výstupu, anualizovaná inflace, krátká úroková sazba |
| **Šoky** | monetární, poptávkový (`demand_`), nabídkový (`inflation_`) |
| **Modelové rovnice** | hybridní IS a Phillipsova křivka beze změny; nemění se struktura modelu |
| **Výstup** | paper v šabloně `sablona/sablona.tex`, Dynare soubory, data, skripty, výsledky, prezentace max. 15 minut |

### Výzkumná otázka pro paper

> Liší se reakce mezery výstupu a inflace na monetární, poptávkový a nabídkový šok v České republice a eurozóně? Lze rozdíly připsat odlišné cenové rigiditě, setrvačnosti ekonomiky a odlišné reakci měnových pravidel? Je odhadnutá dlouhodobá reakce měnové politiky na inflaci v obou ekonomikách konzistentní s Taylorovým principem?




---

## 2. Rozdělení práce mezi 4 osoby

| Osoba                                        | Je odpovědná za                                                                                                                                           | První odevzdání                       |
| -------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------- |
| **Osoba 1 — Teorie a model**                 | výzkumnou otázku, popis modelu, hybridní rovnice, odvození FOC domácnosti a firmy, interpretaci parametrů, tabulku proměnných a parametrů, psaní části o robustnosti a omezeních, finální jazykovou a věcnou kontrolu paperu, draft banky dotazů pro kolegy | kostra paperu s rovnicemi do 48 hodin |
| **Osoba 2 — Data ČR**                        | surová data ČR i EA, text o datech pro obě ekonomiky, transformace, grafy dat, deskriptivní statistiky a datové momenty ČR, datový slovník, **české modelové momenty a českou historickou dekompozici po dodání posterioru od Osoby 3** | CZ raw data + první grafy             |
| **Osoba 3 — Dynare a odhad ČR**              | audit `.mod`, rekonstrukci parametrů pravidla, kalibrovanou simulaci, estimation-ready kopii, odhad ČR, diagnostiku MCMC, technický replication appendix | funkční kalibrovaný běh modelu        |
| **Osoba 4 — Eurozóna, výsledky a integrace** | kontrolu dat ČR i EA, klon odhadu pro EA, srovnání posteriorů a IRF obou ekonomik, evropské modelové momenty a historickou dekompozici EA, koordinaci kompletace paperu a prezentace, finální ZIP | kontrola dat + srovnávací tabulky      |
|                                              |                                                                                                                                                           |                                       |

### Pravidla spolupráce

- Osoba 3 vytvoří jediný vzorový estimation soubor. Osoba 4 jej pro eurozónu pouze zkopíruje a změní datový soubor a výstupní složku. V praxi přes režim `final_ea` v `Dynare/run_estimation.m`: sdílená šablona zůstává s `cz_obs.csv`, runner přepíše `datafile` jen v dočasné pracovní kopii a ukládá do `results/EA/`; CZ režim `final` se pro EA nepoužívá.
- Osoba 2 dodá česká data dříve, než Osoba 4 začne s daty EA, aby bylo možné ověřit transformace na českém vzorku.
- Osoba 1 píše teorii paralelně od prvního dne; nečeká na výsledky odhadu.
- Každá osoba reviduje minimálně jednu sekci napsanou jinou osobou.
- Osoba 4 ve dnech 5–8, dokud čeká na estimation šablonu od Osoby 3, připraví skripty pro srovnání IRF (normalizace +25 bp) a tabulky momentů a otestuje je na kalibrovaných výsledcích. Tím se sníží zatížení v závěru projektu.
- Po dokončení českých dat Osoba 2 pomáhá Osobě 4 zkontrolovat transformaci EA a později přebírá české modelové momenty a českou historickou dekompozici.
- Osoba 3 dodává technické výpočty; jejich psanou interpretaci zajišťují Osoba 1 (robustnost/omezení) a Osoba 2 (české výsledky).

### Zástupy kritických rolí

| Kritická role | Zástupce | Kdy zástup přebírá práci |
|---|---|---|
| Dynare šablona a odhad | Osoba 4 | po dni 8 při klonování a spouštění EA odhadu |
| Integrace paperu a ZIP | Osoba 1 | finální kontrola a případné sestavení ZIP při výpadku Osoby 4 |
| Data a transformace | Osoba 4 pro ČR / Osoba 2 pro EA | vzájemná kontrola a převzetí společného skriptu |
| Teorie a rovnice | Osoba 3 jako revident | kontrola rovnic, jednotek a parametrů vůči `.mod` |

---

## 3. Harmonogram a kontrolní body

| Kontrolní bod            | Kritérium splnění                                                                        |
| ------------------------ | ---------------------------------------------------------------------------------------- |
| M0 — zmrazení rozhodnutí | všichni souhlasí s tímto dokumentem                                                      |
| M1 — audit modelu        | kalibrovaný model běží, eigenvalues/BK ověřeny, extrahované koeficienty pravidla uloženy |
| M2 — data                | CZ i EA raw + transformovaná data, grafy a datové momenty                                |
| M3 — odvození            | kompletní draft sekcí 2–3 včetně FOC                                                     |
| M4 — test odhadu ČR      | krátký testovací MCMC běh ČR proběhne bez chyby                                          |
| M5 — finální odhady      | finální CZ i EA odhad, posterior tabulky, diagnostika                                    |
| M6 — výsledky            | IRF porovnání (Osoba 4), české momenty a dekompozice (Osoba 2), evropské momenty a dekompozice (Osoba 4) |
| M7 — robustnost          | výpočty Osoba 3, psaní a interpretace Osoba 1; baseline $\theta=\varphi=0$, citlivost na fixní $\sigma$ |
| M8 — kompletní draft     | celý paper přečten jinou osobou, zapracované připomínky                                  |
| M9 — odevzdání           | ZIP podle seznamu v části 12                                                             |

Pokud data dorazí později než ve dni 4, posouvají se pouze body M2 a všechny následující datové kroky. Teorie, audit modelu a kalibrovaná simulace pokračují paralelně.

---
# Postup
## Krok 1 — Audit dodaného modelu (Osoba 3)

**Odpovídá:** Osoba 3, kontroluje Osoba 1.

1. Zapiš do `Dynare/AUDIT.md`:
   - zdrojové rovnice;
   - endogenní proměnné `x`, `i`, `pi`;
   - pomocné proměnné `interest`, `inflation`, `inflationq`, `outputgap`;
   - exogenní šoky `demand_`, `inflation_`, `interest_`.
2. Ověř rovnice hybridního modelu:

$$
x_t=\sigma\bigl(i_t-\pi_{t+1}\bigr)
+\theta x_{t-1}+(1-\theta)x_{t+1}+demand_t,
$$

$$
\pi_t=\lambda x_t+\varphi\pi_{t-1}
+(1-\varphi)\beta\pi_{t+1}+inflation_t.
$$

3. Z `NK_CGG99_results.mat` extrahuj všechny parametry, zejména koeficienty obecného pravidla. Ulož je do:
   - `Dynare/extracted_params.csv`
   - `Dynare/policy_params_extracted.m`
4. Minimálně musí být extrahovány a ověřeny tyto hodnoty:

| Parametr | Hodnota z výsledkového souboru |
|---|---:|
| `theta` | 0,44 |
| `phi` | 0,48 |
| `lambda` | 0,0244 |
| `sigma` | −6,25 |
| `beta` | 0,9913258984 |
| `cofintintb1` | 0,8103 |
| `cofintinf0` | 0,38780371 |
| `cofintout` | 0,96572616 |
| `cofintoutb1` | −0,8988 |
| ostatní `cofint*` | 0 |
| `std_r_` | 1 |
| `std_r_quart` | 0,25 |

5. Do auditního souboru uveď odvozené dlouhodobé reakce původního pravidla:

$$
\phi_\pi^{LR}=\frac{cofintinf0}{1-cofintintb1}\approx2{,}04,
\qquad
\phi_y^{LR}=\frac{cofintout+cofintoutb1}{1-cofintintb1}\approx0{,}35.
$$

Toto jsou pouze výchozí hodnoty pro priors, nikoli výsledky českého ani evropského odhadu.

### Kritérium M1

Kalibrovaná kopie modelu bez načítání chybějícího `policy_param.mat` doběhne do konce, Dynare hlásí stabilní řešení a je splněna Blanchardova–Kahnova podmínka: počet stabilních generalizovaných eigenvalues odpovídá počtu předem daných proměnných (`oo_.dr.sdim == M_.nspred`) a počet nestabilních odpovídá počtu dopředu hledících proměnných (`oo_.dr.edim == M_.nsfwrd`). Pro model s dopředu hledícími proměnnými není podmínkou, aby všechny eigenvalues byly uvnitř jednotkového kruhu.

---

## Krok 2 — Kalibrovaná simulace jako kontrola modelu (Osoba 3)

**Odpovídá:** Osoba 3.

1. Vytvoř kopii `CGG99_calibrated.mod`.
2. Nahraď načítání `policy_param.mat` explicitními hodnotami extrahovanými v kroku 1.
3. Ponech všechny původní rovnice beze změny.
4. Aktivuj `stoch_simul` a ulož:
   - eigenvalues a informaci o Blanchardově–Kahnově podmínce;
   - nepodmíněné směrodatné odchylky `x`, `inflationq`, `interest`;
   - IRF na jednotkový monetární, poptávkový a nabídkový šok.
5. Ověř jednotky:
   - `x`/`outputgap`: procentní odchylka HDP;
   - `pi`: čtvrtletní inflace v procentech;
   - `inflationq = 4*pi`: anualizovaná inflace v procentech;
   - `i`: čtvrtletní sazba v procentech;
   - `interest = 4*i`: anualizovaná sazba v procentech.
6. Výsledky ulož do `results/calibrated/` a pošli Osobě 1 jako podklad pro popis modelu.

Tento kalibrovaný běh není hlavním výsledkem projektu. Slouží jako technická kontrola před odhadem.

---

## Krok 3 — Teorie, odvození a log-linearizace (Osoba 1)

**Odpovídá:** Osoba 1.

Paper musí obsahovat:

1. ekonomickou motivaci tří rovnic:
   - IS křivka jako log-linearizovaná Eulerova podmínka domácnosti;
   - Phillipsova křivka z Calvo cenové rigidity;
   - Taylorovo pravidlo centrální banky.
2. odvození podmínek prvního řádu **alespoň pro domácnosti**:
   - maximalizační problém;
   - Eulerovu podmínku;
   - substituci práce;
   - přechod k IS rovnici.
3. odvození cenového rozhodování firem alespoň ve zkrácené, ale správné podobě:
   - problém firmy při Calvo předpokladu;
   - agregaci do novokeynesiánské Phillipsovy křivky.
4. vysvětlení hybridních členů $\theta$ a $\varphi$:
   - setrvačnost mezery výstupu;
   - částečný vliv minulé inflace/indexace;
   - odkaz na sekci 6 paperu Clarida–Galí–Gertler (1999), kde je hybridní rozšíření přímo použito.
5. tabulku proměnných:
   - hospodářský význam;
   - jednotky;
   - pozorovatelná datová řada pro každou proměnnou.
6. tabulku parametrů:
   - význam;
   - kalibrovaná nebo odhadovaná hodnota;
   - zdroj hodnoty.
7. výslovné uvedení zjednodušení:
   - uzavřená ekonomika;
   - bez kapitálu a investic;
   - bez mezd, nezaměstnanosti a finančního sektoru;
   - mezera výstupu není přímo pozorována.

Osoba 1 nesmí tvrdit, že hybridní členy jsou odvozeny stejným způsobem jako čistě dopředná baseline. Popíše je jako rozšíření použité autory modelu a v robustnostní části ukáže i baseline $\theta=\varphi=0$.

---

## Krok 4 — Data ČR a eurozóny (Osoba 2 a Osoba 4)

**Osoba 2:** Česká republika i eurozóna.  
**Osoba 4:** kontrola obou datových sad (`DECISIONS.md`, D10).

### 7.1 Surové řady

Pro každou ekonomiku dodat:

| Proměnná | ČR | Eurozóna |
|---|---|---|
| Reálný HDP | Eurostat, sezónně očištěný, stálé ceny | Eurostat, sezónně očištěný, stálé ceny, pevné složení EA12 |
| Cenový index | HICP, Eurostat (očištění X-13) | HICP, Eurostat (očištění X-13) |
| Krátká sazba | 3M PRIBOR, Eurostat, čtvrtletní průměr | 3M EURIBOR, Eurostat, čtvrtletní průměr |

Změna podle doporučení poradce, odsouhlasena týmem v prosinci 2026: všechny řady z Eurostatu, tříměsíční sazby místo repo sazby ČNB a MRO ECB (`DECISIONS.md`, D2 a D3).

Do `data_dictionary.md` každá osoba zapíše:

- přesný název řady;
- zdroj a kód řady, pokud existuje;
- jednotky;
- sezónní očištění;
- datum stažení / vintage;
- první a poslední dostupné období;
- případné úpravy.

### 7.2 Transformace — jednotný postup pro obě ekonomiky

Osoba 2 připraví jeden společný skript `transform_data.m` nebo `transform_data.py`, který používá stejný kód pro ČR i EA (Osoba 4 jej použije a zkontroluje na datech EA). Surová data se ukládají do `data_raw/` a transformované výstupy do `data_transformed/`.

1. **Mezera výstupu**
   - vezmi logaritmus sezónně očištěného reálného HDP;
   - aplikuj HP filtr s $\lambda=1600$ na celou dodanou surovou délku;
   - cyklickou složku vynásob 100.
2. **Inflace**
   - `inflace_ann = 400 * (log(HICP_t) - log(HICP_{t-1}))`, HICP předem sezónně očištěn X-13ARIMA-SEATS;
   - výsledek je v procentních bodech ročně.
3. **Úroková sazba**
   - převeď měsíční sazby na čtvrtletní průměr;
   - ponech v procentních bodech ročně.
4. **Ořez na základní vzorek**
   - vyber 2001Q1–2012Q4.
5. **Centrování**

$$
obs_t = transformed_t-\overline{transformed}_{2001Q1-2012Q4}
$$

Centrování se provede pro všechny tři proměnné a pro každou ekonomiku zvlášť nad jejím základním vzorkem. Průměry před centrováním se uloží do tabulky steady-state/kalibrace.

6. Výstupní CSV musí obsahovat:

```text
date, outputgap, inflationq, interest
```

7. Kontrola dat:
   - žádná chybějící čtvrtletí;
   - žádná duplicitní data;
   - žádné nulové nebo záporné hodnoty HDP/HICP před logaritmem;
   - sazby nejsou v desetinném tvaru, pokud zdroj uvádí procenta.

### 7.3 Grafy a datové momenty

Každá osoba vytvoří:

- graf transformovaných řad za základní vzorek;
- tabulku průměrů před centrováním;
- směrodatnou odchylku;
- autokorelaci lag 1;
- korelace outputgap–inflationq, outputgap–interest, inflationq–interest.

Datové momenty se použijí později pro srovnání s modelem.

### Kritérium M2

Obě transformované datové sady procházejí kontrolami a Osoba 3 je bez ruční úpravy načte do Dynare.

---

## Krok 5 — Estimation-ready Dynare soubor (Osoba 3)

**Odpovídá:** Osoba 3.  
**Kontroluje:** Osoba 4 před kopírováním pro EA.

1. Vytvoř `CGG99_estimation.mod` z kalibrované kopie.
2. Rovnice IS a hybridní Phillipsovy křivky **neměň**.
3. Fixně kalibruj:

| Parametr | Hodnota |
|---|---:|
| `beta` | 0,9913258984 |
| `theta` | 0,44 |
| `phi` | 0,48 |

4. Pro odhad přeparametrizuj pouze obecné MacroMod pravidlo do odhadnutelného Taylorova pravidla. Toto je technická změna specifikace pravidla pro odhad a musí být v paperu výslovně popsána:

$$
interest_t=
\rho_r interest_{t-1}
+(1-\rho_r)\bigl(
\phi_\pi inflationq_t+\phi_y outputgap_t
\bigr)+\varepsilon^m_t.
$$

5. V IS rovnici používej parametr `sigma_e > 0` ve tvaru $-\sigma_e(i_t-\pi_{t+1})$, aby hodnota 6,25 odpovídala původnímu `sigma = -6.25`. Ekvivalenci uveď v paperu.
6. Přidej pozorované proměnné:

```dynare
varobs outputgap inflationq interest;
```

7. Přidej priors a odhadované parametry podle tabulky v části 9.
8. Osoba 3 nejprve otestuje krátký MCMC běh pouze pro ČR.

---

## Krok 6 — Odhad modelu na datech ČR a EA (Osoba 3 a Osoba 4)

**Osoba 3:** ČR.  
**Osoba 4:** EA podle stejné šablony.

### Odhadované parametry a priors

| Parametr | Význam | Distribuce | Průměr prioru | SD prioru | Meze (dolní podpora / horní referenční hodnota) |
|---|---|---|---:|---:|---:|
| `lambda` | sklon Phillipsovy křivky | gamma | 0,0244 | 0,012 | [0,001; 0,12] |
| `sigma_e` | citlivost IS na reálnou sazbu | gamma | 6,25 | 3,00 | [0,1; 20] |
| `rho_r` | vyhlazování úrokové sazby | beta | 0,81 | 0,05 | [0,30; 0,98] |
| `phi_pi` | dlouhodobá reakce na inflaci | gamma | 2,00 | 0,60 | [0,05; 5,00] |
| `phi_y` | dlouhodobá reakce na mezeru výstupu | gamma | 0,50 | 0,35 | [0; 3,00] |
| `sd_demand` | SD poptávkového šoku | inverse gamma | 0,63 | 0,30 | [0,01; 3,00] |
| `sd_supply` | SD nabídkového šoku | inverse gamma | 0,40 | 0,20 | [0,01; 2,00] |
| `sd_monetary` | SD monetárního šoku, anualizovaný | inverse gamma | 0,40 | 0,20 | [0,01; 2,00] |

Poznámky:

- `phi_pi` se záměrně neomezuje zdola jedničkou, aby bylo možné testovat Taylorův princip, nikoli ho předem vynucovat.
- Stejná priors se použijí pro ČR i EA. Tím se zajistí srovnatelnost.
- Podle schválené specifikace D13 jsou u gamma/inv-gamma priors hodnoty v posledním sloupci dolní mezi nosiče (`p3`) a horní referenční hodnotou; pravý ocas zůstává volný. U beta je celý interval `[0.30; 0.98]` skutečnou podporou rozdělení. Střední hodnoty a SD zůstávají podle tabulky.
- Zdůvodnění priors: hodnoty MacroModu/CGG99, odvozená dlouhodobá reakce původního pravidla a standardní literatura ke třírovnicovému NK modelu.

### Nastavení odhadu

1. Optimization: `mode_compute = 4` nebo ověřená ekvivalentní metoda v použité verzi Dynare.
2. MCMC:
   - `mh_replic = 20000`;
   - `mh_nblocks = 2`;
   - `mh_drop = 0,2`;
   - zaznamenat míru přijetí.

**Finální nastavení M5 odhadu ČR (`DECISIONS.md`, D14):**
- `mode_compute = 6` (`gmhmaxlik`);
- `MCMC_jumping_covariance = 'hessian'`;
- `mh_replic = 20000`, `mh_nblocks = 2`, `mh_drop = 0,2`;
- šablona `Dynare/CGG99_estimation.mod` (kopie v `results/CZ/`);
- priors a rovnice podle této části; použity jsou schválené zobecněné priory podle D13.

EA odhad (Osoba 4) startuje ze stejné šablony a stejného nastavení D14 jako M5 ČR (včetně `mode_compute=6` a `hessian`); liší se jen datový soubor (`ea_obs.csv`) a výstupní složka (`results/EA/`), řešené režimem `final_ea` runneru. Sdílená šablona se pro EA nemění.

3. Pro každou ekonomiku uložit:
   - log optimization;
   - posteriorní průměr, medián, SD a 90% interval;
   - prior vs. posterior grafy;
   - trace/control grafy MCMC;
   - Gewekeho diagnostiku;
   - poznámku, že Dynare kódy `info(1)` jednotlivých návrhů neukládá, proto se podíl zamítnutí podle důvodu neuvádí (viz AUDIT).
   - Archivovaný grafický výstup `mode_check` není povinným artefaktem M5. Pokud je `mode_check` proveden, slouží jako doplňková interní kontrola; povinné jsou výše uvedené výstupy a diagnostiky.
4. V paperu porovnat posteriorní intervaly ČR a EA. Rozdíl bodových odhadů bez překryvu intervalů neinterpretovat jako statisticky významný.

### Předem dohodnuté fallbacky

Nesmí se improvizovat až po špatném výsledku:

1. Pokud MCMC opakovaně nekonverguje, fixuj `sigma_e = 6.25` a odhadni zbývajících 7 parametrů.
2. Pokud ani poté nekonverguje, fixuj i `lambda = 0.0244`.
3. Každý fallback musí být v paperu uveden: důvod, změna a vliv na hlavní závěry.

### Kritérium M5

Oba odhady doběhnou se stejnou specifikací, stejnými priors a uloženými diagnostikami.

---

## Krok 7 — Srovnání reakcí na šoky (Osoba 4)

**Odpovídá:** Osoba 4, kontroluje Osoba 3.

Pro každou ekonomiku nastav posteriorní průměry a spusť IRF.

### Normalizace šoků

1. **Monetární šok:** škáluj jednotkovou IRF tak, aby počáteční reakce anualizované sazby byla **+25 bazických bodů**. Stejná normalizace pro ČR i EA. Před škálováním ověř `interest(1) > 0` pro jednotkový odhadovaný IRF; není-li splněno, škáluj exogenní monetární šok na +0.25 místo dělení zápornou reakcí sazby. Kalibrovanou a nohybrid IRF touto normalizací neškáluj (u nich je reakce sazby v t=1 záporná endogenní reakcí pravidla, viz AUDIT 6.3).
2. **Poptávkový šok:** jeden posteriorní směrodatný šok dané ekonomiky.
3. **Nabídkový šok:** jeden posteriorní směrodatný šok dané ekonomiky.

Do popisku grafu vždy uveď velikost šoku a jednotky.

### Grafy

Jeden společný obrázek:

- řádky: monetární, poptávkový, nabídkový šok;
- sloupce: mezera výstupu, inflace, úroková sazba;
- ČR a EA v každém panelu odlišnou barvou/čarou.

### Interpretace — povinné body

U každého šoku odpověz:

1. Jaký je znaménko a velikost dopadu na mezeru výstupu?
2. Jak rychle a jak silně reaguje inflace?
3. Reaguje sazba nadproporcionálně na inflaci?
4. Je IRF monotónní, nebo hump-shaped?
5. Která ekonomika má silnější/slabší transmisní mechanismus?
6. Je rozdíl spojen s `lambda`, `sigma_e`, nebo s pravidlem politiky?

---

## Krok 8 — Momenty, historická dekompozice a robustnost (Osoby 1, 2, 3 a 4)

### 11.1 Datové vs. modelové momenty

**Odpovídá:** Osoba 4 za společnou tabulku obou ekonomik. České datové i modelové momenty počítá Osoba 2, evropské Osoba 4. Posteriorní průměry ČR předává Osoba 3.

Tabulka pro každou ekonomiku:

| Moment | Data | Model — posteriorní průměr |
|---|---:|---:|
| SD outputgap |  |  |
| SD inflationq |  |  |
| SD interest |  |  |
| Autokorelace outputgap lag 1 |  |  |
| Autokorelace inflationq lag 1 |  |  |
| Autokorelace interest lag 1 |  |  |
| Corr(outputgap, inflationq) |  |  |
| Corr(outputgap, interest) |  |  |
| Corr(inflationq, interest) |  |  |

Modelové momenty se počítají z nepodmíněné simulace při posteriorních průměrech. Počet replikací a seed se zapíše do replication README. Osoba 2 počítá české modelové momenty z posterioru dodaného Osobou 3, Osoba 4 evropské; Osoba 4 je spojí do jedné srovnávací tabulky.

### 11.2 Historická dekompozice

**Rozdělení práce:** českou dekompozici v Dynare spouští Osoba 3, grafy a interpretaci zpracovává Osoba 2. Evropskou dekompozici spouští i interpretuje Osoba 4. Společné závěry ze srovnání obou ekonomik píše Osoba 4 ve spolupráci s Osobou 1.

Po odhadu spusť v Dynare historickou šokovou dekompozici pro:

- `outputgap`;
- `inflationq`.

Pokud Dynare dekompozici pomocných proměnných neumožní, dekomponuj `x` a `pi` a přepočti inflaci: `inflationq = 4*pi`.

Interpretuj zejména:

- krizi 2008–2009;
- období návratu inflace po krizi;
- hlavní příspěvky monetárního, poptávkového a nabídkového šoku.

Pokud historická dekompozice selže, použij jako náhradu tabulku variance decomposition a tuto skutečnost uveď v paperu.

### 11.3 Robustnost

**Rozdělení práce:** výpočty provádí Osoba 3, psaní a interpretaci zajišťuje Osoba 1. Osoba 4 kontroluje shodu čísel s tabulkami a zapracovává text do finální struktury paperu.

Povinné jsou pouze dvě levné varianty:

1. **Baseline bez hybridních členů** — kalibrovaná simulace s $\theta=\varphi=0$. Porovnej IRF a momenty s hybridní verzí.
2. **Fixní $\sigma_e=6{,}25$** — pokud je potřeba jako fallback z části 9, nebo jako citlivostní odhad. Porovnej zejména `phi_pi`, `lambda` a vrchol IRF.

---

## Krok 9 — Paper, prezentace a odevzdání (všichni; koordinace a ZIP: Osoba 4)

### 12.1 Struktura paperu

Použij kopii školní šablony `sablona/sablona.tex`.

1. Titulní strana, abstrakt 150–200 slov, klíčová slova, JEL kódy.
2. Úvod a výzkumná otázka.
3. Model a hybridní rozšíření.
4. Odvození FOC a log-linearizace.
5. Data ČR a eurozóny.
6. Kalibrace, priors a odhad.
7. Výsledky:
   - posteriorní tabulka ČR vs. EA;
   - srovnání IRF;
   - momenty;
   - historická dekompozice.
8. Robustnost a omezení.
9. Závěr.
10. Reference: povinně Clarida–Galí–Gertler (1999) a použité datové zdroje.
11. Příloha: extrahované parametry pravidla, priors, diagnostika a seznam souborů.

### 12.2 Rozdělení psaní

| Část paperu | Autor | Revident |
|---|---|---|
| Abstrakt a úvod | Osoba 1 + Osoba 4 | Osoba 2 |
| Model a odvození | Osoba 1 | Osoba 3 |
| Data ČR a EA | Osoba 2 | Osoba 4 |
| Odhad EA | Osoba 4 | Osoba 3 |
| Odhad ČR a diagnostika | Osoba 3 | Osoba 1 |
| Srovnání IRF a momentů | Osoba 4 | Osoba 2 |
| České modelové momenty a historická dekompozice | Osoba 2 | Osoba 4 |
| Robustnost a omezení | Osoba 1 | Osoba 3 + Osoba 4 |
| Finální jazyková a věcná kontrola | Osoba 1 | Osoba 4 |
| Závěr | Osoba 1 | všichni |

### 12.3 Prezentace max. 15 minut

| Blok | Čas | Přednáší |
|---|---:|---|
| Otázka a model | 3 min | Osoba 1 |
| Data ČR a EA | 3 min | Osoba 2 |
| Odhad a diagnostika | 3 min | Osoba 3 |
| Srovnání IRF, momenty a závěr | 4 min | Osoba 4 |
| rezerva | 2 min | všichni |

Připravit odpovědi na otázky:

1. Proč hybridní verze a ne čistý baseline?
2. Proč jsou $\theta$ a $\varphi$ fixní?
3. Proč stejné priors pro ČR a EA?
4. Jak jsou definovány jednotky proměnných?
5. Proč končí vzorek rokem 2012?
6. Proč jsou použity tříměsíční sazby PRIBOR a EURIBOR, a ne sazby centrálních bank?
7. Jak poznáte Taylorův princip v odhadu?
8. Co když se posteriorn​í intervaly ČR a EA překrývají?
9. Proč model neobsahuje kurz a kapitál?
10. Jak se rekonstruovaly koeficienty z `NK_CGG99_results.mat`?

Osoba 1 připraví draft banky dotazů pro kolegy podle jejich odevzdaných paperů (zadání požaduje připravit si i dotazy pro kolegy). Každý další člen týmu do M8 doplní minimálně dva vlastní dotazy ke konkrétním paperům.

### 12.4 Finální ZIP

Podle zadání odevzdat nejpozději **60 hodin před termínem zkoušky**:

```text
paper.pdf
paper.tex (+ všechny obrázky/zdroje potřebné k překladu)
Clarida.pdf
README_REPLICATION.md
Dynare/
  NK_CGG99.mod                 (originál)
  CGG99_calibrated.mod
  CGG99_estimation.mod
  policy_params_extracted.m
  AUDIT.md
  extracted_params.csv
  run_*.m
data_raw/
data_transformed/
  transform_data.m / .py
results/
  calibrated/
  CZ/
  EA/
  figures (PDF)
  tables
presentation.pdf / .pptx
```

Před zabalením:

- spustit replication skripty z čisté kopie složky;
- zkontrolovat, že paper odkazuje na správné verze grafů a tabulek;
- odstranit dočasné Dynare výstupní složky, pokud nejsou potřeba;
- zkontrolovat názvy souborů a přítomnost `Clarida.pdf`.

---
# Kontrola
## 13. Matice splnění zadání

| Požadavek zadání | Kde bude splněn |
|---|---|
| 1. Popis modelu a rovnic | sekce 3 paperu, Osoba 1 |
| 2. Odvození FOC alespoň pro jeden sektor | sekce 4, Osoba 1 |
| 3. Log-linearizovaná forma v Dynare | sekce 3 + `CGG99_estimation.mod` |
| 4. Interpretace proměnných a parametrů | tabulky v sekci 3 a 6 |
| 5. Simulace a reakce na šoky | kalibrovaná simulace + IRF v sekci 7 |
| 6. Data, transformace a grafy | sekce 5, Osoby 2 a 4 |
| 7. Datové vs. simulované momenty, alternativní nastavení | tabulka momentů + robustnost $\theta=\varphi=0$ |
| 8. Odhad, priors a diagnostika | sekce 6, Osoby 3 a 4 |
| 9. Interpretace odhadů, IRF a historické dekompozice | sekce 7 |
| 10. Momenty na základě posteriorních průměrů | tabulka v části 11.1 |
| 11. Robustnost | část 11.3 |

---

## 14. Hlavní rizika a předem dohodnuté řešení

| Riziko | Prevence / fallback |
|---|---|
| Chybí `policy_param.mat` | koeficienty extrahovat z `NK_CGG99_results.mat`, jak stanoví část 4 |
| Dynare neběží v lokálním prostředí | ověřit prostředí v M1; použít MATLAB/Dynare nebo Octave/Dynare podle dostupnosti; verze zapsat do README |
| MCMC nekonverguje | předem dohodnutý fallback v části 9: fixovat `sigma_e`, potom i `lambda` |
| Indeterminacy při některých draws | meze podle schválené specifikace priorů v části 9 (D13); podíl zamítnutí podle důvodu se neuvádí, protože Dynare kódy `info(1)` jednotlivých návrhů neukládá (viz AUDIT) |
| Riziková prémie v 3M sazbách (2008-2009) | uvést v omezeních; momenty se sazbami centrálních bank jsou v `results/data/robustness_moments.csv` |
| Slabá identifikace | stejné priors pro obě ekonomiky; interpretovat intervaly, ne pouze body |
| Nedostatek času | povinné jádro jsou části 4–8 a 11.1; historická dekompozice je až po nich |
| Přetížení Osoby 4 nebo výpadek klíčové osoby | zástupci kritických rolí podle části 2; české momenty/dekompozici přebírá Osoba 2, robustnost píše Osoba 1, integraci a ZIP zástupně zajišťuje Osoba 1 podle pokynů Osoby 4 |

---

## 15. Kontrolní seznam pro každého člena

Před interní uzávěrkou draftu každý člen potvrdí:

- [ ] moje soubory jsou v dohodnutých složkách;
- [ ] moje grafy/tabuky odpovídají aktuálním datům a skriptům;
- [ ] v paperu nejsou žádné hodnoty opsané z jiné verze výpočtu;
- [ ] všechny předpoklady jsou uvedeny v `DECISIONS.md`;
- [ ] rozumím rovnicím, jednotkám a priors, na kterých se podílím;
- [ ] dokážu odpovědět na otázky k mojí části při obhajobě.
