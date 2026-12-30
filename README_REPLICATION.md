# Replikace projektu — technické poznámky

Tento soubor dokumentuje technické předpoklady a nastavení potřebná pro
reprodukci výpočtů. Podrobný audit modelu a výsledky jsou v
`Dynare/AUDIT.md`, rozhodnutí v `DECISIONS.md` a dílčí předávací poznámky v
`results/CZ/historical_decomposition/README_HANDOVER.md` a
`results/robustness/README_ROBUSTNESS.md`.

## Prostředí

Výpočty Dynare byly provedeny v **GNU Octave 8.4.0** s **Dynare 6.0**
(headless, bez MATLABu). Datové skripty používají Python; konkrétní verze
jsou uvedeny v `DECISIONS.md` (D1).

## Náhodný generátor a seed (M5 a citlivostní odhad M7)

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

MCMC inicializace v Dynare 6 nastavuje pro jednotlivé bloky seed
`DynareRandomStreams.seed + j`. Při dvou blocích (`mh_nblocks=2`) tedy
řetězce startovaly ze stavů odpovídajících seedům 1 a 2. Počáteční stavy
jsou zaznamenané v `record.InitialSeeds` v souborech:

- `results/CZ/metropolis/CGG99_estimation_mh_history_0.mat`,
- `results/robustness/fix_sigma_e/metropolis/CGG99_estimation_mh_history_0.mat`.

Přesná reprodukce stejných MCMC draws je proto vázaná na stejné prostředí
GNU Octave 8.4.0 + Dynare 6.0. V MATLABu Dynare při výchozím nastavení
používá generátor `mt19937ar`, takže výsledky budou statisticky shodné,
nikoli však bitově identické. Kvůli dokumentaci seedu nebyl spouštěn nový
MCMC běh; stávající výsledky M5 i citlivostního odhadu M7 zůstávají platné.
