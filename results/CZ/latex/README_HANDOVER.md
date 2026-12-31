# Handover — sekce a příloha paperu pro Osobu 3

Tento adresář obsahuje hotový fragment sekce paperu „Odhad ČR a
diagnostika“, fragment technické replikační přílohy a jejich automaticky
generované tabulky a grafy. Soubory jsou určeny k vložení do paperu;
finální `paper.tex` sestavuje Osoba 4.

## Soubory

| Soubor | Obsah |
|---|---|
| `odhad_cr_diagnostika.tex` | Hlavní fragment sekce s nadpisem `\section{Odhad ČR a diagnostika}`. |
| `odhad_cr_diagnostika_standalone.tex` | Samostatný wrapper pro testovací překlad celé sekce (není určen k vkládání do paperu). |
| `replication_appendix.tex` | Fragment technické části replikační přílohy pro vložení do sekce `Přílohy`. |
| `replication_appendix_standalone.tex` | Samostatný wrapper pro testovací překlad replikační přílohy. |
| `garfield.sty` | Kopie stylu ze šablony pro samostatný překlad wrapperů. |
| `priors_cr.tex` | Tabulka použitých prior rozdělení ČR. |
| `posterior_cr.tex` | Tabulka posteriorních statistik ČR (M5). |
| `diagnostika_cr.tex` | Tabulka konvergenční diagnostiky M5. |
| `figures/prior_posterior.pdf` | Prior vs. posteriorní hustoty. |
| `figures/trace_plots.pdf` | Trace grafy MCMC. |
| `figures/control_plots.pdf` | Kontrolní grafy průběhu MCMC. |
| `figures/brooks_gelman_multivariate.pdf` | Multivariátní Brooks–Gelman. |
| `figures/brooks_gelman_univariate_1.pdf` | Univariátní Brooks–Gelman, část 1. |
| `figures/brooks_gelman_univariate_2.pdf` | Univariátní Brooks–Gelman, část 2. |

Brooks–Gelmanovy grafy generuje `Dynare/plot_brooks_gelman.m` do
`results/CZ/graphs/` (PDF i PNG); PDF kopie v `figures/` slouží pro překlad
této LaTeX sekce a po novém běhu M5 je třeba je z `results/CZ/graphs/`
aktualizovat. Tabulky jsou generované skriptem
`Dynare/make_cz_latex_tables.m` z výstupů v `results/CZ/`. Ruční úpravy generovaných tabulek nejsou doporučené; při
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
5. Pro replikační přílohu vložte `\input{replication_appendix}` do sekce
   `\section{Přílohy}` (fragment má vlastní `\subsection{Technická
   replikace}`). Místa označená `DOPLNIT – Osoba 2/4` musí před finálním
   překladem doplnit příslušné osoby.

Použité labely:

- `sec:odhad-cr`, `eq:taylor-cr`
- `tab:priors-cr`, `tab:diagnostika-cr`, `tab:posterior-cr`
- `fig:prior-posterior-cr`, `fig:trace-cr`, `fig:control-cr`,
  `fig:bg-multivariate-cr`, `fig:bg-univariate-1-cr`,
  `fig:bg-univariate-2-cr`
- `app:replication`, `eq:lr-policy-replication`

## Replikační příloha

`replication_appendix.tex` obsahuje prostředí a verze, postup extrakce
parametrů z `NK_CGG99_results.mat`, pořadí replikačních kroků, náhodné
generátory a seznam souborů. Obsah vychází z `README_REPLICATION.md` a
`Dynare/AUDIT.md`.

Výslovně označená místa k doplnění:

- **DOPLNIT – Osoba 2:** české modelové momenty, skript, počet replikací,
  seed a výstupní soubor.
- **DOPLNIT – Osoba 4:** EA odhad a EA modelové momenty, finální
  srovnávací výstupy, finální `paper.tex`, začlenění přílohy a finální
  prezentace/ZIP.

## Zdroje čísel a poznámky

- Všechna čísla pocházejí z finálního M5 odhadu ČR (`results/CZ/`) a
  citlivostního odhadu M7 s fixním `sigma_e=6.25`
  (`results/robustness/fix_sigma_e/`).
- Seed nebyl explicitně nastaven; Dynare 6 použilo výchozí
  `DynareRandomStreams.seed=0` (Octave generátor `state`). Inicializační
  cyklus seed mutuje, takže bloky startovaly ze seedů 1 a 3. Podrobnosti
  jsou v `README_REPLICATION.md`, D17 a v `Dynare/AUDIT.md`.
- Podle schválené specifikace D13 jsou priory zobecněné: u gamma/inv-gamma
  je horní hodnota pouze referenční a pravý ocas je volný. Citlivostní
  odhad s fixním `sigma_e=6.25` podle D16 je v sekci výslovně zmíněn.
- Finální M5 nevyžadoval fallback; fixní `sigma_e=6.25` je pouze
  citlivostní kontrola M7, nikoli finální odhad.
- Sekce je čistě ČR. Srovnání posteriorních intervalů ČR a EA musí doplnit
  Osoba 4 až po dokončení EA odhadu; nedělejte z těchto čísel závěry o
  statistické významnosti rozdílů mezi ekonomikami.

## Překlad

Původní soubory `odhad_cr_diagnostika.tex`, `priors_cr.tex`,
`posterior_cr.tex`, `diagnostika_cr.tex` a `replication_appendix.tex`
jsou fragmenty určené k vložení přes `\input` do `paper.tex`; samostatně
je překládat nelze. Pro testovací překlad slouží
`odhad_cr_diagnostika_standalone.tex` a
`replication_appendix_standalone.tex`, které obsahují `\documentclass`,
preambuli ze šablony a `\input` příslušného fragmentu. `garfield.sty` je
kvůli tomu zkopírovaný přímo v tomto adresáři.

Z adresáře `results/CZ/latex` spusťte:

```bash
pdflatex odhad_cr_diagnostika_standalone.tex
pdflatex odhad_cr_diagnostika_standalone.tex
pdflatex replication_appendix_standalone.tex
pdflatex replication_appendix_standalone.tex
```

Oba wrappery byly takto testovně přeloženy přes `pdflatex` (TeX Live
2023): překlad proběhl bez chyb. Při finálním překladu paperu je potřeba
dvakrát spustit `pdflatex` kvůli křížovým odkazům. Uložené testovací PDF
`odhad_cr_diagnostika_standalone.pdf` je po změně zdrojového fragmentu
nebo tabulek nutné přegenerovat; při překladu v dočasném adresáři stačí
zpět zkopírovat pouze PDF, aby v tomto adresáři nezůstaly `.aux`, `.log`
ani `.out`.

## Testy

Hodnoty v tabulkách a textu, synchronizaci s generátorem, interpretační
tvrzení, existenci vstupů/obrazků, překlad obou wrapperů a povinné sekce
replikační dokumentace ověřuje:

```bash
octave --no-gui --eval "addpath('Dynare'); test_latex_section()"
```

Úspěšný výstup končí `ALL TESTS PASSED (LaTeX section)`.
