# M6 — Historická šoková dekompozice ČR (handover pro Osobu 2)

Tento adresář obsahuje výstupy historické šokové dekompozice pro Českou
republiku podle `PLAN.md` (část 11.2), které připravila Osoba 3. Grafy a
interpretace výsledků pro paper patří Osobě 2; zde jsou k dispozici data,
technické grafy a popis metody.

## Metoda

- Model: finální M5 odhad ČR (`Dynare/CGG99_estimation.mod`), posteriorní
  průměry z `results/CZ/posterior_mean.csv` (kopie hodnot v
  `run_shock_decomposition.log`).
- Parametry byly nastaveny na posteriorní průměry M5:
  `lambda=0.0159138378`, `sigma_e=0.1610267839`, `rho_r=0.9013772314`,
  `phi_pi=1.027789251`, `phi_y=0.7213890927`, `sd_demand=0.6212470047`,
  `sd_supply=0.3644765218`, `sd_monetary=0.3260931937`.
- Použit byl Dynare 6.0 / GNU Octave 8.4.0, funkce `shock_decomposition`
  nad uloženými výsledky M5 (Kalmanův smoother při posteriorních
  průměrech). **Odhad M5 ani MCMC se znovu nespouštěl.**
- Vzorek: 2001Q1–2012Q4 (48 čtvrtletí).
- Dekompozice byla počítána přímo pro `outputgap` a `inflationq`;
  fallback přes `x`/`pi` (`inflationq = 4*pi`) nebyl potřeba. Případový
  fallback je v runneru implementován.
- Všechny tři šoky jsou v modelu sériově nekorelované; příspěvky jsou
  aditivní a jejich součet včetně počátečních podmínek přesně odpovídá
  `smoothed_total` (max chyba identity ~1e-16). Vzhledem k lineárnímu
  modelu a třem pozorovaným proměnným bez měřicí chyby je `smoothed_total`
  totožný s pozorovanými (centrovanými) daty z `cz_obs.csv`.

## Mapování sloupců / šoků

Sloupce v CSV odpovídají pořadí šoků v modelu:

| Sloupec / šok v CSV | Ekonomický výklad | Parametr v PLAN.md |
|---|---|---|
| `inflation_` | nabídkový (cost-push) šok | `sd_supply` |
| `demand_` | poptávkový šok | `sd_demand` |
| `interest_` | monetární šok | `sd_monetary` |
| `initial_conditions` | počáteční podmínky (stav na začátku vzorku) | — |
| `smoothed_total` | celková smoothed hodnota / pozorovaná proměnná | — |

Jednotky: `outputgap` v procentních bodech (odchylka HDP od trendu),
`inflationq` v procentních bodech ročně (anualizovaná inflace). Příspěvky
mají stejné jednotky a jsou aditivní.

## Soubory

| Soubor | Obsah |
|---|---|
| `shock_decomposition_long.csv` | dlouhý formát `date,variable,shock,contribution` (2 proměnné × 48 období × 5 složek = 480 řádků) |
| `shock_decomposition_outputgap.csv` | široká tabulka pro `outputgap`: `date,inflation_,demand_,interest_,initial_conditions,smoothed_total` |
| `shock_decomposition_inflationq.csv` | široká tabulka pro `inflationq`, stejné sloupce |
| `shock_decomposition.mat` | malý `.mat` (MAT v7) s maticí `z_selected` (2 × 5 × 48), daty, názvy proměnných/šoků a použitými posteriorními průměry |
| `graphs/hist_decomposition_outputgap.pdf/.png` | skládaný sloupcový graf příspěvků + černá čára celku pro `outputgap` |
| `graphs/hist_decomposition_inflationq.pdf/.png` | totéž pro `inflationq` |
| `graphs/hist_decomposition_combined.pdf/.png` | společný dvoupanelový graf obou proměnných |
| `run_shock_decomposition.log` | log běhu, použité posteriorní průměry, kontrola identity |
| `prepare_model.log` | log přípravy pomocných modelových funkcí (bez odhadu) |

## Reprodukce

Z kořene repozitáře (Octave nebo MATLAB, pokud je k dispozici Dynare):

```bash
octave --no-gui --eval "run('Dynare/run_shock_decomposition.m')"
octave --no-gui --eval "addpath('Dynare'); plot_hist_decomposition_cz"
octave --no-gui --eval "run('Dynare/test_shock_decomposition.m')"
```

Runner `Dynare/run_shock_decomposition.m` vytvoří dočasný `dynare_work`
adresář, vygeneruje z kanonické šablony pomocné modelové funkce s pevnými
posteriorními průměry (bez `estimation` bloku) a poté zavolá Dynare
`shock_decomposition` nad `results/CZ/CGG99_estimation_results.mat`.
Původní `results/CZ/CGG99_estimation_results.mat` ani finální odhad se
nemění.

## Poznámky pro Osobu 2

- Grafy v `graphs/` jsou technické výstupy připravené pro rychlou kontrolu
  a použití; finální styl/barvy do paperu lze převzít z nich nebo
  přegenerovat z CSV.
- Při interpretaci je vhodné sledovat zejména období krize 2008–2009 a
  následný vývoj inflace; všechny tři šoky i počáteční podmínky jsou
  exportovány odděleně.
- Pokud by bylo potřeba jiné řazení sloupců, jiné měřítko nebo graf pouze
  pro vybrané období, stačí pracovat s `shock_decomposition_*.csv`.
