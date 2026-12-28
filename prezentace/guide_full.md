---
title: Guide pro Osobu 3 — Dynare, audit a odhad ČR (NK_CGG99)
aliases:
  - Guide pro Osobu 3
  - Dynare odhad ČR krok za krokem
tags:
  - dsge
  - dynare
  - NK_CGG99
  - odhad
  - osoba-3
status: aktivní
zdroje:
  - "[[PLAN]]"
  - "[[guide]]"
  - "[[prez.pptx]]"
  - "[[smaz]]"
---

# Guide pro Osobu 3 — Dynare, audit a odhad ČR

> [!abstract] Kdo je Osoba 3 a co je jejím výstupem
> Osoba 3 je **technický vlastník Dynare implementace a českého odhadu**: audit dodaného modelu, rekonstrukce parametrů pravidla, kalibrovaný běh, jediná estimation-ready šablona pro ČR i eurozónu, finální odhad ČR včetně diagnostiky MCMC, česká historická dekompozice po odhadu, technické výpočty robustnosti a technický replication appendix.
> Interpretaci českých výsledků píše Osoba 2, text robustnosti a omezení Osoba 1, srovnání s eurozónou Osoba 4 — Osoba 3 dodává ověřitelná čísla, soubory a důvody technických rozhodnutí. Zadání a milníky: [[PLAN]] (oddíly 2, 3 a kroky 1, 2, 5, 6, 8, 9).

## Rychlý start pro Osobu 3 (10 kroků)

1. Ověř prostředí (preferovaně Octave + Dynare 6.0, viz kap. 9) a zaznamenej verze.
2. Audituj dodaný `.mod`, extrahuj parametry z `NK_CGG99_results.mat` (kap. 10).
3. Vytvoř kalibrovanou kopii bez chybějícího `policy_param.mat`; nastav SD monetárního šoku (kap. 11).
4. Spusť kalibraci, proveď `check;` a ověř jedinečné stabilní řešení podle Blanchardovy–Kahnovy podmínky (kap. 6 a 11).
5. Vytvoř jedinou estimation-ready šablonu (kap. 12) a nech ji zkontrolovat Osobou 4.
6. Převezmi centrovaná data ČR od Osoby 2; nic v nich ručně neměň (kap. 14.1).
7. Spusť krátký testovací MCMC běh ČR (kap. 14.2).
8. Spusť finální odhad ČR a ulož kompletní diagnostiku (kap. 14.3); předem vyřeš volbu Geweke vs. Brooks–Gelman (kap. 13).
9. Předej posterior Osobám 1, 2 a 4; spusť českou historickou dekompozici pro Osobu 2 (kap. 15).
10. Spočítej robustnostní varianty a napiš technickou část paperu + replication appendix (kap. 16–17).

---

# Část I — Jak celý model funguje

## 1. Jedna věta na úvod

Model `NK_CGG99` je **třírovnicový hybridní novokeynesiánský model**: mezera výstupu (`x`) reaguje na reálnou úrokovou sazbu a očekávání, inflace (`π`) reaguje na mezeru výstupu a vlastní minulost/očekávání, a centrální banka nastavuje krátkou sazbu (`i`) Taylorovým pravidlem podle inflace a mezery výstupu. Všechno se odehrává v odchylkách od rovnováhy, v procentních bodech, ve čtvrtletní frekvenci. Zdroj: Clarida–Galí–Gertler (1999), hybridní rozšíření v oddíle 6 článku; implementace `NK_CGG99/NK_CGG99.mod`.

## 2. Proměnné a jednotky

| V modelu | Definice v `.mod` | Jednotky | Pozorovatelná řada pro odhad |
|---|---|---|---|
| `x` | `outputgap = x` | % odchylka HDP od trendu | HP-cyklus logu reálného HDP × 100 |
| `π` (`pi`) | čtvrtletní inflace | % za čtvrtletí | — (přímo se neodhazuje) |
| `inflationq` | `inflationq = 4·pi` | % ročně | `400·Δlog(CPI)` (ČR) / `400·Δlog(HICP)` (EA) |
| `i` | čtvrtletní sazba | % za čtvrtletí | — |
| `interest` | `interest = 4·i` | % ročně | čtvrtletní průměr repo sazby ČNB / MRO ECB |
| `inflation` | `π_t+π_{t−1}+π_{t−2}+π_{t−3}` | % za 4 čtvrtletí | pomocná proměnná, **ne** pro `varobs` |

> [!warning] Anualizace je v modelu zabudovaná
> Pozorovatelné řady pro odhad jsou `outputgap`, `inflationq` a `interest`. Když v Dynare uvidíš `oo_.irfs` pro `pi` nebo `i`, jsou to čtvrtletní jednotky — pro srovnání s daty a pro IRF v paperu se násobí čtyřmi. Nejčastější chyba: porovnat čtvrtletní `pi` s anualizovanou datovou inflací.

## 3. Tři rovnice modelu

### 3.1 IS křivka — poptávka domácností

$$
x_t = \sigma\,(i_t-\pi_{t+1}) + \theta\,x_{t-1} + (1-\theta)\,x_{t+1} + demand_t
$$

- Vzniká z Eulerovy podmínky domácnosti po log-linearizaci: domácnost přesouvá spotřebu mezi obdobím podle reálné sazby `i_t − π_{t+1}`.
- `σ < 0` v původní parametrizaci (`sigma = −6,25`): vyšší reálná sazba snižuje současnou mezeru výstupu. V odhadu se používá kladné `sigma_e` se znaménkem minus: `−sigma_e·(i_t − π_{t+1})`, hodnota 6,25 je táž.
- Hybridní členy: `θ·x_{t−1}` (setrvačnost) a `(1−θ)·x_{t+1}` (očekávání budoucí mezery). Baseline bez hybridu má `θ = 0`.
- `demand_t` je poptávkový šok — posouvá IS křivku, výstup i inflaci rostou.

### 3.2 Phillipsova křivka — ceny firem (Calvo)

$$
\pi_t = \lambda\,x_t + \varphi\,\pi_{t-1} + (1-\varphi)\,\beta\,\pi_{t+1} + inflation_t
$$

- Firmy, které mohou přecenit, nastavují cenu dopředně podle očekávaných budoucích mezních nákladů; agregace přes Calvo pravděpodobnost přecenění dává tuto rovnici.
- `λ` je sklon: čím rigidnější ceny, tím menší `λ` a tím slabší reakce inflace na mezeru výstupu.
- Hybridní člen `φ·π_{t−1}` = indexace části cen k minulé inflaci; baseline má `φ = 0`.
- `inflation_t` je nabídkový (cost-push) šok — inflace roste i bez růstu mezery výstupu; vzniká trade-off pro centrální banku.

### 3.3 Měnové pravidlo — centrální banka

V dodaném souboru je pravidlo napsané jako **obecné MacroMod pravidlo** s koeficienty `cofint*` pro `interest`, `inflationq` a `outputgap` v několika časových obdobích. Nenulové jsou jen čtyři koeficienty (viz kap. 4):

```
interest = 0,8103·interest(t−1) + 0,3878·inflationq + 0,9657·outputgap − 0,8988·outputgap(t−1) + šok
```

Pro odhad se toto obecné pravidlo přeparametrizuje do čitelného Taylorova pravidla (kap. 11):

$$
interest_t = \rho_r\,interest_{t-1} + (1-\rho_r)\bigl(\phi_\pi\,inflationq_t + \phi_y\,outputgap_t\bigr) + \varepsilon^m_t
$$

- `rho_r` = vyhlazování sazby (setrvačnost), `phi_pi` = **dlouhodobá** reakce na inflaci, `phi_y` = dlouhodobá reakce na mezeru výstupu, `eps^m` = monetární šok.

## 4. Parametry a jejich význam

| Parametr | Hodnota v dodaném modelu | Význam |
|---|---:|---|
| `theta` | 0,44 | váha minulé mezery výstupu v IS (setrvačnost) |
| `phi` | 0,48 | váha minulé inflace v Phillipsově křivce (indexace) |
| `lambda` | 0,0244 | sklon Phillipsovy křivky (cenová rigidita) |
| `sigma` | −6,25 | citlivost IS na reálnou sazbu (v odhadu `sigma_e = 6,25` s minusem) |
| `beta` | 0,9913258984 | diskontní faktor domácností |
| `cofintintb1` | 0,8103 | setrvačnost sazby v původním pravidlu |
| `cofintinf0` | 0,38780371 | krátkodobá reakce původního pravidla na inflaci |
| `cofintout` / `cofintoutb1` | 0,96572616 / −0,8988 | reakce na mezeru a její minulou hodnotu |

Odvozené dlouhodobé reakce **původního** pravidla (jen auditní / priorová východiska, nejsou to odhady ČR ani EA):

$$
\phi_\pi^{LR}=\frac{0{,}3878}{1-0{,}8103}\approx 2{,}04,
\qquad
\phi_y^{LR}=\frac{0{,}9657-0{,}8988}{1-0{,}8103}\approx 0{,}35
$$

## 5. Šoky a transmisní mechanismus

Exogenní šoky v `.mod`: `demand_` (poptávka), `inflation_` (nabídka), `interest_` (monetární). V původním bloku `shocks;` jsou nastaveny SD jen pro poptávkový (0,63) a nabídkový (0,40) šok; `interest_` má nulovou kovarianci, takže bez doplnění SD se monetární IRF nevygeneruje. Parametr `std_r_ = 1` není SD šoku, ale koeficient před `interest_` v anualizované rovnici sazby; `std_r_quart = 0,25` v rovnici vůbec použitý není (odpovídá jen převodu anualizovaného šoku 1,0 na čtvrtletní sazbu `i`). SD monetárního šoku proto musíš v kalibrované kopii explicitně nastavit ty (kap. 11, krok 3).

Očekávaný znaménkový vzorec (teorie modelu — skutečné velikosti přinese až odhad):

| Šok | Mezera výstupu `x` | Inflace `π` | Sazba `i` | Mechanismus |
|---|---|---|---|---|
| Monetární zpřísnění (+) | ↓ | ↓ | ↑ | vyšší reálná sazba → nižší poptávka → tlak na ceny dolů |
| Poptávkový (+) | ↑ | ↑ | ↑ | vyšší poptávka → vyšší mezní náklady → inflace; CB reaguje sazbou nahoru |
| Nabídkový (+) | ↓ (typicky) | ↑ | ↑ | cost-push inflace; CB zpřísňuje, output gap klesá (trade-off) |

Hybridní členy mění **tvar** reakcí: reakce jsou setrvačnější, často hump-shaped (vrchol po několika čtvrtletích), protože do rozhodování vstupuje minulost (`θ`, `φ`) i očekávání budoucnosti.

## 6. Taylorův princip a stabilita

- **Taylorův princip:** dlouhodobá reakce sazby na inflaci `phi_pi` má být větší než 1 (sazba reaguje na inflaci silněji než jedna ku jedné). V jednoduchých modelech je to hlavní podmínka determinace, v hybridním modelu se smoothingem ale sama o sobě není univerzálně dostačující — formální determinaci vždy ověřuje Blanchard–Kahnova podmínka pro celý parametrický draw.
- V odhadu se `phi_pi` **záměrně neomezuje zdola jedničkou** (dolní mez prioru 0,05), aby byl princip testem výsledku, ne předpokladem.
- **Blanchard–Kahnova podmínka:** počet eigenvalues matice přechodu **mimo** jednotkový kruh musí odpovídat počtu dopředných (forward-looking) proměnných modelu; pak existuje jedinečné stabilní řešení. Neplatí tedy „všechny eigenvalues uvnitř jednotkového kruhu“ — eigenvalues předurčených proměnných mají být uvnitř, u dopředných naopak jeden kořen na proměnnou venku. Prakticky: spusť v Dynare příkaz `check;` a ověř, že Dynare hlásí jedinečné stabilní řešení. V Bayesianově odhadu se draws, které determinaci porušují, zamítají — jejich podíl se ukládá do diagnostiky.

## 7. Co model záměrně neobsahuje

Uzavřená ekonomika; bez kapitálu a investic; bez mezd, nezaměstnanosti a finančního sektoru; bez kurzu a otevřené ekonomiky; bez režimu nulové dolní meze (model je lineární). Mezera výstupu není pozorována přímo — je to HP-cyklus HDP. Tato omezení patří do paperu (Osoba 1) a nejsou důvodem měnit strukturu modelu.

---

# Část II — Úkoly Osoby 3 krok za krokem

## 8. Přehled: úkoly, výstupy, milníky

| # | Úkol | Výstup (soubor) | Předat komu | Milník |
|---|---|---|---|---|
| 1 | Audit `.mod` + extrakce parametrů pravidla | `Dynare/AUDIT.md`, `Dynare/extracted_params.csv`, `Dynare/policy_params_extracted.m` | Osoba 1 (kontrola), Osoba 4 | M1 |
| 2 | Kalibrovaná kopie bez chybějícího `.mat`, kontrola stability | `Dynare/CGG99_calibrated.mod`, `results/calibrated/` (eigenvalues, SD, IRF) | Osoba 1 (podklad popisu modelu) | M1 |
| 3 | Estimation-ready kopie (Taylorovo pravidlo, priors, `varobs`) | `Dynare/CGG99_estimation.mod` | Osoba 4 (kontrola před klonem pro EA) | před M4 |
| 4 | Krátký testovací běh ČR | log + potvrzení, že Osoba 2 data načte bez ruční úpravy | Osobě 2 a 4 | M4 |
| 5 | Finální odhad ČR + diagnostika MCMC | `results/CZ/` (logy, posteriorní tabulka, grafy, diagnostika) | Osoba 2 (posteriorní průměry), Osoba 4 (srovnání), Osoba 1 (interpretace) | M5 |
| 6 | Česká historická šoková dekompozice | surová data dekompozice pro `outputgap`, `inflationq` | Osoba 2 (grafy a interpretace) | M6 |
| 7 | Technické výpočty robustnosti | `results/` srovnání baseline θ=φ=0 a fixního σₑ | Osoba 1 (text), Osoba 4 (kontrola čísel) | M7 |
| 8 | Odhad ČR a diagnostika do paperu; technický replication appendix | sekce paperu (autor Osoba 3, revident Osoba 1), `README_REPLICATION.md` část | Osoba 4 (integrace/ZIP), Osoba 1 (závěr) | M8–M9 |

## 9. Příprava prostředí a složek

1. **Ověř prostředí jako první krok (riziko projektu).** Zjisti a zapiš do `README_REPLICATION.md`: MATLAB nebo Octave, verzi Dynare, verzi MATLAB/Octave. Bez toho nelze replikaci později zopakovat. Preferovaná reprodukovatelná cesta na tomto stroji je **Octave + Dynare 6.0** (`dynare_version` v Octave vrací 6.0); MATLAB je tu nainstalovaný, ale při psaní tohoto guide neměl dostupnou licenci — ber ho jako volitelný, pokud ho tým na jiném stroji skutečně použije, a skutečně použité prostředí vždy zapiš.
2. **Vytvoř cílovou strukturu** (přejímka z finálního ZIP; zakládat průběžně):

```text
Dynare/
  NK_CGG99.mod                  (originál — NIKDY needitovat)
  CGG99_calibrated.mod
  CGG99_estimation.mod
  policy_params_extracted.m
  AUDIT.md
  extracted_params.csv
  run_*.m                       (spouštěcí skripty calibrated / CZ / EA / robustnost)
data_transformed/               (vstup od Osoby 2 / 4 — jen číst)
results/
  calibrated/  CZ/  EA/  figures/  tables/
```

3. **Pracuj vždy na kopiích.** Originál `NK_CGG99.mod` zůstává beze změny; každá úprava jde do kopie s novým názvem, aby rozdíl šel ukázat (audit).
4. **Jediná estimation šablona.** `CGG99_estimation.mod` vytvoříš ty; Osoba 4 pro eurozónu **pouze** zkopíruje soubor a změní datový soubor a výstupní složku. Jakoukoli změnu specifikace po předání šablony musíš udělat v jednom souboru a znovu předat oběma zemím.
5. **Manifest běhů.** Pro každý běh si veď jeden řádek: název `run_*.m`, použitý `.mod`, datový soubor, seed (pokud relevantní), výstupní složka, datum a verze Dynare. Bez manifestu se po týdnu nepozná, které číslo patří ke kterému běhu. Doporučené názvy: `run_calibrated.m`, `run_CZ_test.m`, `run_CZ_final.m`, `run_CZ_histdecomp.m`, `run_robust_baseline.m`.

## 10. Krok A1 — Audit dodaného modelu (M1, kontrola Osobou 1)

**Cíl:** vědět přesně, co dodaný soubor obsahuje, a nahradit chybějící vstup (`policy_param.mat`) ověřenými čísly.

1. Zapiš do `Dynare/AUDIT.md`:
   - zdrojové rovnice a jejich umístění v souboru (`model(linear)`, řádky rovnic IS a Phillipsovy křivky);
   - endogenní proměnné `x`, `i`, `pi` a pomocné proměnné `interest`, `inflation`, `inflationq`, `outputgap`;
   - exogenní šoky `demand_`, `inflation_`, `interest_`;
   - všechny parametry a jejich hodnoty;
   - vztahy mezi proměnnými (anualizace ×4, `outputgap = x`).
2. Ověř rovnice hybridního modelu proti kap. 3 tohoto guide (doslovný přepis z `.mod`).
3. **Extrakce parametrů z `NK_CGG99_results.mat`.** V MATLABu (cestu k souboru uprav podle umístění):

```matlab
S = load('NK_CGG99/NK_CGG99_results.mat');
M = S.M_;
names = strtrim(cellstr(M.param_names));
vals  = M.params(:);
tab = table(names, vals, 'VariableNames', {'parameter','value'});
writetable(tab, 'Dynare/extracted_params.csv');
```

4. Vygeneruj `Dynare/policy_params_extracted.m` — přiřazení pro každý parametr, zejména koeficienty pravidla. Minimálně ověř a ulož:

| Parametr | Hodnota | | Parametr | Hodnota |
|---|---:|---|---|---:|
| `theta` | 0,44 | | `cofintinf0` | 0,38780371 |
| `phi` | 0,48 | | `cofintout` | 0,96572616 |
| `lambda` | 0,0244 | | `cofintoutb1` | −0,8988 |
| `sigma` | −6,25 | | ostatní `cofint*` | 0 |
| `beta` | 0,9913258984 | | `std_r_` / `std_r_quart` | 1 / 0,25 |

5. Do auditu uveď odvozené dlouhodobé reakce (`phi_pi^LR ≈ 2,04`, `phi_y^LR ≈ 0,35`, vzorce v kap. 4) s poznámkou, že jde **jen o výchozí hodnoty pro priors**, nikoli o odhady ČR/EA.
6. Ulož všechny tři soubory a pošli Osobě 1 ke kontrole (kontroluje rovnice, jednotky a parametry vůči `.mod`).

**Kritérium části A:** extrahované hodnoty souhlasí s tabulkou výše a `AUDIT.md` pokrývá proměnné, šoky, rovnice, parametry a jednotky.

## 11. Krok A2 — Kalibrovaná kopie a kontrola stability (M1)

**Cíl:** funkční kopie modelu, která doběhne bez chybějícího `policy_param.mat` a potvrdí stabilní řešení. To je technická kontrola před odhadem, ne hlavní výsledek.

1. Zkopíruj originál do `Dynare/CGG99_calibrated.mod`.
2. **Nahraď blok načítající `policy_param.mat`** (v originálu `load policy_param.mat` přes `cd('..')`) explicitními hodnotami — vlož přiřazení z `policy_params_extracted.m` přímo do souboru. Ponech všechny rovnice beze změny (vč. `coffispol = 0`).
3. **Nastav SD monetárního šoku.** V původním bloku `shocks;` je `interest_` bez variance — doplň do kalibrované kopie řádek podle zvolené jednotky a volbu zapiš do logu/auditu. Doporučeno pro kontrolní („jednotkovou“) IRF v anualizovaných jednotkách:

```dynare
shocks;
var demand_;    stderr 0.63;
var inflation_; stderr 0.40;
var interest_;  stderr 1;   % anualizovaný šok sazby interest (ve čtvrtletních i: 0,25)
end;
```

   `std_r_ = 1` před `interest_` v rovnici pravidla tím zůstává koeficientem, ne SD. Pro pozdější srovnání IRF se normalizace stejně přepočítá na +25 b. b. (kap. 14.5), takže volba „jednotky“ je jen konvence kalibračního běhu — musí být ale explicitní a stejná pro baseline robustnosti.
4. Aktivuj `stoch_simul` (řádek je v originálu zakomentovaný — odkomentuj / uprav podle své verze Dynare, IRF např. 20 čtvrtletí), spusť `check;` a pak (`dynare CGG99_calibrated`).
5. Z logu a výstupů ulož do `results/calibrated/`: eigenvalues a informaci o Blanchardově–Kahnově podmínce (výstup `check`), nepodmíněné směrodatné odchylky `x`, `inflationq`, `interest`, IRF na nastavený monetární, poptávkový a nabídkový šok (s uvedenou jednotkou šoku).
6. **Kontrola jednotek na výstupech:** `x/outputgap` (% odchylka HDP), `pi` čtvrtletní %, `inflationq = 4·pi`, `i` čtvrtletní %, `interest = 4·i`.
7. **Akceptace M1:** kalibrovaná kopie doběhne do konce, `check` hlásí jedinečné stabilní řešení podle Blanchardovy–Kahnovy podmínky (počet kořenů mimo jednotkový kruh odpovídá počtu dopředných proměnných — ne „všechny eigenvalues uvnitř“). Jinak audit + fix v kopii zdokumentuj, originál neměň.
8. Pošli výsledky Osobě 1 jako podklad pro popis modelu (první odevzdání: „funkční kalibrovaný běh modelu“).

## 12. Krok B — Estimation-ready kopie `CGG99_estimation.mod`

**Cíl:** jediný odhadnutelný soubor pro obě ekonomiky. Vychází z kalibrované kopie; rovnice IS a Phillipsovy křivky **nemanipuluj**.

1. Fixně nastav: `beta = 0,9913258984`, `theta = 0,44`, `phi = 0,48`.
2. **Přeparametrizuj pouze měnové pravidlo** na odhadnutelné Taylorovo pravidlo z kap. 3.3. Tuto změnu specifikace popiš v paperu výslovně (spolu s ekvivalencí `sigma` ↔ `sigma_e`).
3. V IS rovnici použij tvar `−sigma_e·(i_t − π_{t+1})`, parametr `sigma_e > 0` (startovní hodnota 6,25).
4. Přidej pozorované proměnné:

```dynare
varobs outputgap inflationq interest;
```

5. **Jednotky šoků v Taylorově pravidlu — kritický detail.** Rovnice pravidla je psaná pro anualizovanou sazbu `interest`, proto je monetární šok v ní také v anualizovaných jednotkách: v `estimated_params` nastav `stderr interest_` s priorem `sd_monetary` (viz kostra níže) **bez dalšího násobení** `std_r_`. Poptávkový a nabídkový šok zůstávají ve čtvrtletních rovnicích (`demand_`, `inflation_`) se směrodatnými odchylkami `sd_demand`, `sd_supply`. Shodu jednotek zdokumentuj v `.mod` komentářem.
6. Nastav odhadované parametry a priors přesně podle tabulky v kap. 13 (žádné vlastní úpravy mezi ČR a EA).
7. Syntaxi `estimation`/`estimated_params` ověř v dokumentaci **tvé** verze Dynare (`help estimation`) — specifikace ekonomiky se nesmí měnit, mění se jen technický zápis podle verze.
8. Pošli soubor Osobě 4 ke kontrole před klonováním pro EA. Změny po předání dělej výhradně v tomto jednom souboru.

### Minimální technická kostra `CGG99_estimation.mod`

Ekonomická specifikace je závazná; syntaxi ověř v Dynare 6.0 parserem na testovacím běhu (kap. 14.2) a případnou odlišnost zápisu verze poznameň, ekonomiku neměň:

```dynare
var x i pi interest inflation inflationq outputgap;
varexo inflation_ demand_ interest_;
parameters beta theta phi lambda sigma_e rho_r phi_pi phi_y;
beta = 0.9913258984; theta = 0.44; phi = 0.48;

model(linear);
interest = rho_r*interest(-1)
         + (1-rho_r)*(phi_pi*inflationq + phi_y*outputgap)
         + interest_;                       % anualizovaný monetární šok
inflation  = pi + pi(-1) + pi(-2) + pi(-3);
inflationq = 4*pi;
outputgap  = x;
x  = -sigma_e*(i - pi(+1)) + theta*x(-1) + (1-theta)*x(+1) + demand_;
pi = lambda*x + phi*pi(-1) + (1-phi)*beta*pi(+1) + inflation_;
end;

estimated_params;
lambda,   0.0244, 0.001, 0.12, gamma_pdf,     0.0244, 0.012;
sigma_e,  6.25,   0.1,   20,   gamma_pdf,     6.25,   3.00;
rho_r,    0.81,   0.30,  0.98, beta_pdf,      0.81,   0.05;
phi_pi,   2.00,   0.05,  5.00, gamma_pdf,     2.00,   0.60;
phi_y,    0.50,   0,     3.00, gamma_pdf,     0.50,   0.35;
stderr demand_,    0.63, 0.01, 3.00, inv_gamma_pdf, 0.63, 0.30;
stderr inflation_, 0.40, 0.01, 2.00, inv_gamma_pdf, 0.40, 0.20;
stderr interest_,  0.40, 0.01, 2.00, inv_gamma_pdf, 0.40, 0.20;
end;

varobs outputgap inflationq interest;
estimation(datafile='data_transformed/CZ.csv',
           mode_compute=4, mh_replic=20000, mh_nblocks=2, mh_drop=0.2);
```

Poznámky ke kostře: (a) odhadované `stderr` šoky současně **nefixuj** v bloku `shocks;` jinými hodnotami; (b) cestu k datům a výstupní složku mění pouze `run_*.m` / klon pro EA, nikdy specifikaci; (c) hodnoty v řádcích `estimated_params` jsou [počáteční hodnota, dolní mez, horní mez, tvar prioru, střed prioru, SD prioru] — meze mají v Dynare svoji roli, viz upozornění v kap. 13.

## 13. Priors a nastavení odhadu

| Parametr | Význam | Distribuce | Průměr prioru | SD prioru | Meze |
|---|---|---|---:|---:|---:|
| `lambda` | sklon Phillipsovy křivky | gamma | 0,0244 | 0,012 | [0,001; 0,12] |
| `sigma_e` | citlivost IS na reálnou sazbu | gamma | 6,25 | 3,00 | [0,1; 20] |
| `rho_r` | vyhlazování úrokové sazby | beta | 0,81 | 0,05 | [0,30; 0,98] |
| `phi_pi` | dlouhodobá reakce na inflaci | gamma | 2,00 | 0,60 | [0,05; 5,00] |
| `phi_y` | dlouhodobá reakce na mezeru | gamma | 0,50 | 0,35 | [0; 3,00] |
| `sd_demand` | SD poptávkového šoku | inverse gamma | 0,63 | 0,30 | [0,01; 3,00] |
| `sd_supply` | SD nabídkového šoku | inverse gamma | 0,40 | 0,20 | [0,01; 2,00] |
| `sd_monetary` | SD monetárního šoku (anualizovaný) | inverse gamma | 0,40 | 0,20 | [0,01; 2,00] |

Nastavení: optimization `mode_compute = 4` (nebo ověřená ekvivalentní metoda tvojí verze Dynare); MCMC `mh_replic = 20000`, `mh_nblocks = 2`, `mh_drop = 0,2`; zaznamenat míru přijetí.

> [!warning] Meze v Dynare nejsou automaticky meze MCMC posterioru
> Dolní/horní meze zadané u `estimated_params` působí v Bayesianově nastavení Dynare především při optimalizaci módu; samy o sobě nutně neořezávají podporu prioru pro MCMC draws. Po finálním běhu proto zkontroluj minima/maxima posteriorních draws každého parametru. Pokud draws překračují meze z tabulky výše a tým je zamýšlel jako tvrdé meze posterioru, rozhodni s týmem (např. posunutý tvar prioru s `prior_3rd_parameter`, kde to Dynare umožňuje, nebo explicitní zdokumentování, že meze jsou jen meze optimalizátoru) a volbu zapiš do replication appendixu. Nikdy meze mezi ČR a EA neposouvej různě.

> [!warning] Geweke vs. Brooks–Gelman při `mh_nblocks = 2`
> [[PLAN]] požaduje zároveň `mh_nblocks = 2` i Gewekeho diagnostiku. V Dynare 6.0 se ale automatický Geweke test počítá pro jednoblokový řetěz (`mh_nblocks = 1`), zatímco víceblokový běh dostává Brooks–Gelmanovu diagnostiku. **Před finálním během zvol jednu zdokumentovanou variantu:**
> - **Varianta A (zachovat `mh_nblocks = 2`):** primární diagnostika = Brooks–Gelman z Dynare; Geweke při tom spočítej dodatečně z uložených draws každého bloku vlastním skriptem (a skript ulož), nebo jeho absenci v paperu zdůvodni verzí Dynare.
> - **Varianta B (přejít na `mh_nblocks = 1`):** Dynare spočítá Gewekeho diagnostiku automaticky; jde o odchylku od nastavení v [[PLAN]], kterou musí schválit tým a zapsat do `DECISIONS.md` / replication appendixu.
>
> V žádném případě v paperu netvrď, že Dynare z dvou-blokového běhu samo vydalo Gewekeho test.

> [!important] Dvě pravidla, která nesmíš porušit
> 1. **`phi_pi` zdola neomezuj jedničkou** (dolní mez je 0,05) — Taylorův princip má být výsledkem odhadu, ne předpokladem.
> 2. **Stejné priors pro ČR i EA.** Jiné priors by srovnání ekonomik zneplatnily.

## 14. Krok C — Testovací běh (M4) a finální odhad ČR (M5)

### 14.1 Vstupní data (od Osoby 2)

1. Převezmi transformovaný soubor ČR: sloupce `date, outputgap, inflationq, interest`, vzorek **2001Q1–2012Q4 (48 čtvrtletí)**, proměnné už centrované vlastním průměrem ČR, sazby v % ročně.
2. **Data ručně neupravuj** (žádné přecentrovávání, žádné mazání pozorování). Vadný soubor vrať Osobě 2 s konkrétní chybou (chybějící čtvrtletí, desetinné sazby místo %, duplicitní data) — transformaci vlastní Osoba 2, ty kontroluješ načitatelnost.
3. Ulož si do replication README: přesný název souboru, počet řádků, první/poslední datum.

### 14.2 Krátký test (M4)

1. Spusť krátký testovací MCMC běh pouze pro ČR (snížený počet replikací jen pro test funkčnosti — **ne** pro výsledky).
2. **Akceptace M4:** test doběhne bez chyby, Osoba 2/3 data načte do Dynare bez ruční úpravy. Teprve pak předáš šablonu Osobě 4 pro EA (ta mezitím připravuje srovnávací skripty).

### 14.3 Finální odhad ČR

1. Spusť finální odhad ČR specifikací z kap. 12–13 (optimalizace módu + MCMC 20 000 replikací).
2. **Ulož povinnou diagnostiku** do `results/CZ/`:
   - log optimization (log posterioru v módu),
   - posteriorní průměr, medián, SD a 90% interval všech 8 parametrů,
   - grafy prior vs. posterior,
   - trace/control grafy MCMC a míra přijetí,
   - konvergenční diagnostiku dle zvolené varianty z kap. 13 (Brooks–Gelman pro 2 bloky, příp. Geweke pro 1 blok / dodatečný výpočet z draws),
   - podíl zamítnutých draws kvůli indeterminacy.
3. **Kontrola před předáním dál:**
   - trace grafy bez trendu/blokování, míra přijetí v rozumném pásmu pro danou dimenzi, zvolená konvergenční diagnostika bez systematických selhání;
   - minima/maxima posteriorních draws vůči zamýšleným mezím z kap. 13;
   - prior vs. posterior u klíčových parametrů (`phi_pi`, `lambda`, `sigma_e`) — posterior blízký prioru není automaticky chyba, může ukázat slabou identifikaci; zapiš to do diagnostiky pro Osobu 1 a parametr neinterpretuj silněji, než data dovolují;
   - posterior je uložený ve strojově čitelném formátu (tabulka CSV + Dynare posterior soubory).
4. **Předání:** posteriorní průměry a plnou posteriorní tabulku předej (a) Osobě 2 — pro české modelové momenty a historickou dekompozici, (b) Osobě 4 — pro srovnání ČR vs. EA a klon odhadu, (c) Osobě 1 — podklad interpretace a robustnosti.

### 14.4 Když MCMC nekonverguje — předem dohodnuté fallbacky

Nesmí se improvizovat. Postupuj přesně v tomto pořadí a každý krok zdokumentuj (důvod, změna, vliv na závěry — skončí v paperu):

1. Fixuj `sigma_e = 6,25`, odhaduj zbývajících 7 parametrů.
2. Pokud ani poté nekonverguje, fixuj navíc `lambda = 0,0244`.
3. **Obě ekonomiky musí mít stejnou specifikaci** — fallback použitý pro ČR se aplikuje i na EA klon (nebo se odhad EA přepočítá stejnou specifikací). O použití fallbacku okamžitě informuj Osoby 1, 2 a 4.

**Akceptace M5:** odhad ČR doběhl se specifikací z kap. 13 a diagnostika z kap. 14.3 je kompletně uložená. (EA odhad podle stejné šablony běží Osoba 4; ty její nastavení kontroluješ.)

### 14.5 Kontrola IRF (spolupráce s Osobou 4)

Srovnání IRF vlastní Osoba 4, ty ho kontroluješ. Před akceptací grafů ověř:

- posteriorní průměry nastavené pro každou ekonomiku zvlášť,
- monetární šok normalizovaný na **+25 bazických bodů** počáteční reakce anualizované sazby v obou zemích,
- poptávkový/nabídkový šok = jeden posteriorní SD dané ekonomiky,
- v popisu grafu velikost šoku a jednotky, panely 3 šoky × 3 proměnné, ČR/EA odlišnou čarou/barvou.

## 15. Krok D — Česká historická dekompozice (M6, vstup pro Osobu 2)

1. Po finálním odhadu ČR spusť v Dynare historickou šokovou dekompozici pro `outputgap` a `inflationq`. V Dynare 6.0 má příkaz tvar (musí následovat po `estimation` nebo `stoch_simul`):

```dynare
shock_decomposition(parameter_set=posterior_mean) outputgap inflationq;
```

   Výstup ulož surový z `oo_.shock_decomposition` (příspěvky jednotlivých šoků po čtvrtletích), ne jen obrázek; grafy z něj kreslí Osoba 2.
2. Pokud Dynare dekompozici pomocných proměnných neumožní, dekomponuj `x` a `pi` a inflaci přepočítej: `inflationq = 4·pi`.
3. Předávací balíček Osobě 2: surová dekompozice (příspěvky tří šoků po čtvrtletích), použité posteriorní průměry, poznámku k období 2008–2009. Grafy a interpretaci zpracovává Osoba 2 ve spolupráci s tebou.
4. Pokud dekompozice selže technicky, připrav náhradní **variance decomposition** a skutečnost výslovně nahlas do paperu (s Osobou 1).

## 16. Krok E — Technické výpočty robustnosti (M7)

Píše Osoba 1, počítáš ty, čísla kontroluje Osoba 4. Povinné jsou dvě levné varianty:

1. **Baseline bez hybridních členů (`theta = phi = 0`)** — kalibrovaná simulace (nikoli odhad): zkopíruj kalibrovaný soubor, nastav oba parametry na 0, spusť se stejnými šoky, porovnej IRF a momenty s hybridní verzí. Ulož tabulku srovnání + obrázky do `results/`.
2. **Fixní `sigma_e = 6,25`** — pokud byl použit jako fallback (kap. 14.4), nebo jako dohodnutá citlivostní varianta: porovnej zejména `phi_pi`, `lambda` a vrchol IRF.

Nepovinné (jen při časové rezervě): rozšíření vzorku do 2019 pouze jako kontrola momentů, s výslovnou poznámkou o režimu nulové dolní meze sazby ČNB a kurzového závazku 2013–2017.

## 17. Krok F — Paper a replication appendix (tvoje psané části)

1. **Sekce „Odhad ČR a diagnostika“** v paperu píšeš ty (revident Osoba 1): specifikace, priors (odkaz na tabulku kap. 13), nastavení MCMC, zvolená varianta konvergenční diagnostiky (kap. 13), případný fallback vč. důvodu a vlivu na závěry, posteriorní tabulka ČR.
2. **Technický replication appendix:** verze prostředí (kap. 9), pořadí spuštění (`run_*.m`), jak se extrahovaly koeficienty pravidla, seed a počet replikací simulací momentů, seznam souborů ZIP.
3. **Finální kontrola replikace:** spusť replication skripty z čisté kopie složky, ověř, že čísla v paperu sedí s `results/CZ/` výstupy (Osoba 4 čísla před odevzdáním kontroluje, Osoba 1 dělá finální jazykovou a věcnou kontrolu).
4. Jako revident kontroluješ rovnice, jednotky a parametry v teoriové části Osoby 1 vůči `.mod` — to je tvoje zástupná role v týmu.

## 18. Akceptační checklisty

### M1 — audit a kalibrace

- [ ] `AUDIT.md`, `extracted_params.csv`, `policy_params_extracted.m` uložené a zkontrolované Osobou 1.
- [ ] Kalibrovaná kopie běží bez `policy_param.mat`; eigenvalues uvnitř jednotkového kruhu; SD a jednotkové IRF uložené v `results/calibrated/`.

### M4 — test odhadu

- [ ] Krátký MCMC běh ČR doběhl bez chyby; data ČR se načítají bez ruční úpravy.

### M5 — finální odhady

- [ ] ČR odhad se specifikací kap. 13; posteriorní tabulka, prior-vs-posterior, trace, zvolená konvergenční diagnostika (Brooks–Gelman / Geweke dle kap. 13), míra přijetí, kontrola mezí draws a podíl indeterminacy draws uložené.
- [ ] Případný fallback zdokumentovaný a převzatý do EA specifikace.
- [ ] Posteriorní průměry předané Osobám 1, 2 a 4.

### M7 — robustnost

- [ ] Baseline θ=φ=0 spočítaná a porovnaná s hybridní verzí; varianta fixního `sigma_e` vyřešená (fallback, nebo zdůvodněné vynechání po dohodě).

## 19. Časté chyby a troubleshooting

| Příznak | Pravděpodobná příčina | Co udělat |
|---|---|---|
| `policy_param.mat` nenalezen | původní blok `load` v kopii modelu | nahraď explicitními hodnotami z kap. 11, krok 2 |
| Chyba cesty při načítání `.mat` / dat | `cd('..')` v originálu, špatná pracovní složka | absolutní/relativní cesty ověř v `run_*.m`, spouštěj z Dynare složky |
| `check` nehlásí jedinečné stabilní řešení | špatný počet kořenů mimo jednotkový kruh vůči počtu dopředných proměnných (BK podmínka), ne nutně „eigenvalue > 1 je špatně“ | zkontroluj počty kořenů uvnitř/venku proti kap. 6; v odhadu draws porušující determinaci zamítej a podíl zaznamenej |
| Posteriorní draws mimo zamýšlené meze parametrů | meze v `estimated_params` omezují v Bayesianově režimu hlavně optimalizaci módu (kap. 13) | ověř minima/maxima draws; s týmem rozhodni posunutý prior vs. zdokumentování — nikdy neměň jen jednu zemi |
| Chybí Gewekeho diagnostika u 2 bloků | Dynare 6 počítá Geweke pro `mh_nblocks = 1`, pro více bloků vydává Brooks–Gelman | použij zvolenou variantu z kap. 13; netvrď, že ji Dynare z 2blokového běhu spočítal samo |
| MCMC nekonverguje | slabá identifikace, špatný mód | postupuj fallbackem z kap. 14.4 — neimprovizuj nová priors |
| Sazby řádově špatně (0,02 místo 2) | zdroj uvádí desetinné tvary místo % | vrať data Osobě 2 ke kontrole transformace, Dynare soubor neopravuj |
| IRF monetárního šoku nereaguje +25 b. b. | špatná normalizace / záměna `i` vs. `interest` | přepočítej škálování na anualizovanou sazbu (kap. 14.5) |
| ČR a EA mají různá čísla při stejných datech | odlišná specifikace EA klonu | porovnej `.mod` soubory diffem; EA běží výhradně z tvojí šablony |
| Čísla v paperu nesedí s výstupy | opsáno ze starého běhu | přegeneruj tabulky z `results/CZ/`, finální kontrola s Osobou 4 |

## 20. Slovníček Dynare výstupů (rychlá orientace)

- `M_` — struktura modelu (názvy proměnných/parametrů, incidence), `M_.params` hodnoty parametrů.
- `oo_` — výsledky běhu: `oo_.endo_simul`, `oo_.irfs`, eigenvalues, posteriorní výstupy odhadu.
- mód (`mode`) — posteriorní mód z optimalizace; MCMC kolem něj vzorkuje posterior.
- `mh_drop` — podíl počátečních replikací MCMC, který se zahazuje (burn-in).
- draws — vzorky z posterioru; draws porušující determinaci (BK) se při odhadu odmítají.

---

Související: [[PLAN]] · [[guide]] · [[prez.pptx]] · `NK_CGG99/NK_CGG99.mod` · `Clarida.pdf`
