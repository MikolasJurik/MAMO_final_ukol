# Replikace projektu — technické poznámky

Tento soubor je technický replikační návod projektu. Podrobný audit modelu
a výsledky jsou v `Dynare/AUDIT.md`, rozhodnutí v `DECISIONS.md` a dílčí
předávací poznámky v
`results/CZ/historical_decomposition/README_HANDOVER.md`,
`results/robustness/README_ROBUSTNESS.md` a
`results/CZ/latex/README_HANDOVER.md`.

## Prostředí a verze

- **Dynare:** 6.0 (headless, bez MATLABu).
- **GNU Octave:** 8.4.0.
- **LaTeX:** pdfTeX / TeX Live 2023 (`pdflatex`), pro testovací překlad
  wrapperů v `results/CZ/latex/`.
- **Python:** 3.14, pandas 3.0, numpy 2.5, statsmodels 0.15; verze jsou
  převzaty z `DECISIONS.md` (D1).
- **X-13ARIMA-SEATS:** 1.1 build 62; externí program není v repozitáři.
  Pro práci s hotovými CSV v `data_transformed/` není potřeba. Při
  regeneraci dat je na Linuxu/macOS potřeba nastavit proměnnou `X13PATH`
  na binárku `x13as` (nebo program umístit do `tools/x13as/`).

Poznámka: výpočty Dynare byly provedeny v GNU Octave 8.4.0 s Dynare 6.0.
V MATLABu je třeba počítat s odlišným výchozím generátorem náhodných čísel
(viz sekce Náhodné generátory); výsledky jsou statisticky shodné, nikoli
však bitově identické.

## Pořadí spouštění replikačních kroků

Všechny příkazy se spouštějí **z kořene repozitáře**. Skripty Dynare si
vytvářejí vlastní dočasný pracovní adresář `dynare_work`/`irf_work`, který
po skončení uklidí.

### 1. Data

Surová data jsou zmrazena (D8); `data_raw/download_data.py` se znovu
nespouští, aby nedošlo k přepsání datové vintage. Použijí se uložené CSV v
`data_raw/`.

Pro regeneraci transformovaných dat (jen pokud je potřeba a je dostupný
X-13ARIMA-SEATS):

```bash
python data_transformed/transform_data.py
python data_transformed/data_moments.py
```

Hotové transformované soubory `data_transformed/cz_obs.csv` a
`data_transformed/ea_obs.csv` jsou v repozitáři už uložené a vstupují přímo
do Dynare. **Transformovaná data už jsou hotová, proto datovou část není
nutné při replikaci znovu spouštět.**

### 2. Dynare — kalibrace, odhad a diagnostika ČR

```bash
# M1: kalibrovana simulace a kontrola BK (results/calibrated/)
octave --no-gui --eval "run('Dynare/run_calibrated.m')"

# M4: kratky test odhadu CR (results/CZ/m4_test/)
octave --no-gui --eval "run('Dynare/run_estimation.m')"

# M5: finalni odhad CR podle D14 (results/CZ/; cca 38 minut)
octave --no-gui --eval "estimation_mode='final'; run('Dynare/run_estimation.m')"

# EA finalni odhad podle D14 (Osoba 4; results/EA/; plny beh; viz nize)
octave --no-gui --eval "estimation_mode='final_ea'; run('Dynare/run_estimation.m')"

# M5: konvergencni diagnostika a graficke vystupy
octave --no-gui --eval "run('Dynare/analyze_m5.m')"

# M5: odvozene diagnostiky (momenty, rezidua IS, P(phi_pi>1), BK hranice)
octave --no-gui --eval "addpath('Dynare'); compute_taylor_diagnostics()"

# M5: Brooks-Gelmanovy grafy (results/CZ/graphs/)
octave --no-gui --eval "run('Dynare/plot_brooks_gelman.m')"
```

Pozn.: M4 test není potřeba pro finální výsledky, slouží k ověření
funkčnosti šablony a dat. Finální M5 je potřeba spustit pouze jednou pro
vytvoření finálních výsledků; nový běh není pro reprodukci potřeba a při
změně prostředí nebo verze Dynare se mohou MCMC draws lišit (D17).
Případné Dynare LaTeX a grafické výstupy se ukládají do
`results/CZ/dynare_latex/` a `results/CZ/dynare_graphs/`, takže ruční
podklady v `results/CZ/latex/` a `results/CZ/graphs/` zůstanou zachované.
Naopak `results/CZ/metropolis/` se při novém M5 běhu záměrně nahrazuje
novými MCMC soubory; pokud je potřeba staré řetězce uchovat, zazálohujte
tuto složku před spuštěním odhadu. Obdobně při novém běhu M7 s fixním
`sigma_e=6.25` se záměrně nahrazuje
`results/robustness/fix_sigma_e/metropolis/`; staré MCMC řetězce si před
spuštěním tohoto odhadu zazálohujte.

`plot_brooks_gelman.m` vytváří tři PDF/PNG dvojice v `results/CZ/graphs/`;
jejich PDF kopie používané LaTeX sekcí v `results/CZ/latex/figures/` je po
novém běhu třeba aktualizovat. Tabulky v `results/CZ/latex/` generuje
`make_cz_latex_tables.m` z uložených výsledků M5.
`compute_taylor_diagnostics.m` zapisuje odvozené diagnostiky do
`results/CZ/taylor_diagnostics.csv` (empirické momenty, rezidua IS,
podíl draws s $\phi_\pi>1$, mód a BK hranici determinace); nejde o nový
MCMC běh. Dolní podpora `p3 = 0.1` a kvantilová mez sampleru přibližně
`0.114` u `sigma_e` jsou vlastností schválené specifikace D13, nikoli
chybou odhadu. Podle schválené specifikace D13 jsou priory zobecněné:
u gamma/inv-gamma je horní hodnota z PLAN.md pouze referenční a pravý
ocas zůstává volný.

### 3. Historická šoková dekompozice ČR (M6)

```bash
octave --no-gui --eval "run('Dynare/run_shock_decomposition.m')"
octave --no-gui --eval "addpath('Dynare'); plot_hist_decomposition_cz"
```

Runner použije posteriorní průměry z `results/CZ/posterior_mean.csv` a
nemění výsledky M5. Grafy a interpretaci pro paper přebírá Osoba 2.

### 4. Robustnost ČR (M7)

```bash
# baseline bez hybridnich clenu theta=0, phi=0
octave --no-gui --eval "run('Dynare/run_robustness_nohybrid.m')"
octave --no-gui --eval "addpath('Dynare'); compare_nohybrid()"

# citlivostni odhad s fixnim sigma_e = 6.25 (plny MCMC, cca 43 minut)
octave --no-gui --eval "estimation_mode='fix_sigma_e'; run('Dynare/run_estimation.m')"
octave --no-gui --eval "m5_analysis_dir=fullfile(pwd,'results','robustness','fix_sigma_e'); run('Dynare/analyze_m5.m')"
octave --no-gui --eval "addpath('Dynare'); compute_posterior_mean_irfs('Dynare/CGG99_estimation.mod','results/CZ/posterior_mean.csv','results/robustness/final_m5/irfs.csv')"
octave --no-gui --eval "addpath('Dynare'); compute_posterior_mean_irfs('Dynare/CGG99_estimation_fix_sigma_e.mod','results/robustness/fix_sigma_e/posterior_mean.csv','results/robustness/fix_sigma_e/irfs.csv')"
octave --no-gui --eval "addpath('Dynare'); compare_fix_sigma_e()"

# srovnavaci grafy IRF
octave --no-gui --eval "addpath('Dynare'); plot_irf_comparison('results/calibrated/irfs.csv','results/robustness/nohybrid/irfs.csv','results/robustness/graphs/hybrid_vs_nohybrid_irfs','Hybrid (theta=0.44, phi=0.48)','No hybrid (theta=0, phi=0)','IRF: hybrid vs. baseline without hybrid terms (unit shocks)')"
octave --no-gui --eval "addpath('Dynare'); plot_irf_comparison('results/robustness/final_m5/irfs.csv','results/robustness/fix_sigma_e/irfs.csv','results/robustness/graphs/fix_sigma_e_vs_final_irfs','Final M5 (sigma_e posterior mean)','Fixed sigma_e = 6.25','IRF: final M5 vs. sensitivity with sigma_e = 6.25 (unit shocks)')"
```

Normalizace IRF (D18): Dynare `stoch_simul` vrací IRF na 1-SD šok; všechny
exportované `irfs.csv` (`results/calibrated/`, `results/robustness/nohybrid/`,
`results/robustness/final_m5/`, `results/robustness/fix_sigma_e/`) jsou při
zápisu děleny příslušným `stderr`, takže představují **jednotkové šoky**.
Tabulka `fix_sigma_e_vs_final_peaks_sdshock.csv` je jednotkový IRF ×
posteriorní průměr SD. Oprava F-01 nevyžaduje nový MCMC odhad, pouze
přepočet uvedených IRF příkazů, `compare_fix_sigma_e()` a grafů.
U kalibrované a nohybrid IRF je reakce anualizované sazby na jednotkový
restriktivní monetární šok v t=1 záporná (endogenní reakce pravidla, viz
`Dynare/AUDIT.md` 6.3); proto se na ně nepoužívá škálování na +25 bp přes
`interest(1)` (Krok 7 to vyžaduje jen pro odhadované IRF s
`interest(1) > 0`).

EA odhad (Osoba 4) používá stejnou šablonu `Dynare/CGG99_estimation.mod`,
stejnou specifikaci priorů `p3/p4` podle D13, stejný `prior_trunc` a
stejné technické nastavení D14 jako finální M5 ČR (`mode_compute=6`,
`MCMC_jumping_covariance='hessian'`, `mh_replic=20000`, `mh_nblocks=2`,
`mh_drop=0.2`), aby byly odhady srovnatelné (PLAN, kritérium M5).
Liší se jen datový soubor a výstupní složka: režim `final_ea` runneru
`Dynare/run_estimation.m` přepíše `datafile` na `ea_obs.csv` pouze
v dočasné pracovní kopii, nakopíruje `data_transformed/ea_obs.csv` a
ukládá do `results/EA/`. Sdílená šablona zůstává s `cz_obs.csv`
(neměnit ji pro EA) a CZ režim `final` se pro EA nepoužívá.
Překročení referenčních horních hodnot u EA draws vykazovat stejným
způsobem jako u ČR (podíl draws mimo referenční rozsah, tj. nad referenční horní hodnotou).

### 5. LaTeX výstupy a testy

```bash
# pregenerovani tabulek sekce Odhad CR a diagnostika
octave --no-gui --eval "addpath('Dynare'); make_cz_latex_tables()"

# testovaci preklad samostatnych wrapperu (z adresare results/CZ/latex)
(cd results/CZ/latex && \
 pdflatex odhad_cr_diagnostika_standalone.tex && \
 pdflatex odhad_cr_diagnostika_standalone.tex && \
 pdflatex replication_appendix_standalone.tex && \
 pdflatex replication_appendix_standalone.tex)
```

Příkaz v závorce se spustí v podshellu, takže po překladu zůstane
aktuální adresář kořenem repozitáře.

Pozn.: Lokální překlad přímo v `results/CZ/latex/` vytváří vedle PDF i
soubory `.aux`, `.log` a `.out`. Před commitem a zabalením ZIPu je
odstraňte (ponechte zdrojové `.tex`, `figures/` a případné vědomě povolené
testovací PDF); testovací překlad v testech běží v dočasném adresáři a
repozitář neznečišťuje. Uložené testovací PDF
`results/CZ/latex/odhad_cr_diagnostika_standalone.pdf` je po změně
zdrojového fragmentu nebo generovaných tabulek nutné přegenerovat
uvedeným překladem, ideálně v dočasném adresáři s kopií zpět pouze PDF.

Testy z kořene repozitáře:

```bash
octave --no-gui --eval "run('Dynare/test_m1.m')"
octave --no-gui --eval "run('Dynare/test_estimation_model.m')"
octave --no-gui --eval "run('Dynare/test_m5.m')"
octave --no-gui --eval "run('Dynare/test_shock_decomposition.m')"
octave --no-gui --eval "addpath('Dynare'); test_robustness()"
octave --no-gui --eval "addpath('Dynare'); test_latex_section()"
```

## Extrakce parametrů z `NK_CGG99_results.mat`

Původní `.mod` soubor načítá chybějící `policy_param.mat`. Parametry proto
byly extrahovány z `NK_CGG99/NK_CGG99_results.mat`:

```matlab
S = load('NK_CGG99/NK_CGG99_results.mat');
M = S.M_;
names = strtrim(cellstr(M.param_names));
vals  = M.params(:);
fid = fopen('Dynare/extracted_params.csv', 'w');
fprintf(fid, 'parameter,value\n');
for k = 1:numel(names)
    fprintf(fid, '%s,%.17g\n', names{k}, vals(k));
end
fclose(fid);
```

Tímto postupem vznikne základní CSV se sloupci `parameter,value`.
Výsledný `Dynare/extracted_params.csv` v repozitáři obsahuje navíc sloupce
`category` a `note`, které byly při sestavení auditu doplněny ručně a
klasifikují parametry na `policy_rule`, `shock_scaling`,
`structural_calibration` a `unused_parameter`.
Spustitelná podoba přiřazení je v `Dynare/policy_params_extracted.m`.
Z původního pravidla vycházejí dlouhodobé reakce použité jen jako
východisko pro priors:

$$
\phi_\pi^{LR}=\frac{\texttt{cofintinf0}}{1-\texttt{cofintintb1}}\approx 2{,}04,
\qquad
\phi_y^{LR}=\frac{\texttt{cofintout}+\texttt{cofintoutb1}}{1-\texttt{cofintintb1}}\approx 0{,}35.
$$

## Náhodné generátory a replikace

### M5 a citlivostní odhad M7 (MCMC)

Finální odhad M5 ČR (`Dynare/CGG99_estimation.mod`) ani citlivostní odhad
s fixním `sigma_e=6.25` (`Dynare/CGG99_estimation_fix_sigma_e.mod`) nemají
v `.mod` ani v runneru `Dynare/run_estimation.m` explicitně nastavený seed
(`rng` ani `set_dynare_seed` se nevolá). Dynare 6.0 při inicializaci samo
nastaví výchozí generátor (`set_dynare_seed('default')`), což v GNU Octave
8.4.0 odpovídá:

- `options_.DynareRandomStreams.algo = 'state'`,
- `options_.DynareRandomStreams.seed = 0`.

Tyto hodnoty jsou uložené v `options_` v obou výsledkových `.mat`
souborech (`results/CZ/CGG99_estimation_results.mat` a
`results/robustness/fix_sigma_e/CGG99_estimation_results.mat`).

MCMC inicializace v Dynare 6 volá pro jednotlivé bloky
`set_dynare_seed_local_options(options_, options_.DynareRandomStreams.seed+j)`.
Tato funkce však současně přepisuje `options_.DynareRandomStreams.seed`
na právě zvolený seed (`posterior_sampler_initialization.m:299`). Při
výchozím seedu 0 a dvou blocích (`mh_nblocks=2`) tedy první blok startuje
ze seedu `0+1=1` (čímž se hodnota změní na 1) a druhý blok ze seedu
`1+2=3`, nikoli 2. Řetězce tedy startovaly ze stavů odpovídajících
seedům 1 a 3. Počáteční stavy jsou zaznamenané v
`record.InitialSeeds` (blok 1 odpovídá seedu 1, blok 2 seedu 3) v souborech:

- `results/CZ/metropolis/CGG99_estimation_mh_history_0.mat`,
- `results/robustness/fix_sigma_e/metropolis/CGG99_estimation_mh_history_0.mat`.

Výchozí seed 0 je použit také při odhadu; přesná reprodukce stejných draws
je vázaná na prostředí GNU Octave 8.4.0 + Dynare 6.0. V MATLABu Dynare při
výchozím nastavení používá generátor `mt19937ar`, takže výsledky budou
statisticky shodné, nikoli však bitově identické. Kvůli dokumentaci seedu
nebyl spouštěn nový MCMC běh; stávající výsledky M5 i citlivostního odhadu
M7 zůstávají platné.

Dynare 6.0 nativně neukládá návratové kódy `info(1)` jednotlivých MCMC
návrhů, proto v repozitáři není uveden rozpad zamítnutí podle důvodu.
Současné šablony a výsledky této specifikaci odpovídají, proto není nutný
nový MCMC běh.

### Modelové momenty

České modelové momenty (`PLAN.md`, část 11.1) počítá skript v Pythonu
(numpy, scipy, pandas), Dynare není potřeba:

```bash
python results/CZ/moments/model_moments_cz.py
```

- **Metoda:** přesné teoretické nepodmíněné momenty při posteriorních
  průměrech z `results/CZ/posterior_mean.csv`, nikoli simulace
  (`DECISIONS.md`, D20). Sloupec Model proto na seedu nezávisí.
- **Doplňkové pásmo** (5. až 95. percentil na vzorcích o 48 čtvrtletích):
  počet replikací 20 000, burn-in 500 období, seed 2012
  (`numpy.random.default_rng`).
- **Kontrola:** skript porovná směrodatné odchylky a IRF s uloženými
  výstupy Dynare 6.0 a při neshodě nic neuloží; výsledek je v `checks.txt`.
- **Výstupy** v `results/CZ/moments/`: `cz_model_moments.csv`,
  `cz_model_moments.tex`, `checks.txt`.
- **Podklady k interpretaci:** `results/CZ/moments/diagnostics_cz.py`
  (`cz_diagnostics.csv`) a český graf dekompozice do paperu
  `results/CZ/historical_decomposition/plot_decomposition_paper.py`.

Pro eurozónu zbývá:

- **DOPLNIT – Osoba 4:** modelové momenty eurozóny, použitý skript, počet
  replikací, seed, případný burn-in a výstupní soubor.

Údaje za eurozónu se doplní sem a do technické přílohy paperu.

## Seznam souborů a výstupů pro finální ZIP

Níže je průběžný manifest podle `PLAN.md` části 12.4. Položky označené
`DOPLNIT` ještě nejsou v repozitáři nebo čekají na finální integraci.

| Položka | Stav / zdroj | Kdo doplní |
|---|---|---|
| `paper.pdf`, `paper.tex` + obrázky nutné k překladu | **DOPLNIT** – finální integrace paperu | Osoba 4 (koordinace), Osoba 1 (kontrola) |
| `Clarida.pdf` | existuje v kořeni | hotovo |
| `README_REPLICATION.md` | tento soubor; placeholdery výše | Osoba 3 + Osoba 2/4 |
| `Dynare/NK_CGG99.mod` (originál) | originál je v `NK_CGG99/NK_CGG99.mod`; do finálního ZIPu zkopírovat/zařadit podle dohody | Osoba 4 |
| `NK_CGG99/NK_CGG99_results.mat` | existuje; nutný pro reprodukci extrakce parametrů (`Dynare/extracted_params.csv`) a původního `.mod`; do finálního ZIPu zařadit | hotovo |
| `Dynare/CGG99_calibrated.mod` | existuje | hotovo |
| `Dynare/CGG99_calibrated_nohybrid.mod` | existuje; šablona M7 bez hybridních členů (`theta=0`, `phi=0`) | hotovo |
| `Dynare/CGG99_estimation.mod` | existuje; kopie v `results/CZ/` | hotovo |
| `Dynare/CGG99_estimation_m4_priorvar.mod` | existuje; archivovaná M4 šablona (D12) | hotovo |
| `Dynare/CGG99_estimation_fix_lambda.mod` | existuje; archivovaná fallback/attempt šablona pro `run_estimation.m` (`estimation_mode='fix_lambda'`, ukládá do `results/CZ/attempts/`) | hotovo (do finálního ZIPu jen jako archiv) |
| `Dynare/CGG99_estimation_pilot_mode6_hessian.mod`, `Dynare/CGG99_estimation_pilot_mode6_priorvar.mod` | existují; archivované pilotní šablony (`estimation_mode='pilot_mode6_hessian'` / `'pilot_mode6_priorvar'`, `results/CZ/attempts/` v repozitáři nejsou) | hotovo (nepovinné, do finálního ZIPu nezařazovat) |
| `Dynare/CGG99_estimation_fix_sigma_e.mod` | existuje v `Dynare/` i v `results/robustness/fix_sigma_e/` | hotovo |
| `Dynare/policy_params_extracted.m`, `Dynare/AUDIT.md`, `Dynare/extracted_params.csv` | existují | hotovo |
| `Dynare/run_*.m`, pomocné a testovací skripty | existují v `Dynare/`; seznam viz výše | hotovo |
| `data_raw/` | zmrazená surová data a `download_log.json` | hotovo |
| `data_transformed/` | `transform_data.py`, `data_moments.py`, `xx_obs.csv` a další výstupy | hotovo; finální kontrola Osoba 2/4 |
| `results/calibrated/` | existuje | hotovo |
| `results/CZ/` | existuje včetně `historical_decomposition/`, `moments/` a `latex/` | hotovo |
| `results/EA/` | **DOPLNIT** – chybí EA odhad, momenty a dekompozice | Osoba 4 |
| `results/robustness/` | existuje; vhodné přiložit pro replikaci M7 (není výslovně v seznamu 12.4) | Osoba 4 potvrdí zařazení |
| `results/data/` | existuje – datové momenty, tabulka `data_moments.tex` a grafy | hotovo; finální kontrola Osoba 2/4 |
| `results/figures/`, `results/tables/` | **DOPLNIT / sjednotit** – finální společné grafy a tabulky pro paper | Osoba 4 |
| `presentation.pdf` / `.pptx` | **DOPLNIT** – finální prezentace; blok Osoby 3 (odhad a diagnostika, 3 min) je hotový v `final_prezentace/osoba3.txt` | Osoba 4 / Osoba 3 (blok odhadu) |

Před zabalením ZIPu je nutné spustit replikační skripty z čisté kopie
složky, ověřit čísla v paperu proti `results/`, odstranit dočasné pracovní
adresáře a zkontrolovat názvy souborů a přítomnost `Clarida.pdf`.

## Technická část replication appendixu v paperu

Fragment pro technickou přílohu paperu je připraven v
`results/CZ/latex/replication_appendix.tex` (společně s testovacím
wrapperem `results/CZ/latex/replication_appendix_standalone.tex`). Obsahuje
prostředí, extrakci parametrů, pořadí kroků, náhodné generátory a seznam
souborů. Místa závislá na druhých osobách jsou v něm výslovně označena
komentářem `DOPLNIT` a vlastníkem:

- **DOPLNIT – Osoba 4:** EA odhad a EA modelové momenty, finální srovnávací
  výstupy, finální `paper.tex` a začlenění přílohy, finální ZIP.
- **Osoba 1:** finální jazyková a věcná kontrola textu přílohy a paperu.
