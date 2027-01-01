# AUDIT modelu NK_CGG99

**Odpovídá:** Osoba 3 (Dynare a odhad ČR)  
**Kontroluje:** Osoba 1  
**Datum auditu:** 2026-12-28  
**Dynare / prostředí ověření:** Dynare 6.0 v GNU Octave 8.4.0

Tento dokument je audit původního dodaného modelu `NK_CGG99/NK_CGG99.mod`
(MacroMod, Wieland et al. 2009) a jeho porovnání s Clarida, Galí a Gertler
(1999), *The Science of Monetary Policy: A New Keynesian Perspective*,
*Journal of Economic Literature* 37(4), str. 1661–1707. Současně dokumentuje
extrakci parametrů z `NK_CGG99/NK_CGG99_results.mat` a ověřovací běh
kalibrované kopie modelu.

Poznámka k původu hodnot: soubor `policy_param.mat`, který původní `.mod`
načítá, není v repozitáři k dispozici. Všechny hodnoty byly proto extrahovány
z `NK_CGG99_results.mat` do `Dynare/extracted_params.csv` a
`Dynare/policy_params_extracted.m`.

---

## 1. Proměnné modelu

### Endogenní proměnné

| Proměnná | Význam | Jednotka |
|---|---|---|
| `x` | mezera výstupu | procentní odchylka HDP od trendu |
| `i` | čtvrtletní nominální úroková sazba | procenta za čtvrtletí |
| `pi` | čtvrtletní míra inflace | procenta za čtvrtletí |

### Pomocné (Modelbase) proměnné

Definované v `.mod` na řádcích 82–85:

| Proměnná | Definice v `.mod` | Význam a jednotka |
|---|---|---|
| `interest` | `interest = i*4` | anualizovaná úroková sazba, % p.a. |
| `inflation` | `inflation = pi + pi(-1) + pi(-2) + pi(-3)` | součet čtyř čtvrtletních inflací; **v rovnicích modelu se nepoužívá** (viz část 5) |
| `inflationq` | `inflationq = pi*4` | anualizovaná čtvrtletní inflace, % p.a. |
| `outputgap` | `outputgap = x` | kopie mezery výstupu, % odchylka |

Pravidlo měnové politiky používá anualizované veličiny `interest`,
`inflationq` a `outputgap`. Čtvrtletní veličiny `i` a `pi` vstupují do IS
křivky a Phillipsovy křivky.

### Exogenní šoky

| Šok | Vstupuje do | Ekvivalent v Clarida et al. (1999) |
|---|---|---|
| `demand_` | IS křivka | \(g_t\) — poptávkový šok |
| `inflation_` | Phillipsova křivka | \(u_t\) — nabídkový / cost-push šok |
| `interest_` | pravidlo měnové politiky přes `std_r_ * interest_` | šok měnové politiky (v CGG není samostatný exogenní šok pravidla) |

Všechny tři šoky jsou v modelu sériově nekorelované (žádné AR(1) členy),
což odpovídá předpokladu \(\mu=\rho=0\) v Clarida et al. (1999), část 6,
str. 1691.

---

## 2. Porovnání rovnic s Clarida et al. (1999)

### 2.1 IS křivka

Původní model (`NK_CGG99.mod`, řádek 125):

\[
x_t=\sigma\bigl(i_t-\pi_{t+1}\bigr)+\theta x_{t-1}+(1-\theta)x_{t+1}+demand_t.
\]

Clarida et al. (1999), hybridní IS křivka (6.1), str. 1691:

\[
x_t=-\phi^{IS}_{CGG}\bigl[i_t-\mathbb{E}_t\pi_{t+1}\bigr]
+\theta^{IS}_{CGG}x_{t-1}
+(1-\theta^{IS}_{CGG})\mathbb{E}_t x_{t+1}+g_t.
\]

Mapování:

| Model `NK_CGG99.mod` | Clarida et al. (6.1) | Hodnota / poznámka |
|---|---|---|
| `x`, `outputgap` | \(x_t\) | mezera výstupu |
| `i` | \(i_t\) | čtvrtletní nominální sazba |
| `pi(+1)` | \(\mathbb{E}_t\pi_{t+1}\) | v Dynare racionální očekávání |
| `x(+1)` | \(\mathbb{E}_t x_{t+1}\) | v Dynare racionální očekávání |
| `theta` | \(\theta^{IS}_{CGG}\) | \(0.44\) — perzistence mezery výstupu |
| `sigma` | \(-\phi^{IS}_{CGG}\) | \(-6.25\), tedy \(\phi^{IS}_{CGG}=6.25\) |
| `demand_` | \(g_t\) | poptávkový šok |

**Důležité:** v MacroModu je `sigma = -6.25` záporné, protože odpovídá
\(-\phi^{IS}_{CGG}\) v rovnici (6.1). Ekvivalentní zápis s kladným parametrem
bude použit v odhadu: \(x_t=-\sigma_e(i_t-\pi_{t+1})+\dots\), kde
\(\sigma_e=6.25\) (viz PLAN.md, krok 5).

### 2.2 Hybridní Phillipsova křivka

Původní model (`NK_CGG99.mod`, řádek 126):

\[
\pi_t=\lambda x_t+\varphi\pi_{t-1}+(1-\varphi)\beta\pi_{t+1}+inflation_t.
\]

Clarida et al. (1999), hybridní Phillipsova křivka (6.2), str. 1691:

\[
\pi_t=\lambda x_t+\varphi^{PC}_{CGG}\pi_{t-1}
+(1-\varphi^{PC}_{CGG})\beta\mathbb{E}_t\pi_{t+1}+u_t.
\]

Mapování:

| Model `NK_CGG99.mod` | Clarida et al. (6.2) | Hodnota / poznámka |
|---|---|---|
| `pi` | \(\pi_t\) | čtvrtletní inflace |
| `pi(-1)` | \(\pi_{t-1}\) | čtvrtletní inflace v \(t-1\) |
| `pi(+1)` | \(\mathbb{E}_t\pi_{t+1}\) | racionální očekávání |
| `lambda` | \(\lambda\) | \(0.0244\) — sklon Phillipsovy křivky |
| `phi` | \(\varphi^{PC}_{CGG}\) | \(0.48\) — váha minulé inflace |
| `beta` | \(\beta\) | \(0.9913258984 = 1/(1+0.035/4)\) |
| `inflation_` | \(u_t\) | nabídkový (cost-push) šok |

Clarida et al. (1999) na str. 1691 výslovně uvádějí, že s \(\theta=0\) a
\(\varphi=0\) se model redukuje na baseline (2.1)–(2.2), kdežto s
\(\theta=1,\varphi=1\) se přibližně stává čistě zpětně hledícím modelem.

### 2.3 Upozornění na kolizi značení

V Clarida et al. (1999) se stejné symboly používají v různých částech
článku s odlišným významem:

| Symbol v CGG | Význam v CGG | Význam v `NK_CGG99.mod` |
|---|---|---|
| \(\theta\) v (2.2) / pozn. 14 | Calvo pravděpodobnost nezměny ceny | — (model tuto Calvo θ nepoužívá) |
| \(\theta\) v (6.1) | perzistence mezery výstupu | `theta = 0.44` |
| \(\phi\) v (2.1) / (6.1) | sklon IS křivky (elasticita k reálné sazbě) | `sigma = -6.25` (tj. \(-\phi^{IS}\)) |
| \(\varphi\) v (6.2) | váha minulé inflace | `phi = 0.48` |

V dalším textu paperu je proto nutné tyto symboly rozlišovat, např. zápisem
\(\theta^{IS}_{CGG}\), \(\varphi^{PC}_{CGG}\), \(\phi^{IS}_{CGG}\), a
nesplétat `phi` MacroModu s \(\phi^{IS}_{CGG}\).

---

## 3. Původní pravidlo měnové politiky

Původní `.mod` (řádky 92–114) obsahuje obecné Modelbase pravidlo:

\[
\begin{aligned}
interest_t =\;&
\sum_{k=1}^{4} cofintintb_k\, interest_{t-k}
+ cofintinf0\, inflationq_t
+\sum_{k=1}^{4} cofintinfb_k\, inflationq_{t-k}
+\sum_{k=1}^{4} cofintinff_k\, inflationq_{t+k}\\
&+ cofintout\, outputgap_t
+\sum_{k=1}^{4} cofintoutb_k\, outputgap_{t-k}
+\sum_{k=1}^{4} cofintoutf_k\, outputgap_{t+k}
+ std\_r\_ \cdot interest\_ .
\end{aligned}
\]

Poznámka: parametry `cofintoutp`, `cofintoutpb1..4` a `cofintoutpf1..4` jsou v `NK_CGG99.mod` (ř. 48–49) deklarované, ale v rovnici pravidla se nevyskytují a mají hodnotu `0`.

Z `NK_CGG99_results.mat` jsou nenulové pouze čtyři koeficienty:

```text
cofintintb1 =  0.8103
cofintinf0  =  0.38780371
cofintout   =  0.96572616
cofintoutb1 = -0.8988
```

Všechny ostatní `cofint*` jsou nula. Zjednodušené pravidlo tedy je:

\[
interest_t =
0.8103\,interest_{t-1}
+0.38780371\,inflationq_t
+0.96572616\,outputgap_t
-0.8988\,outputgap_{t-1}
+ interest\_ .
\]

(Protože `std_r_ = 1`, je \(std\_r\_ \cdot interest\_ = interest\_\).)

Toto pravidlo je obecné zpětně/dopředu hledící pravidlo MacroModu s
vyhlazováním úrokové sazby. Není to přímo optimální pravidlo (6.6) z
Clarida et al. (1999), str. 1693,
\(i_t=\gamma_\pi\mathbb{E}_t\pi_{t+1}+\gamma_x x_{t-1}+\frac{1}{\phi^{IS}_{CGG}}g_t\),
kde \(\phi^{IS}_{CGG}\) je sklon IS křivky z (6.1) (v MacroModu
\(-\sigma\), viz §2.1 a §2.3), nikoli parametr `phi` z Phillipsovy křivky
(6.2); CGG (6.6) slouží v paperu jako teoretická motivace pravidla,
nikoli jako jeho přesná specifikace.

### 3.1 Dlouhodobé reakce původního pravidla

Ve stacionárním stavu pravidla (s `interest_ = 0`) platí:

\[
(1-cofintintb1)\,interest
= cofintinf0\,inflationq
+ (cofintout+cofintoutb1)\,outputgap.
\]

Odtud dlouhodobé koeficienty:

\[
\phi_\pi^{LR}
=\frac{cofintinf0}{1-cofintintb1}
=\frac{0.38780371}{1-0.8103}
\approx 2.0443,
\]

\[
\phi_y^{LR}
=\frac{cofintout+cofintoutb1}{1-cofintintb1}
=\frac{0.96572616-0.8988}{1-0.8103}
\approx 0.3528.
\]

**Tyto hodnoty jsou pouze výchozí vodítko pro priors** (PLAN.md, krok 6),
nikoli výsledky českého ani evropského odhadu.

---

## 4. Extrahované parametry

Plný seznam všech 39 parametrů z `M_.param_names` v
`NK_CGG99_results.mat` je v `Dynare/extracted_params.csv`; spustitelná
podoba je v `Dynare/policy_params_extracted.m`.

Klíčové hodnoty:

| Parametr | Hodnota | Poznámka |
|---|---:|---|
| `theta` | 0.44 | perzistence output gapu, CGG (6.1) |
| `phi` | 0.48 | váha \(\pi_{t-1}\), CGG (6.2) |
| `lambda` | 0.0244 | sklon Phillipsovy křivky |
| `sigma` | -6.25 | \(-\phi^{IS}_{CGG}\) |
| `beta` | 0.991325898389095 | \(1/(1+0.035/4)\) |
| `cofintintb1` | 0.8103 | zpožděná sazba v pravidle |
| `cofintinf0` | 0.38780371 | současná `inflationq` v pravidle |
| `cofintout` | 0.96572616 | současný `outputgap` v pravidle |
| `cofintoutb1` | -0.8988 | zpožděný `outputgap` v pravidle |
| `std_r_` | 1 | násobek šoku `interest_` |
| `std_r_quart` | 0.25 | v rovnicích nepoužito |
| ostatní `cofint*` | 0 | nulové koeficienty |

---

## 5. Zjištění z auditu původního `.mod`

1. **`inflation` se v modelu nepoužívá.** Je definovaná na řádku 83 jako
   `pi + pi(-1) + pi(-2) + pi(-3)`, ale pravidlo používá `inflationq =
   4*pi`. Dopad na rovnice: žádný; v paperu je třeba uvést, že pravidlo
   nereaguje na čtyřčtvrtletní kumulativní inflaci, ale na anualizovanou
   čtvrtletní inflaci.

2. **`std_r_quart` a `coffispol` se v rovnicích nepoužívají.** `std_r_quart
   = 0.25` a `coffispol = 0` jsou Modelbase parametry, které se načtou a
   uloží, ale v žádné rovnici `NK_CGG99.mod` nevystupují. Velikost
   monetárního šoku v původním modelu tedy neřídí `std_r_quart`, ale
   `std_r_` (zde 1) násobek `interest_`.

3. **`interest_` chybí v původním `shocks` bloku.** V původním `.mod` je
   `interest_` deklarovaný ve `varexo` a vystupuje v pravidle, ale `shocks`
   blok (řádky 130–135) obsahuje pouze `demand_` (stderr 0.63) a
   `inflation_` (stderr 0.4). V `NK_CGG99_results.mat` je proto
   `M_.Sigma_e = diag(0.16, 0.3969, 0)` v pořadí `inflation_`, `demand_`,
   `interest_`; rozptyl pro `interest_` je nulový. Původní výsledkový
   soubor tedy neobsahuje žádné monetární šoky.

   Pro projekt (kalibrovaný běh i odhad) musí být monetární šok aktivní.
   V `Dynare/CGG99_calibrated.mod` je proto doplněno `var interest_; stderr
   1;` (dohodnuto: unitární anualizovaný monetární šok 1 p.b. p.a., tj.
   0.25 p.b. ve čtvrtletní sazbě `i`). Rovnice modelu zůstaly beze změny.

---

## 6. Ověřovací běh kalibrované kopie (M1)

Soubor `Dynare/CGG99_calibrated.mod` je kopie originálu s těmito úpravami:

- odstraněno načítání chybějícího `policy_param.mat` a nahrazeno
  explicitními hodnotami z `NK_CGG99_results.mat`;
- doplněn `shocks` blok pro `interest_` (`stderr = 1`);
- aktivováno `stoch_simul(order=1, irf=40, nograph, noprint)`.

Rovnice IS, Phillipsovy křivky, pomocné proměnné ani pravidlo nebyly
měněny. Běh spouští `Dynare/run_calibrated.m`; výstupy jsou v
`results/calibrated/`:

- `CGG99_calibrated_results.mat` — results soubor Dynare,
- `bk_check.txt` — počty proměnných, eigenvalues a BK podmínka,
- `eigenvalues.csv` — všechny generalized eigenvalues seřazené podle modulu,
- `moments.csv` — nepodmíněné rozptyly, SD a průměry,
- `irfs.csv` — IRF na šoky `interest_`, `demand_`, `inflation_` (40 období),
- `run_calibrated.log` — záznam o běhu.

### 6.1 Blanchard–Kahnova podmínka a stabilita

Hodnoty z `bk_check.txt`:

| Velikost | Hodnota |
|---|---:|
| `M_.nstatic` | 2 |
| `M_.npred` | 12 |
| `M_.nboth` | 4 |
| `M_.nfwrd` | 6 |
| `M_.nspred` | 16 |
| `M_.nsfwrd` | 10 |
| `oo_.dr.sdim` (stabilní kořeny) | 16 |
| `oo_.dr.edim` (nestabilní kořeny) | 10 |
| `sdim == nspred` a `edim == nsfwrd` | **splněno (1)** |

Počet stabilních kořenů (16) odpovídá počtu předem daných proměnných
`M_.nspred = 16` a počet nestabilních kořenů (10) odpovídá počtu
dopředu hledících proměnných `M_.nsfwrd = 10`. Dynare model vyřešil a
`stoch_simul` proběhl bez chyby; řešení je tedy jednoznačné a stabilní ve
smyslu Blanchard–Kahnovy podmínky.

**Poznámka k doslovnému znění kritéria M1 v PLAN.md:** v modelu s
dopředu hledícími proměnnými nelze očekávat, že *všechny* eigenvalues
budou uvnitř jednotkového kruhu — správnou podmínkou je právě rovnost
počtu nestabilních kořenů a počtu forward-looking proměnných (BK
podmínka), což je splněno. Navíc raw vektor `oo_.dr.eigval` obsahuje
generalizované eigenvalues pomocných proměnných vzniklých substitucí
leadů/lagů \(\ge 2\) (v `eigenvalues.csv` jsou vidět nulové, velmi velké
a `Inf` hodnoty). Tyto hodnoty nejsou ekonomicky interpretovatelné
kořeny stavové tranzice; 16 stabilních kořenů (včetně nulových z
pomocných proměnných) a 10 nestabilních kořenů dává správný BK počet.
Maximum absolutní hodnoty všech exportovaných IRF (jednotkové šoky) za
40 období je 5.1134 (žádná explozivní trajektorie).

### 6.2 Nepodmíněné směrodatné odchylky (kalibrace)

Z `results/calibrated/moments.csv` (jde o kalibrovanou simulaci, nikoli
o odhad ani datové momenty):

| Proměnná | SD | Rozptyl |
|---|---:|---:|
| `x` / `outputgap` | 3.4883 | 12.1684 |
| `pi` | 0.7817 | 0.6111 |
| `inflationq` | 3.1270 | 9.7780 |
| `i` | 0.4932 | 0.2432 |
| `interest` | 1.9727 | 3.8915 |
| `inflation` | 2.3233 | 5.3977 |

### 6.3 IRF na jednotkové šoky

Dynare vrací IRF na 1-SD šok podle `stderr` v `shocks` bloku:
`demand_` = 0.63, `inflation_` = 0.4, `interest_` = 1. Export do
`results/calibrated/irfs.csv` je normalizován na jednotkové šoky podle D18
(`demand_` děleno 0.63, `inflation_` 0.4, `interest_` ponecháno, protože
`stderr = 1`). Prvních šest období reakce na jednotkový šok (odpověď v
procentních bodech / procentech dle jednotky proměnné):

| Šok | Proměnná | t=1 | t=2 | t=3 | t=4 | t=5 | t=6 |
|---|---|---:|---:|---:|---:|---:|---:|
| `interest_` | `x` | -1.2692 | -1.2315 | -0.8822 | -0.4835 | -0.1411 | 0.1003 |
| `interest_` | `inflationq` | -0.5393 | -0.8058 | -0.8279 | -0.6887 | -0.4735 | -0.2506 |
| `interest_` | `interest` | -0.4349 | -0.7133 | -0.6442 | -0.4631 | -0.2605 | -0.0846 |
| `demand_` | `outputgap` | 0.4575 | 0.1200 | 0.0295 | -0.0096 | -0.0285 | -0.0345 |
| `demand_` | `inflationq` | 0.0891 | 0.0862 | 0.0615 | 0.0335 | 0.0095 | -0.0073 |
| `demand_` | `interest` | 0.4764 | 0.1241 | 0.0450 | 0.0137 | -0.0041 | -0.0138 |
| `inflation_` | `outputgap` | -0.3821 | -2.4072 | -3.5307 | -3.6280 | -3.0229 | -2.0830 |
| `inflation_` | `inflationq` | 5.1134 | 2.2321 | 0.0246 | -1.3623 | -1.9787 | -1.9976 |
| `inflation_` | `interest` | 1.6140 | 0.1922 | -1.0808 | -1.7344 | -1.8312 | -1.5531 |

Úplné IRF (všech 7 proměnných, 3 šoky, 40 období) jsou v
`results/calibrated/irfs.csv`. Monetární šok je v kalibrované simulaci
nastaven na 1 p.b. p.a. v anualizované sazbě. Jednotka nabídkového šoku je
čtvrtletní: `inflation_` vstupuje do rovnice pro čtvrtletní `pi`, proto
jednotkový šok představuje přímý příspěvek 1 p.b. za čtvrtletí (před
endogenní zpětnou vazbou asi 4 p.b. v anualizované inflaci).

**Poznámka k záporné reakci sazby v t=1:** U kalibrace (a nohybrid) je přes
restriktivní šok `interest_ = +1` odpověď `interest` v t=1 záporná
(-0.4349, resp. -0.2269). Důvodem je endogenní část pravidla:
`0.3878*inflationq + 0.9657*outputgap = -1.4349`, takže po přičtení šoku
+1 vychází -0.4349. Velké `sigma = -6.25` způsobí v t=1 silný pokles
output gapu i inflace a Taylorovo pravidlo na něj reaguje silněji, než
činí velikost šoku. U odhadů s `rho_r` kolem 0.90 je reakce v t=1 kladná
(finální M5 +0.9240). Proto nelze na kalibrované/nohybrid IRF aplikovat
škálování `×0.25/interest(1)` pro Krok 7 — záporný jmenovatel by obrátil
znaménko celé IRF a restriktivní šok by vypadal jako expanzivní.
Škálování na počáteční reakci sazby +25 bp se používá jen pro odhadované
IRF s `interest(1) > 0`; jinak se škáluje exogenní šok.

### 6.4 Závěr ověření M1

- Kalibrovaná kopie modelu bez `policy_param.mat` doběhla v Dynare 6.0 /
  Octave 8.4 do konce.
- BK podmínka je splněna (`sdim = nspred = 16`, `edim = nsfwrd = 10`),
  řešení je jednoznačné a stabilní.
- Byly uloženy eigenvalues, BK kontrola, nepodmíněné SD a IRF na všechny
  tři šoky.
- Rovnice modelu zůstaly beze změny; jediné věcné doplnění kalibrované
  kopie je explicitní zapojení monetárního šoku `interest_` (stderr = 1),
  které v původním `.mod` chybělo.

---

## 7. Estimation-ready model a krátký M4 běh (Krok 5 / M4)

Soubor `Dynare/CGG99_estimation.mod` vychází z kalibrované kopie a je
finální šablonou pro odhad ČR i EA (Osoba 4 pro EA mění jen `datafile` a
výstupní složku). Původní M4 varianta (=`mode_compute=4`, proposal
`prior_variance`) je archivována jako `Dynare/CGG99_estimation_m4_priorvar.mod`.

### 7.1 Změny oproti kalibrované kopii

- Fixní parametry: `beta = 0.9913258984`, `theta = 0.44`, `phi = 0.48`.
- Nepoužívané parametry původního pravidla (`cofint*`, `std_r_`,
  `std_r_quart`, `coffispol`) a původní `sigma` byly odstraněny.
- IS křivka používá `sigma_e > 0`:
  ```dynare
  x  = -sigma_e*( i - pi(+1) ) + theta * x(-1) + (1-theta) * x(+1) + demand_;
  ```
  což je ekvivalent původního `sigma = -6.25` při `sigma_e = 6.25`.
- Phillipsova křivka zůstala beze změny.
- Obecné MacroMod pravidlo bylo nahrazeno Taylorovým pravidlem:
  ```dynare
  interest = rho_r*interest(-1)
           + (1-rho_r)*(phi_pi*inflationq + phi_y*outputgap)
           + interest_;
  ```
  `interest_` je monetární šok (`interest_ = eps_m`); `interest = 4*i` je
  anualizovaná sazba.
- Přidáno `varobs outputgap inflationq interest;`.

### 7.2 Priors a mapování šoků

Priors odpovídají PLAN.md, části 9 a schválené specifikaci D13 (stejné pro
ČR i EA). Šablony používají zobecněné distribuce: u gamma/inv-gamma je `p3`
dolní posun nosiče a horní hodnoty jsou referenční, u beta jsou `p3/p4`
koncovými body skutečné podpory. Střední hodnoty a SD jsou zadané `p1/p2`:
`lambda` gamma (0.0244, 0.012, dolní podpora 0.001, horní referenční 0.12),
`sigma_e` gamma (6.25, 3.00, 0.1, 20), `rho_r` beta (0.81, 0.05,
[0.30, 0.98]), `phi_pi` gamma (2.00, 0.60, 0.05, 5.00), `phi_y` gamma
(0.50, 0.35, 0, 3.00); dále `inv_gamma_pdf` pro
`stderr demand_` = `sd_demand` (0.63, 0.30, 0.01, referenční 3.00),
`stderr inflation_` = `sd_supply` (0.40, 0.20, 0.01, referenční 2.00) a
`stderr interest_` = `sd_monetary` (0.40, 0.20, 0.01, referenční 2.00).
`phi_pi` záměrně nemá dolní mez 1.

### 7.3 Ověření D6

Dynare 6.0 / Octave 8.4 načetl `data_transformed/cz_obs.csv` se sloupcem
`date` ve formátu `2001Q1` (48 pozorování, sloupce `outputgap, inflationq,
interest` v pořadí odpovídajícím `varobs`). Varianta bez `date` není potřeba.

### 7.4 Technické nastavení MCMC (M4) a M4 test

Tato část popisuje **původní M4 šablonu**
(`Dynare/CGG99_estimation_m4_priorvar.mod`). Posteriorní mód při
`mode_compute=4` leží velmi blízko hranice determinacy; numerický Hessian
v módu není pozitivně definitní (obsahuje NaN/Inf), proto výchozí
`MCMC_jumping_covariance='hessian'` selže při inicializaci. Původní M4
šablona proto používá `MCMC_jumping_covariance='prior_variance'`,
`mh_init_scale_factor=0.1` a `mh_jscale=0.05` (viz `DECISIONS.md`, D12);
ostatní nastavení podle PLAN.md (`mode_compute=4`, `mh_nblocks=2`,
`mh_drop=0.2`). Finální M5 používá odlišnou variantu podle D14 a sekce 8.

Krátký M4 běh ČR (`mh_replic=1000`) proběhl bez chyby přes
`Dynare/run_estimation.m`; výstupy jsou v `results/CZ/m4_test/`:

- míra přijetí chainů: 18,4 % a 13,2 %,
- posteriorní průměry: `lambda` 0.0054, `sigma_e` 0.1800, `rho_r` 0.9017,
  `phi_pi` 0.8749, `phi_y` 0.8204, `sd_demand` 0.6466, `sd_supply` 0.3422,
  `sd_monetary` 0.3041,
- úplná tabulka včetně SD a 90% HPD je v `results/CZ/m4_test/posterior_summary.csv`.

Poznámka pro M5: při `mh_replic=1000` Dynare konvergencní diagnostiku
nepočítá (`mh_replic <= 2000`) a posteriorní mód je blízko hranice
determinacy, takže acceptance ratio a identifikace byly před finálním
20 000během zkontrolovány v rámci pilotů a finálního běhu podle sekce 8.
Výstupy pilotních běhů (`results/CZ/attempts/`) nebyly archivovány;
v repozitáři zůstaly pouze pilotní šablony v `Dynare/`
(`CGG99_estimation_pilot_mode6_hessian.mod`,
`CGG99_estimation_pilot_mode6_priorvar.mod`,
`CGG99_estimation_fix_lambda.mod`) a režimy runneru v
`Dynare/run_estimation.m`. Důvod přechodu z `mode_compute=4` na
`mode_compute=6` viz D12: numerický Hessian v módu při
`mode_compute=4` není pozitivně definitní (obsahuje NaN/Inf), takže
výchozí `MCMC_jumping_covariance='hessian'` selže při inicializaci;
proto byla po pilotních bězích (`mh_replic=2000`) schválena varianta
`mode_compute=6` (`gmhmaxlik`) s `hessian` proposal covariance (D14).
Kvantitativní srovnání pilotů se zpětně nevyrábí, protože jejich
logy nejsou k dispozici.

### 7.5 Schválená specifikace zobecněných priorů (D13)

Podle schválené specifikace D13 tým dne 2026-12-30 schválil zobecněné
priory jako definitivní specifikaci.
V šablonách jsou `p3/p4` parametry rozdělení: u gamma/inv-gamma je `p3`
dolní posun nosiče (podpora `[p3, Inf)`), pravý ocas je záměrně volný a
horní hodnoty z PLAN.md jsou pouze referenční. U beta (`rho_r`) jsou
`p3/p4` koncovými body skutečné podpory [0.30, 0.98]. Střední hodnoty a SD
prioru zůstávají zadané hodnoty `p1/p2`. MCMC návrhy navíc omezuje
`prior_bounds(..., prior_trunc=1e-10)`. Pole LB/UB nejsou v šablonách zadána
(`estim_params_` má `init=NaN`, `lb=-Inf`, `ub=+Inf`); pokud se v Dynare
zadají, slouží pouze jako optimalizační meze pro hledání módu, nikoli jako
podpora prioru.
Podrobně viz D13. Výsledek `sd_demand` = 5,69 ve `fix_sigma_e` je proto v
rámci schváleného prioru přípustný.

---

## 8. Finální M5 odhad ČR

Finální odhad byl spuštěn podle `DECISIONS.md` D14 s nastavením
`mode_compute=6` (`gmhmaxlik`), `mh_replic=20000`, `mh_nblocks=2`,
`mh_drop=0.2` a `MCMC_jumping_covariance='hessian'` (šablona
`Dynare/CGG99_estimation.mod`; kopie v `results/CZ/CGG99_estimation.mod`).
Běh trval 38 min 6 s. Uložený mód (`results/CZ/CGG99_estimation_mode.mat`)
má `fval=200.789361`, tedy souhlasí s finální hodnotou v
`estimation.log`, a matice `hh` uložená při `mode_compute=6` je
pozitivně definitní (min. vlastní číslo 11.63, žádné záporné); jde
však o inverzi odhadnuté posteriorní kovariance z `gmhmaxlik`
(`inv(PostVariance)`), která slouží jako proposal matice pro MCMC
a sama o sobě neprokazuje negativní definitnost skutečného Hessianu
log-posterioru ani lokální maximum v módu. Pilotní logy k volbě
`mode_compute=6` archivovány nejsou; důvod přechodu z
`mode_compute=4` viz sekce 7.4 a D12.

Konvergenční kontrola (`results/CZ/m5_convergence_check.txt`) dopadla PASS:

- acceptance ratio 33,63 % a 31,08 %,
- Geweke problémových párů 1/16 (6,25 %, limit 25 %), žádný parametr
  problémový v obou řetězcích,
- split R-hat max 1,0222 (limit 1,10),
- ESS min celkem 233,2 (limit 50),
- log data density (Modified Harmonic Mean) −220,6542.

Diagnostiky nenaznačují selhání konvergence (acceptance 0.336/0.311,
split R-hat max 1.022, Geweke 1/16, pooled a within křivky
Brooks–Gelmanovy diagnostiky se téměř překrývají, trace ploty bez
trendu prohledávají tutéž oblast). Míchání je ale pomalé u `lambda`
(ESS chain1/chain2 75/158, celkem 233; běžící průměry končí na
0.0179 a 0.0139) a `phi_pi` (ESS 108/152, celkem 259; běžící průměry
1.054 a 1.002). Multivariační momenty kolem drawu 7500 skokovitě
rostou a poté pomalu klesají; u `phi_y` m2/m3 na konci rostou.
Interpretujeme proto hlavně intervaly; MCSE průměru `lambda` je
cca 0.0008 (5 % průměru), u `phi_pi` cca 0.012.

Samostatnou opatrnost vyžaduje `sigma_e`: posterior (průměr 0.161,
mód 0.157) leží hluboko pod prior průměrem 6.25 a levý chvost naráží
na dolní kvantil `prior_bounds` 0.114 (1% kvantil draws 0.116, 3.8 %
draws pod 0.12). Při `p3=0.1` jde u gamma o posun nosiče, jehož
hustota u 0.1 klesá k nule, takže tvar levého chvostu může odhad
částečně určovat; BK hranice na `sigma_e` nezávisí (GTP níže
`sigma_e` neobsahuje), takže blízkost k ní malý `sigma_e`
nevysvětluje. Delší řetězec tuto specifikační
otázku neřeší. Posterior je z konstrukce podmíněn na BK-validní
oblast a vrchol u `phi_pi` u 1 je třeba číst i v tomto světle;
rozpad zamítnutí podle důvodu se neuvádí, protože Dynare kódy
`info(1)` jednotlivých návrhů neukládá (viz níže).

Posteriorní průměry ČR: `lambda` 0,0159, `sigma_e` 0,1610, `rho_r` 0,9014,
`phi_pi` 1,0278, `phi_y` 0,7214, `sd_demand` 0,6212, `sd_supply` 0,3645,
`sd_monetary` 0,3261. Kompletní tabulka včetně mediánů, SD a 90% HPD je v
`results/CZ/posterior_summary.csv`, posteriorní průměry pro handover v
`results/CZ/posterior_mean.csv`.

Odvozené diagnostiky jsou v `results/CZ/taylor_diagnostics.csv` (skript
`Dynare/compute_taylor_diagnostics.m`, bez nového MCMC běhu):
`P(phi_pi > 1) = 54,94 %` z 32 000 zachovaných draws, medián `phi_pi` =
1,0148, mód `phi_pi` = 0,6986, 90% HPD `[0,6790; 1,2891]`; BK hranice
determinace na posteriorním průměru vychází přibližně `phi_pi = 0,949`
(při `phi_y = 0,7214`). Posterior `phi_pi` tedy leží blízko hranice
determinace, což podporuje opatrnou formulaci závěru o Taylorově principu.
Z týchž draws vychází pro zobecněný Taylorův princip
`GTP = phi_pi + phi_y*(1-phi)*(1-beta)/(4*lambda)` (phi=0.48,
beta=0.9913): medián 1.1056, průměr 1.1477, minimum 0.999997,
`P(GTP > 1) = 99.997 %` (31 999/32 000); v posteriorním módu
GTP = 0.99999, tedy doslova na hranici. GTP > 1 je podmínkou
determinacy vynucenou při odhadu (Dynare posterior podmínuje na
BK-validní oblast), nikoli nezávislým testem z dat; podíl
`phi_pi > 1` (54,94 %) testuje užší podmínku přímé inflační reakce.
U `sigma_e` jde o silné napětí mezi původní kalibrací 6,25 a českými daty
v třírovnicovém uzavřeném modelu: při fixním `sigma_e = 6,25` roste
`sd_demand` na 5,6941 a log marginální hustota je výrazně horší než u M5
(MHM rozdíl −71,81 log bodu, pouze orientačně — viz §10). Dolní podpora `p3 = 0,1` a kvantilová mez
sampleru přibližně `0,114` jsou vlastností schválené D13, nikoli chybou
odhadu.

Dynare 6.0 nativně neukládá návratové kódy `info(1)` jednotlivých MCMC
návrhů, proto v této části není uveden rozpad zamítnutí podle důvodu.
U gamma a inv-gamma je horní hodnota jen referenční, protože schválený
zobecněný prior má volný pravý ocas (D13).

---

## 9. Historická šoková dekompozice ČR (M6)

Historická šoková dekompozice ČR byla provedena podle `PLAN.md` (část
11.2), `DECISIONS.md` D15 a při posteriorních průměrech finálního M5
(`results/CZ/posterior_mean.csv`) na vzorku 2001Q1–2012Q4 (48 čtvrtletí).
Použit je Dynare 6.0 / GNU Octave 8.4.0, funkce `shock_decomposition` nad
uloženými výsledky `results/CZ/CGG99_estimation_results.mat`; Kalmanův
smoother se přepočítá při posteriorních průměrech, **odhad M5 ani MCMC se
znovu nespouštěl**.

Přímá dekompozice pomocných endogenních proměnných `outputgap` a
`inflationq` v Dynare 6.0 funguje; fallback přes `x`/`pi` s přepočtem
`inflationq = 4*pi` nebyl potřeba (je však připraven v runneru
`Dynare/run_shock_decomposition.m`). Kontrola aditivity: součet příspěvků
tří šoků (`inflation_`, `demand_`, `interest_`) a `initial_conditions`
odpovídá `smoothed_total` s max absolutní chybou ~1e-16; `smoothed_total`
odpovídá pozorovaným (centrovaným) datům z `cz_obs.csv`.

Výstupy jsou v `results/CZ/historical_decomposition/`:

- `shock_decomposition_long.csv` a široké tabulky
  `shock_decomposition_outputgap.csv`, `shock_decomposition_inflationq.csv`,
- `shock_decomposition.mat` (MAT v7) s maticí příspěvků a metadaty,
- technické grafy v `graphs/hist_decomposition_outputgap.pdf/.png`,
  `hist_decomposition_inflationq.pdf/.png` a
  `hist_decomposition_combined.pdf/.png`,
- `run_shock_decomposition.log`, `prepare_model.log` a handover
  `README_HANDOVER.md` pro Osobu 2.

Mapování šoků: `inflation_` = nabídkový (`sd_supply`), `demand_` =
poptávkový (`sd_demand`), `interest_` = monetární (`sd_monetary`).
Jednotky: `outputgap` v procentních bodech, `inflationq` v procentních
bodech ročně. Grafy a interpretace výsledků pro paper zpracovává Osoba 2.

---

## 10. Robustnost ČR (M7)

Výpočty podle `PLAN.md` části 11.3 a `DECISIONS.md` D16; text a
interpretaci připravuje Osoba 1. Nepovinný vzorek do roku 2019 byl z
`PLAN.md` vypuštěn.

### 10.1 Baseline bez hybridních členů

`Dynare/CGG99_calibrated_nohybrid.mod` je kopie `CGG99_calibrated.mod` s
`theta=0`, `phi=0` a beze změny rovnic. Runner
`Dynare/run_robustness_nohybrid.m` uložil výstupy do
`results/robustness/nohybrid/`; BK podmínka je splněna
(`sdim=16=nspred`, `edim=10=nsfwrd`). Srovnání s hybridní kalibrací je v
`results/robustness/hybrid_vs_nohybrid_moments.csv`,
`hybrid_vs_nohybrid_irfs.csv`, `hybrid_vs_nohybrid_peaks.csv` a
`graphs/hybrid_vs_nohybrid_irfs.pdf/.png`. Bez hybridních členů výrazně
klesají nepodmíněné volatility (SD `outputgap` 3,49 → 2,07, SD
`inflationq` 3,13 → 1,56, SD `interest` 1,97 → 0,50) a mění se profil IRF.

### 10.2 Citlivostní odhad s fixním sigma_e = 6.25

Byl spuštěn nový plný odhad (`Dynare/CGG99_estimation_fix_sigma_e.mod`,
7 odhadovaných parametrů, `sigma_e=6.25` fixní) s nastavením D14. Běh
trval 43 min 29 s, acceptance 0,3567 / 0,3498; konvergenční kontrola PASS
(Geweke 1/14 párů = 7,14 %, split R-hat max 1,0045, ESS min celkem 683,1,
MHM log hustota −292,4685). Výstupy jsou v
`results/robustness/fix_sigma_e/`. Srovnání s finálním M5 je v
`results/robustness/fix_sigma_e_vs_final_parameters.csv`,
`fix_sigma_e_vs_final_irfs.csv`, `fix_sigma_e_vs_final_peaks.csv` a
`fix_sigma_e_vs_final_peaks_sdshock.csv`; IRF grafy v
`results/robustness/graphs/fix_sigma_e_vs_final_irfs.pdf/.png`.
Posteriorní průměr `sd_demand` = 5,69 (všechny draws nad referenční
hodnotou 3,00) a maximum `phi_y` = 3,5750 jsou v rámci schváleného
zobecněného inv-gamma/gamma prioru s volným pravým ocasem přípustné
(D13); nejde tedy o porušení definice prioru. Podíl draws s hodnotou
`phi_y` nad referenční horní hodnotou 3,00 činí 0,28 % (91 z 32 000
zachovaných draws po odhození prvních 20 % každého řetězce). Fixní kalibrace
`sigma_e = 6,25` je však daty silně odmítnuta: minus log-posterior
v bodech vrácených optimalizací (`gmhmaxlik`) je 200,7894 (M5) proti
278,6547 (fixní `sigma_e`), tedy rozdíl 77,87 log bodu, a ex-post reziduum
hybridní IS křivky má směrodatnou odchylku 4,39 při `sigma_e = 6,25`
proti 0,38 při posteriorním průměru M5 (`results/CZ/taylor_diagnostics.csv`).
Poznámka k dimenzi: hodnota pro fixní `sigma_e` neobsahuje člen prioru
`log p(sigma_e)`, zatímco hodnota M5 ano. Po doplnění členu pro
`sigma_e = 6,25` (`log p(6,25) = -2,04`) by rozdíl činil 79,90 místo
77,87 log bodu; závěr se tím nemění. Rozdíl log marginálních hustot dle
MHM (M5 −220,6542 vs. −292,4685,
tj. −71,81 log bodu) uvádíme pouze orientačně: MHM odhad nemá
v repozitáři kvantifikovanou Monte Carlo chybu a Laplaceova aproximace
vychází z matice `hh = inv(PostVariance)` v hraničním bodě na hranici
determinace (GTP = 1), proto z nich neodvozujeme číselnou hodnotu
Bayesova faktoru. Výsledek je proto prezentován jako stress test /
citlivostní varianta, nikoli jako potvrzení robustnosti nebo fallback.
Normalizace IRF: exportované `irfs.csv` jsou jednotkové šoky (D18);
`*_peaks_sdshock.csv` = jednotkový IRF × posteriorní průměr SD (1-SD šok).
Původní verze výstupů měla IRF uložené jako 1-SD a tabulka
`*_peaks_sdshock.csv` byla nesprávně škálovaná faktorem `sd^2` (auditní
zjištění F-01); oprava nevyžadovala nový MCMC odhad. Test
`Dynare/test_robustness.m` ověřuje obě varianty a regresně hlídá správný
faktor `sd`.

---

## 11. Náhodný generátor a seed při odhadech

Finální odhad M5 ČR (`Dynare/CGG99_estimation.mod`) ani citlivostní odhad
s fixním `sigma_e=6.25` (`Dynare/CGG99_estimation_fix_sigma_e.mod`) nemají
v `.mod` ani v runneru `Dynare/run_estimation.m` explicitně nastavený seed
(`rng` ani `set_dynare_seed` se nevolá). Dynare 6.0 při inicializaci samo
nastaví výchozí generátor (`set_dynare_seed('default')`), což v GNU Octave
8.4.0 odpovídá `options_.DynareRandomStreams.algo = 'state'` a
`options_.DynareRandomStreams.seed = 0`; hodnoty jsou uložené v obou
výsledkových `.mat` souborech.

MCMC inicializace v Dynare 6 volá pro jednotlivé bloky
`set_dynare_seed_local_options(options_, options_.DynareRandomStreams.seed+j)`.
Tato funkce však současně přepisuje `options_.DynareRandomStreams.seed`
na právě zvolený seed (`posterior_sampler_initialization.m:299`). Při
výchozím seedu 0 a dvou blocích (`mh_nblocks=2`) tedy první blok startuje
ze seedu `0+1=1` (čímž se hodnota změní na 1) a druhý blok ze seedu
`1+2=3`, nikoli 2. Zaznamenané počáteční stavy RNG `record.InitialSeeds` v
`results/CZ/metropolis/CGG99_estimation_mh_history_0.mat` a
`results/robustness/fix_sigma_e/metropolis/CGG99_estimation_mh_history_0.mat`
odpovídají seedům 1 a 3 (blok 1 seedu 1, blok 2 seedu 3); bitovou shodu
těchto stavů se stavy generovanými v GNU Octave 8.4.0 po nastavení seedu
1 a 3 ověřují `Dynare/test_m5.m` a `Dynare/test_latex_section.m`. Řetězce
tedy startovaly ze stavů odpovídajících seedům 1 a 3.
Přesná reprodukce stejných draws je proto vázaná na stejné prostředí
GNU Octave 8.4.0 + Dynare 6.0. V MATLABu Dynare při výchozím nastavení
používá generátor `mt19937ar`, takže výsledky budou statisticky shodné,
nikoli však bitově identické. Z tohoto důvodu nebyl kvůli dokumentaci
seedu spouštěn nový MCMC běh a stávající výsledky zůstávají platné.

---
