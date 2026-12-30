# Handover — sekce paperu „Odhad ČR a diagnostika“

Tento adresář obsahuje hotový fragment sekce paperu pro Osobu 3 a jeho
automaticky generované tabulky a grafy. Sekce je určena k vložení do
paperu; finální `paper.tex` sestavuje Osoba 4.

## Soubory

| Soubor | Obsah |
|---|---|
| `odhad_cr_diagnostika.tex` | Hlavní fragment sekce s nadpisem `\section{Odhad ČR a diagnostika}`. |
| `odhad_cr_diagnostika_standalone.tex` | Samostatný wrapper pro testovací překlad celé sekce (není určen k vkládání do paperu). |
| `garfield.sty` | Kopie stylu ze šablony pro samostatný překlad wrapperu. |
| `priors_cr.tex` | Tabulka použitých prior rozdělení ČR. |
| `posterior_cr.tex` | Tabulka posteriorních statistik ČR (M5). |
| `diagnostika_cr.tex` | Tabulka konvergenční diagnostiky a zamítnutých kandidátů. |
| `figures/prior_posterior.pdf` | Prior vs. posteriorní hustoty. |
| `figures/trace_plots.pdf` | Trace grafy MCMC. |
| `figures/control_plots.pdf` | Kontrolní grafy průběhu MCMC. |
| `figures/brooks_gelman_multivariate.pdf` | Multivariátní Brooks–Gelman. |
| `figures/brooks_gelman_univariate_1.pdf` | Univariátní Brooks–Gelman, část 1. |
| `figures/brooks_gelman_univariate_2.pdf` | Univariátní Brooks–Gelman, část 2. |

Tabulky jsou generované skriptem `Dynare/make_cz_latex_tables.m` z výstupů v
`results/CZ/`. Ruční úpravy generovaných tabulek nejsou doporučené; při
změně vstupů spusťte z kořene repozitáře:

```bash
octave --no-gui --eval "addpath('Dynare'); make_cz_latex_tables()"
```

## Vložení do paperu

Fragment používá relativní cesty `figures/...` a `\input{...}` pro tabulky.
Při integraci do kořene paperu proto:

1. Zkopírujte `odhad_cr_diagnostika.tex`, `priors_cr.tex`,
   `posterior_cr.tex` a `diagnostika_cr.tex` vedle `paper.tex` (nebo je
   vložte přímo do paperu).
2. Zkopírujte PDF z `figures/` do adresáře `figures/` v kořeni paperu
   (případně upravte prefix `figures/` na váš adresář s obrázky).
3. Vložte `\input{odhad_cr_diagnostika}` na místo sekce o odhadu ČR
   (podle struktury paperu, pravděpodobně do části „Kalibrace, priors a
   odhad“).
4. Zkontrolujte, že `paper.tex` má v preambuli balíčky ze šablony
   `sablona/sablona.tex` (zejména `amsmath` a `graphicx`; tabulky
   používají základní `tabular`, nikoli `booktabs`).

Použité labely:

- `sec:odhad-cr`
- `eq:taylor-cr`
- `tab:priors-cr`, `tab:diagnostika-cr`, `tab:posterior-cr`
- `fig:prior-posterior-cr`, `fig:trace-cr`, `fig:control-cr`,
  `fig:bg-multivariate-cr`, `fig:bg-univariate-1-cr`,
  `fig:bg-univariate-2-cr`

## Zdroje čísel a poznámky

- Všechna čísla pocházejí z finálního M5 odhadu ČR (`results/CZ/`) a
  citlivostního odhadu M7 s fixním `sigma_e=6.25`
  (`results/robustness/fix_sigma_e/`).
- Seed nebyl explicitně nastaven; Dynare 6 použilo výchozí
  `DynareRandomStreams.seed=0` (Octave generátor `state`, bloky startovaly
  ze seedů 1 a 2). Podrobnosti jsou v `README_REPLICATION.md`, D17 a v
  `Dynare/AUDIT.md`.
- Měkké horní meze `inv_gamma_pdf` podle D13 a citlivostní varianta
  s fixním `sigma_e=6.25` podle D16 jsou v sekci výslovně zmíněny.
- Finální M5 nevyžadoval fallback; fixní `sigma_e=6.25` je pouze
  citlivostní kontrola M7, nikoli finální odhad.
- Sekce je čistě ČR. Srovnání posteriorních intervalů ČR a EA musí doplnit
  Osoba 4 až po dokončení EA odhadu; nedělejte z těchto čísel závěry o
  statistické významnosti rozdílů mezi ekonomikami.

## Překlad

Původní soubory `odhad_cr_diagnostika.tex`, `priors_cr.tex`,
`posterior_cr.tex` a `diagnostika_cr.tex` jsou fragmenty určené k vložení
přes `\input` do `paper.tex`; samostatně je překládat nelze. Pro testovací
překlad celé sekce slouží `odhad_cr_diagnostika_standalone.tex`, který
obsahuje `\documentclass`, preambuli ze šablony a `\input` hlavního
fragmentu. `garfield.sty` je kvůli tomu zkopírovaný přímo v tomto
adresáři.

Z adresáře `results/CZ/latex` spusťte:

```bash
pdflatex odhad_cr_diagnostika_standalone.tex
pdflatex odhad_cr_diagnostika_standalone.tex
```

Wrapper byl takto testovně přeložen přes `pdflatex` (TeX Live 2023):
PDF mělo 7 stran, překlad proběhl bez chyb a bez overfull boxů. Při
finálním překladu paperu je potřeba dvakrát spustit `pdflatex` kvůli
křížovým odkazům.

## Testy

Hodnoty v tabulkách a textu, synchronizaci s generátorem, interpretační
tvrzení, existenci vstupů/obrazků a překlad wrapperu ověřuje:

```bash
octave --no-gui --eval "addpath('Dynare'); test_latex_section()"
```

Úspěšný výstup končí `ALL TESTS PASSED (LaTeX section)`.
