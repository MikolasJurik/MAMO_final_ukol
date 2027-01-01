# M7 — Robustnostní výpočty ČR (handover pro Osobu 1 / Osobu 4)

Výstupy Osoby 3 podle `PLAN.md` části 11.3. Textovou interpretaci a
začlenění do paperu zpracovává Osoba 1; Osoba 4 kontroluje shodu čísel s
tabulkami. Nepovinný rozšířený vzorek 2019 byl z `PLAN.md` vyškrtnut.

## 1. Baseline bez hybridních členů ($\theta=\varphi=0$)

- Šablona: `Dynare/CGG99_calibrated_nohybrid.mod` (kopie
  `CGG99_calibrated.mod` pouze s `theta=0`, `phi=0`; rovnice a ostatní
  kalibrace beze změny).
- Runner: `Dynare/run_robustness_nohybrid.m`.
- Výstupy: `results/robustness/nohybrid/` (`bk_check.txt`, `moments.csv`,
  `irfs.csv`, `eigenvalues.csv`, `run_nohybrid.log`).
- BK podmínka: **splněna** (`oo_.dr.sdim = 16 = M_.nspred`,
  `oo_.dr.edim = 10 = M_.nsfwrd`).
- Srovnání s hybridní kalibrací (`results/calibrated/`) je v:
  - `hybrid_vs_nohybrid_moments.csv` — variance, SD a změny pro všech 7
    proměnných (struktura shodná s `results/calibrated/moments.csv`),
  - `hybrid_vs_nohybrid_irfs.csv` — IRF po obdobích (hybrid, nohybrid,
    rozdíl),
  - `hybrid_vs_nohybrid_peaks.csv` — vrcholy IRF (max abs hodnota, období,
    poměr nohybrid/hybrid),
  - `graphs/hybrid_vs_nohybrid_irfs.pdf/.png` — technické srovnání IRF
    (jednotkové šoky).

Hlavní čísla: bez hybridních členů výrazně klesají nepodmíněné volatility
(SD `outputgap` 3,49 → 2,07; SD `inflationq` 3,13 → 1,56; SD `interest`
1,97 → 0,50). IRF jsou rovněž slabší a mění profil (viz tabulky vrcholů).

## 2. Citlivostní odhad s fixním $\sigma_e=6{,}25$

- Šablona: `Dynare/CGG99_estimation_fix_sigma_e.mod` — stejný model,
  priors a rovnice jako M5, `sigma_e` je fixní 6,25 (proto 7 odhadovaných
  parametrů), MCMC nastavení shodné s finálním M5 (D14:
  `mode_compute=6`, `MCMC_jumping_covariance='hessian'`, `mh_replic=20000`,
  `mh_nblocks=2`, `mh_drop=0.2`).
- Běh: 43 min 29 s; acceptance 0,3567 / 0,3498; konvergenční kontrola
  **PASS** (Geweke 1/14 párů = 7,14 %, split R-hat max 1,0045, ESS min
  celkem 683,1, log marginální hustota MHM −292,4685).
- Výstupy: `results/robustness/fix_sigma_e/` (`CGG99_estimation_results.mat`,
  `posterior_summary.csv`, `posterior_mean.csv`, `estimation.log`,
  `m5_convergence_check.txt`, `geweke_diagnostics.csv`,
  `mcmc_convergence.csv`, `figures/`, `metropolis/`, `irfs.csv`).
  Případné Dynare LaTeX a grafické výstupy se ukládají odděleně do
  `dynare_latex/`, resp. `dynare_graphs/`; `metropolis/` se při novém
  odhadu nahrazuje novými MCMC soubory.
- Srovnání s finálním M5:
  - `fix_sigma_e_vs_final_parameters.csv` — posteriorní statistiky
    (mean, median, SD, 90% HPD) pro všechny parametry,
  - `fix_sigma_e_vs_final_irfs.csv` — IRF při posteriorních průměrech
    (jednotkové šoky),
  - `fix_sigma_e_vs_final_peaks.csv` — vrcholy IRF při jednotkových šocích,
  - `fix_sigma_e_vs_final_peaks_sdshock.csv` — doplňkově vrcholy IRF při
    posteriorních SD šocích,
  - `graphs/fix_sigma_e_vs_final_irfs.pdf/.png`.

Hlavní srovnání (posteriorní průměry):

| Parametr | Finální M5 | Fixní $\sigma_e=6{,}25$ |
|---|---:|---:|
| `lambda` | 0,0159 | 0,0199 |
| `phi_pi` | 1,0278 | 1,0694 |
| `phi_y` | 0,7214 | 1,6798 |
| `rho_r` | 0,9014 | 0,9009 |
| `sd_demand` | 0,6212 | 5,6941 |
| `sd_supply` | 0,3645 | 0,3617 |
| `sd_monetary` | 0,3261 | 0,4139 |

Poznámka: posteriorní průměr `sd_demand` = 5,6941 (všechny draws nad
referenční hodnotou 3,00) a maximum `phi_y` = 3,5750 jsou v rámci
schváleného zobecněného inv-gamma prioru (pro `sd_demand`) a gamma
prioru (pro `phi_y`) s volným pravým ocasem (viz `DECISIONS.md` D13)
přípustné; nejde o porušení definice prioru. Podíl draws s hodnotou
`phi_y` nad referenční hodnotou 3,00 činí 0,28 % (91 z 32 000). Fixní
kalibrace `sigma_e = 6,25` je však daty silně odmítnuta: minus log-posterior
v bodech vrácených optimalizací (`gmhmaxlik`) je 200,7894 (M5) proti
278,6547 (fixní `sigma_e`), tj. rozdíl 77,87 log bodu, a ex-post
reziduum hybridní IS křivky má směrodatnou odchylku 4,39 při
`sigma_e = 6,25` proti 0,38 při posteriorním průměru M5
(`results/CZ/taylor_diagnostics.csv`). Hodnoty nejsou striktně
srovnatelné bez členu prioru pro `sigma_e`; po jeho doplnění do fixního
modelu by rozdíl činil 79,90 log bodu. Rozdíl log marginálních hustot
dle MHM (M5 −220,6542 vs. −292,4685, tj. −71,81 log bodu) uvádíme pouze
orientačně: MHM odhad nemá kvantifikovanou Monte Carlo chybu
a Laplaceova aproximace vychází z matice `hh = inv(PostVariance)`
v hraničním bodě na hranici determinace (GTP = 1), proto z nich
neodvozujeme číselnou hodnotu Bayesova faktoru. Výsledek je proto třeba
prezentovat jako stress test / citlivostní variantu s touto výhradou,
nikoli jako potvrzení robustnosti nebo fallback.

Silné napětí u `sigma_e` (posterior M5 0,1610 vs. původní kalibrace 6,25)
je třeba interpretovat jako rozpor dat s třírovnicovým uzavřeným modelem
a původní kalibrací, nikoli jako selhání odhadu. Dolní podpora
zobecněného gamma prioru (`p3 = 0,1`) a kvantilová mez sampleru přibližně
0,114 jsou vlastností schválené D13, nikoli chybou. Odvozené diagnostiky
(silné reziduum IS při `sigma_e = 6,25`, podíl draws s `phi_pi > 1` a BK
hranice) jsou v `results/CZ/taylor_diagnostics.csv`; generuje je skript
`Dynare/compute_taylor_diagnostics.m`. Podíl draws M5 s `phi_pi > 1` je
54,94 %, mód `phi_pi` je 0,6986 a posterior leží blízko BK hranice
determinace, proto Taylorův princip nelze prezentovat jako potvrzený.

## Reprodukce

Z kořene repozitáře:

```bash
# 1. bezhybridni kalibrovana simulace
octave --no-gui --eval "run('Dynare/run_robustness_nohybrid.m')"
octave --no-gui --eval "addpath('Dynare'); compare_nohybrid()"

# 2. fixni sigma_e: plny odhad (D14) a postprocessing
octave --no-gui --eval "estimation_mode='fix_sigma_e'; run('Dynare/run_estimation.m')"
octave --no-gui --eval "m5_analysis_dir=fullfile(pwd,'results','robustness','fix_sigma_e'); run('Dynare/analyze_m5.m')"
octave --no-gui --eval "addpath('Dynare'); compute_posterior_mean_irfs('Dynare/CGG99_estimation.mod','results/CZ/posterior_mean.csv','results/robustness/final_m5/irfs.csv')"
octave --no-gui --eval "addpath('Dynare'); compute_posterior_mean_irfs('Dynare/CGG99_estimation_fix_sigma_e.mod','results/robustness/fix_sigma_e/posterior_mean.csv','results/robustness/fix_sigma_e/irfs.csv')"
octave --no-gui --eval "addpath('Dynare'); compare_fix_sigma_e()"

# 3. grafy a testy
octave --no-gui --eval "addpath('Dynare'); plot_irf_comparison('results/calibrated/irfs.csv','results/robustness/nohybrid/irfs.csv','results/robustness/graphs/hybrid_vs_nohybrid_irfs','Hybrid (theta=0.44, phi=0.48)','No hybrid (theta=0, phi=0)','IRF: hybrid vs. baseline without hybrid terms (unit shocks)')"
octave --no-gui --eval "addpath('Dynare'); plot_irf_comparison('results/robustness/final_m5/irfs.csv','results/robustness/fix_sigma_e/irfs.csv','results/robustness/graphs/fix_sigma_e_vs_final_irfs','Final M5 (sigma_e posterior mean)','Fixed sigma_e = 6.25','IRF: final M5 vs. sensitivity with sigma_e = 6.25 (unit shocks)')"
octave --no-gui --eval "addpath('Dynare'); test_robustness()"
```

Normalizace IRF (D18): všechny exportované `irfs.csv` (kalibrované,
nohybrid, finální M5 i citlivostní `fix_sigma_e`) představují reakce na
**jednotkové šoky** (`demand_`, `inflation_`, `interest_`); Dynare vrací
1-SD šoky, proto export dělí `stderr` daného šoku. Doplňková tabulka
`fix_sigma_e_vs_final_peaks_sdshock.csv` je definována jako jednotkový IRF
× posteriorní průměr SD (1-SD šok). Oprava F-01 vyžadovala pouze přepočet
IRF a postprocessingu, nikoli nový MCMC odhad.

Pozor na znaménko monetárního šoku u kalibrace/nohybrid: přes restriktivní
šok `interest_ = +1` je odpověď `interest` v t=1 záporná (calibrated
−0.4349; nohybrid −0.2269), protože endogenní reakce Taylorova pravidla na
pokles output gapu a inflace převáží přímý člen šoku (viz `Dynare/AUDIT.md`
6.3). Tyto IRF proto nelze škálovat přes počáteční reakci sazby na +25 bp
(záporný jmenovatel by otočil znaménko celé IRF); škálování přes
`interest(1)` se používá jen pro odhadované IRF s `interest(1) > 0`.
