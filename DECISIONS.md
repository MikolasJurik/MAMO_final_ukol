# Rozhodnutí a předpoklady

Rozhodnutí, která doplňují nebo zpřesňují PLAN.md: co, proč a s jakým dopadem.

| ID | Rozhodnutí | Stav |
|---|---|---|
| D1 | Datové skripty v Pythonu | platí |
| D2 | Všechna hlavní data z Eurostatu, cenový index HICP pro obě ekonomiky | odsouhlaseno týmem (doporučení poradce) |
| D3 | Tříměsíční sazby PRIBOR a EURIBOR místo repo sazby a MRO | odsouhlaseno týmem (doporučení poradce) |
| D4 | Okno HP filtru 2000Q1-2019Q4 | platí |
| D5 | Sezónní očištění HICP metodou X-13ARIMA-SEATS | platí |
| D6 | Formát vstupního CSV pro Dynare | ověřeno: `date` ve formátu `2001Q1` funguje v Dynare 6.0 / Octave 8.4, varianta bez data není potřeba |
| D7 | Odhad autokorelace: klasická ACF | platí i pro modelové momenty |
| D8 | Surová data zmrazena (vintage v `data_raw/download_log.json`) | platí |
| D9 | Známá omezení dat (do paperu) | zapracuje Osoba 2 do sekce Data |
| D10 | Data ČR i EA a text k nim dělá Osoba 2, kontroluje Osoba 4 | odsouhlaseno týmem |
| D11 | HDP eurozóny v pevném složení EA12, HICP v proměnlivém složení | odsouhlaseno týmem |
| D12 | Technické nastavení MCMC pro M4 / původní estimation-ready šablonu | platí pro M4 (archivováno jako `CGG99_estimation_m4_priorvar.mod`); finální M5 viz D14 |
| D13 | Schválená specifikace zobecněných priorů: u gamma/inv-gamma je `p3` dolní posun nosiče a horní hodnoty jsou referenční; beta má nosič `[p3,p4]` | schváleno týmem 2026-12-30; viz sekce D13 níže |
| D14 | Finální M5 varianta: `mode_compute=6`, `MCMC_jumping_covariance='hessian'`, `mh_replic=20000`, `mh_nblocks=2`, `mh_drop=0.2` | odsouhlaseno; výsledky v `results/CZ/` |
| D15 | Historická šoková dekompozice ČR (M6): posteriorní průměry M5, vzorek 2001Q1–2012Q4, přímá dekompozice `outputgap`/`inflationq`; fallback `x`/`pi` s `inflationq=4*pi`, případně variance decomposition | platí; výstupy v `results/CZ/historical_decomposition/` |
| D16 | Robustnost M7: bezhybridní kalibrace `theta=0`, `phi=0`; nový plný citlivostní odhad s fixním `sigma_e=6.25` a nastavením D14 (výstupy v `results/robustness/`); nepovinný vzorek 2019 vypuštěn | platí |
| D17 | Seed při odhadech M5 a citlivostním odhadu M7 nebyl explicitně nastaven; Dynare 6 použilo výchozí `DynareRandomStreams.seed=0` (Octave: generátor `state`); inicializační cyklus tento seed mutuje, takže MCMC bloky startovaly ze stavů odpovídajících seedům 1 a 3 | platí; opraveno po auditu F-02; dokumentováno v `README_REPLICATION.md` a `Dynare/AUDIT.md`; nový MCMC běh není potřeba |
| D18 | Normalizace IRF: Dynare `stoch_simul` vrací 1-SD šoky; všechny exportované `irfs.csv` se dělí posteriorním průměrem (resp. kalibrovaným) `stderr` daného šoku, takže představují jednotkové šoky; `*_peaks_sdshock.csv` = jednotkový IRF × posteriorní průměr SD | platí; opraveno po auditu F-01, bez nového MCMC běhu |
| D19 | EA odhad přebírá beze změny technické nastavení D14 ze sdílené šablony `CGG99_estimation.mod` (`mode_compute=6`, `hessian`, `mh_replic=20000`); liší se jen data a výstupní složka přes režim `final_ea` runneru | platí; sdílená šablona zůstává s `cz_obs.csv`, výsledky EA zakládá až běh Osoby 4 |
| D20 | Modelové momenty ČR jako přesné teoretické momenty (Python) místo simulace | navrhla Osoba 2, Osoba 4 potvrdí a použije stejný postup pro EA |

Starší verze (CPI z OECD, repo sazba, MRO, HDP eurozóny v proměnlivém složení) je v historii gitu do commitu `d5859fb`.

## D1 Datové skripty v Pythonu

`data_raw/download_data.py` (stažení), `data_transformed/transform_data.py` (transformace), `data_transformed/data_moments.py` (momenty, tabulka, grafy). Všechny zpracují obě ekonomiky stejným kódem. Testováno na Python 3.14, pandas 3.0, numpy 2.5, statsmodels 0.15, X-13ARIMA-SEATS 1.1 build 62.

## D2 Všechna hlavní data z Eurostatu

Poradce doporučil jeden společný zdroj. Tabulky: `namq_10_gdp` (HDP), `prc_hicp_midx` (HICP), `irt_st_m` (sazby). Důsledek pro ČR: místo národního CPI se používá HICP. ČNB má cíl definovaný na CPI, což je uvedeno v omezeních. Dříve použitá inflace z CPI koreluje s novou z HICP 0,98 (2001Q1-2012Q4).

Zvažovali jsme deflátor HDP, který Eurostat sezónně očištěný má. Pro ČR je ale velmi rozkolísaný (SD 3,93, autokorelace -0,14) a s inflací HICP koreluje jen 0,25, proto jej nepoužíváme.

## D3 Tříměsíční sazby PRIBOR a EURIBOR

Měsíční řady z `irt_st_m` (`int_rt=IRT_M3`), čtvrtletní hodnota je průměr tří měsíců. Čtvrtletní tabulka `irt_st_q` pro ČR končí v 2015Q1, proto se nepoužívá.

Tříměsíční sazba obsahuje očekávání a rizikovou prémii. Rozdíl proti sazbě centrální banky je v průměru 0,27 p.b. (ČR) a 0,13 p.b. (EA), nejvíc 1,13 p.b. v ČR (2008Q4) a 0,86 p.b. v EA (2008Q2). Korelace se sazbou centrální banky je 0,98 v obou ekonomikách. Repo sazba a MRO zůstávají jako kontrolní řada `interest_policy` v `xx_transformed_full.csv`, do odhadu nevstupují.

## D4 Okno HP filtru 2000Q1-2019Q4

Covidové roky by pohnuly trendem. Vzorek 2001Q1-2012Q4 leží uvnitř okna, což omezuje problém koncových bodů. Na začátku je rezerva jen čtyři čtvrtletí. Okno se mění konstantami `HP_START`, `HP_END` ve skriptu.

## D5 Sezónní očištění HICP metodou X-13ARIMA-SEATS

Eurostat sezónně očištěný HICP nepublikuje (HDP ano, sazby se neočišťují). Měsíční HICP proto pro obě ekonomiky očišťujeme stejně: okno 1999-10 až 2019-12, multiplikativní model, automatický výběr regARIMA modelu, automatická detekce odlehlých hodnot (AO, LS), dekompozice X-11, bez efektu pracovních dnů. Teprve z očištěného indexu se počítá čtvrtletní průměr a inflace.

| 2001Q1-2012Q4 | ČR bez očištění | ČR X-13 | ČR STL | EA bez očištění | EA X-13 | EA STL |
|---|---|---|---|---|---|---|
| SD inflace | 3,56 | 2,54 | 2,65 | 2,24 | 1,14 | 1,33 |
| Autokorelace lag 1 | 0,09 | 0,43 | 0,38 | -0,45 | 0,36 | 0,12 |
| p-hodnota F-testu sezónních dummy | 0,000 | 0,727 | - | 0,000 | 0,974 | - |

X-13 zvolil pro obě ekonomiky model (1 1 0)(0 1 1). V ČR označil jako odlehlou hodnotu posun úrovně v lednu 2008 (`LS2008.Jan`, t = 7,7), v EA nic. Odlehlé hodnoty zůstávají v očištěné řadě, jen neovlivňují sezónní faktory. Skok v lednu 2012 (DPH) označen nebyl, sezónní faktor pro leden je ale v letech 2004-2012 stabilní (1,0027 až 1,0033), takže do sezónnosti nepřešel.

Kontrola pro EA: oficiální sezónně očištěný HICP ECB (`ICP.M.U2.Y.000000.3.INX`) dává inflaci s korelací 0,90 vůči naší řadě. ECB očišťuje po složkách, řady proto nejsou totožné.

**Program X-13 není v repozitáři.** Pro nový běh `transform_data.py` stáhnout `x13as_ascii-v1-1-b62.zip` z https://www2.census.gov/software/x-13arima-seats/x13as/windows/program-archives/ a rozbalit do `tools/x13as/`. Na Linuxu a macOS nastavit cestu k binárce `x13as` v proměnné `X13PATH`. Pro práci s hotovými CSV není potřeba.

## D6 Formát vstupního CSV pro Dynare

`XX_obs.csv` má sloupce `date, outputgap, inflationq, interest`, datum ve formátu `2001Q1`. Načtení bylo ověřeno v Dynare 6.0 / Octave 8.4 v rámci M4 na `data_transformed/cz_obs.csv`: sloupec `date` funguje (48 pozorování, 3 pozorované proměnné v pořadí `outputgap, inflationq, interest`). Varianta bez sloupce `date` proto není potřeba. Stejný soubor a pravidlo platí pro EA.

## D12 Technické nastavení MCMC pro M4 / původní šablonu

Posteriorní mód odhadu ČR leží velmi blízko hranice determinacy (jedno eigenvalue v blízkosti qz kritéria), takže numerický Hessian v módu není pozitivně definitní (obsahuje NaN/Inf) a výchozí Dynare proposal covariance `'hessian'` selže při inicializaci MCMC. Pro **původní M4 estimation-ready šablonu** (nyní archivovanou jako `Dynare/CGG99_estimation_m4_priorvar.mod`) je proto nastaveno:

- `MCMC_jumping_covariance='prior_variance'`,
- `mh_init_scale_factor=0.1`,
- `mh_jscale=0.05`.

Ostatní nastavení podle PLAN.md zůstává (`mode_compute=4`, `mh_replic=20000`, `mh_nblocks=2`, `mh_drop=0.2`); krátký M4 test používá jen `mh_replic=1000`. Toto nastavení nemění model, rovnice ani priors; je technické pro inicializaci MCMC. Při M4 vyšla míra přijetí 18,4 % a 13,2 % a posteriorní průměry jsou uloženy v `results/CZ/m4_test/posterior_summary.csv`. **Finální M5 používá jiné technické nastavení podle D14.**

## D13 Schválená specifikace zobecněných priorů

Odhadované šablony zapisují priory ve tvaru `parametr, pdf, mean, sd, p3, p4`; pole INIT/LB/UB před tvarem rozdělení nejsou zadána (v `estim_params_` je `init=NaN`, `lb=-Inf`, `ub=+Inf`; startovní hodnoty jsou prior meany). Tým dne 2026-12-30 schválil tuto specifikaci jako definitivní:

- `gamma_pdf` a `inv_gamma_pdf`: `p3` posouvá nosič (hustota `f(x-p3)` na `[p3, Inf)`), hyperparametry se počítají z `mean-p3` a `sd`, takže střední hodnota a SD prioru zůstávají zadané `p1/p2`. Pravý ocas je záměrně volný; horní hodnoty uvedené u těchto rozdělení v PLAN.md jsou referenční rozsah, nikoli tvrdá mez posterioru.
- `beta_pdf` (`rho_r`): `p3/p4` jsou koncové body zobecněného beta rozdělení na `[0.30, 0.98]`; obě meze jsou skutečnou podporou rozdělení.
- MCMC návrhy Dynare omezuje na kvantily `prior_bounds(bayestopt_, prior_trunc=1e-10)` (výchozí `prior_trunc`); jde o kvantilové meze použité samplerem, nikoli o dodatečné meze z PLAN.md (u `sigma_e` je dolní kvantil 0.114).

Pole LB/UB před tvarem rozdělení se v Dynare používají pouze při hledání módu (před MCMC se meze přepočítají přes `prior_bounds`), proto nejsou definicí prioru. Původní znění D13 („Dynare neumí vynutit horní meze inv-gamma“) bylo věcně nesprávné a bylo tímto zněním nahrazeno. Revize nemění použitou implementaci ani výsledky: M5, `fix_sigma_e` i budoucí EA odhad odpovídají právě této schválené specifikaci, a proto **není nutný nový MCMC běh**.

Důsledek pro prezentaci výsledků: netvrdíme, že draws respektují horní hodnoty gamma/inv-gamma z tabulky. Ve `fix_sigma_e` je posteriorní průměr `sd_demand` = 5,69 přípustný v rámci schváleného volného pravého ocasu (viz D16). Platí stejně pro ČR i EA.

## D14 Finální M5 odhad ČR

Po pilotních bězích (`mode_compute=6`, `mh_replic=2000`) byla pro finální M5 schválena varianta:

- `mode_compute=6` (`gmhmaxlik`),
- `mh_replic=20000`, `mh_nblocks=2`, `mh_drop=0.2`,
- `MCMC_jumping_covariance='hessian'`,
- stejné priors a rovnice podle PLAN.md (schválené zobecněné priory podle D13).

Použitá šablona je `Dynare/CGG99_estimation.mod` (finální verze; kopie v `results/CZ/CGG99_estimation.mod`). Původní M4 varianta je archivována jako `Dynare/CGG99_estimation_m4_priorvar.mod`. Pilotní běhy (`mode_compute=6`, `mh_replic=2000`) nebyly archivovány (v repozitáři zůstaly jen pilotní šablony v `Dynare/`); důvod přechodu z `mode_compute=4` viz D12 (Hessian v módu není pozitivně definitní). Finální mód je doložen uloženým `results/CZ/CGG99_estimation_mode.mat` (`fval=200.789361`, shodné s `estimation.log`; matice `hh` uložená při `mode_compute=6` je inverzí odhadnuté posteriorní kovariance (`inv(PostVariance)`, `gmhmaxlik.m:117`), proto je pozitivně definitní konstrukcí odhadu (min. vlastní číslo 11.63); sama o sobě neprokazuje negativní definitnost skutečného Hessianu log-posterioru). Finální běh konvergoval podle dohodnutých hranic (acceptance 0,336/0,311, split R-hat max 1,022, ESS min 233, Geweke 1/16 párů) a výsledky jsou v `results/CZ/`.

## D7 Odhad autokorelace: klasická ACF

$\sum_t (x_t-\bar x)(x_{t-1}-\bar x) / \sum_t (x_t-\bar x)^2$, funkce `acf1` v `data_moments.py`. Odpovídá populační autokorelaci, kterou vrací Dynare. `pandas.Series.autocorr()` počítá Pearsonovu korelaci dvou posunutých podvzorků a u řad s trendem vychází výš. **Pro modelové momenty ze simulace se musí použít stejná funkce**, pro ČR i EA.

## D8 Surová data zmrazena

`download_data.py` při spuštění surové CSV přepíše a Eurostat HDP průběžně reviduje. Pro replikaci se používají uložené CSV a skript se znovu nespouští. Skript ověřuje, že Eurostat vrátil právě jednu řadu.

## D9 Známá omezení dat

1. HP filtr i X-13 jsou dvoustranné, hodnoty ve vzorku částečně využívají data z let 2013-2019.
2. Průměrná reálná sazba ve vzorku je zhruba 0,3 % (ČR) a 0,4 % (EA) ročně, kdežto $\beta = 0{,}9913$ implikuje 3,5 %. Model pracuje s odchylkami, odhad to neovlivní.
3. 3M sazby obsahují rizikovou prémii (D3), model ji může vyložit jako monetární šok.
4. HICP není cílový index ČNB (D2).
5. HDP a HICP eurozóny mají jiné složení (D11).

## D10 Data dělá Osoba 2, kontroluje Osoba 4

PLAN.md původně svěřil data EA Osobě 4. Připravila je Osoba 2 stejným skriptem jako pro ČR a píše i společný text o datech. Osoba 4 kontroluje obě datové sady i text.

## D11 HDP eurozóny v pevném složení EA12

Řada HDP za eurozónu v proměnlivém složení (`geo=EA`) obsahuje v úrovních skoky při vstupu nových zemí: v 2001Q1 (Řecko) rostla o 3,02 % místo 1,07 %, menší skoky jsou v letech 2007, 2008, 2009 a 2011. HP filtr by je vyložil jako cyklus (mezera výstupu v 2001Q1 1,89 % místo 1,04 %). Proto se používá pevné složení EA12, tedy země, které měly euro po celý vzorek 2001-2012. S EA19 je mezera výstupu prakticky totožná (korelace 0,9999).

HICP zůstává v proměnlivém složení (`geo=EA`): index je řetězený, vstup země v něm skok nevytváří (měsíční změny se od pevného složení EA19 liší nejvýš o 0,05 p.b.) a na tomto agregátu má ECB definovaný inflační cíl.

## D15 Historická šoková dekompozice ČR (M6)

Historická šoková dekompozice ČR se podle `PLAN.md` (část 11.2) spouští při **posteriorních průměrech finálního M5** z `results/CZ/posterior_mean.csv` na vzorku 2001Q1–2012Q4 (48 čtvrtletí). Dynare 6.0 / Octave 8.4 při volání `shock_decomposition` nad uloženými výsledky M5 přepočítá Kalmanův smoother při posteriorních průměrech; **M5 odhad ani MCMC se znovu nespouští**.

Proměnné `outputgap` a `inflationq` jsou v modelu endogenní pomocné proměnné a Dynare 6.0 je umí dekomponovat přímo (ověřeno; fallback přes `x`/`pi` s přepočtem `inflationq = 4*pi` je v runneru připraven). Výstupy jsou uloženy v `results/CZ/historical_decomposition/` (dlouhý a široké CSV, `.mat`, technické grafy v `graphs/` a handover `README_HANDOVER.md` pro Osobu 2). Grafy a interpretaci výsledků pro paper zpracovává Osoba 2.

## D16 Robustnost M7

Podle `PLAN.md` části 11.3 se počítají dvě varianty. Nepovinný rozšířený vzorek do roku 2019 byl z `PLAN.md` na pokyn zadavatele vypuštěn.

1. **Baseline bez hybridních členů:** kalibrovaná kopie `Dynare/CGG99_calibrated_nohybrid.mod` s `theta=0`, `phi=0`, ostatní rovnice a kalibrace beze změny. Srovnání IRF a momentů s hybridní kalibrací (`results/calibrated/`) je v `results/robustness/hybrid_vs_nohybrid_*.csv`; BK podmínka je splněna.
2. **Fixní `sigma_e=6.25`:** nový plný citlivostní odhad (`Dynare/CGG99_estimation_fix_sigma_e.mod`; 7 odhadovaných parametrů) s nastavením shodným s D14 (`mode_compute=6`, `MCMC_jumping_covariance='hessian'`, `mh_replic=20000`, `mh_nblocks=2`, `mh_drop=0.2`), výsledky v `results/robustness/fix_sigma_e/`. Konvergenční kontrola PASS (acceptance 0,357/0,350, split R-hat max 1,0045, ESS min 683,1, Geweke 1/14 párů). Srovnání s finálním M5 (posteriorní statistiky, IRF vrcholy při jednotkových a SD šocích) je v `results/robustness/fix_sigma_e_vs_final_*.csv`; posteriorní `sd_demand` = 5,69 je přípustný v rámci schváleného volného pravého ocasu zobecněného inv-gamma prioru (D13), což je třeba v interpretaci uvést jako vlastnost zvolené specifikace. Normalizace IRF: jednotkové šoky; doplňkově posteriorní SD šoky (upřesněno v D18). Grafy a handover v `results/robustness/`.

## D17 Náhodný generátor a seed při odhadech

Finální M5 odhad ČR ani citlivostní odhad s fixním `sigma_e=6.25` neměly v `.mod` ani v `Dynare/run_estimation.m` explicitně zadaný seed. Dynare 6.0 použilo výchozí nastavení (`set_dynare_seed('default')`): `DynareRandomStreams.seed = 0`, v GNU Octave 8.4.0 generátor `state`. MCMC inicializační cyklus (`posterior_sampler_initialization.m:299`) však volá `set_dynare_seed_local_options(options_, options_.DynareRandomStreams.seed+j)`, která hodnotu `options_.DynareRandomStreams.seed` přepisuje na právě zvolený seed. První blok proto startoval ze seedu `0+1=1` (čímž se hodnota změnila na 1) a druhý blok ze seedu `1+2=3`, nikoli 2. Zaznamenané počáteční stavy RNG `record.InitialSeeds` v souborech `metropolis/CGG99_estimation_mh_history_0.mat` odpovídají seedům 1 a 3 (blok 1 seedu 1, blok 2 seedu 3); bitovou shodu těchto stavů se stavy generovanými v GNU Octave 8.4.0 po nastavení seedu 1 a 3 ověřují `Dynare/test_m5.m` a `Dynare/test_latex_section.m`. Přesná reprodukce stejných draws je vázaná na prostředí GNU Octave 8.4.0 + Dynare 6.0; v MATLABu se výchozí generátor (`mt19937ar`) liší, takže výsledky jsou statisticky shodné, nikoli bitově identické. Dokumentováno v `README_REPLICATION.md` a `Dynare/AUDIT.md`; nový MCMC běh nebyl kvůli dokumentaci seedu spouštěn.

## D18 Normalizace IRF na jednotkové šoky

Dynare `stoch_simul` vrací IRF na šok o velikosti jedné směrodatné odchylky (`stderr` z bloku `shocks`). Původní export proto u `results/robustness/final_m5/irfs.csv`, `results/robustness/fix_sigma_e/irfs.csv`, `results/calibrated/irfs.csv` a `results/robustness/nohybrid/irfs.csv` obsahoval 1-SD šoky, přestože byl označen jako jednotkové; skript `Dynare/compare_fix_sigma_e.m` navíc tyto IRF násobil posteriorní SD ještě jednou, takže `fix_sigma_e_vs_final_peaks_sdshock.csv` odpovídal faktoru `sd^2` místo `sd` (auditní zjištění F-01).

Oprava: všechny exportované `irfs.csv` jsou při zápisu normalizovány na jednotkové šoky dělením `stderr` daného šoku (`Dynare/run_calibrated.m` a `Dynare/run_robustness_nohybrid.m` podle `sqrt(diag(M_.Sigma_e))`; `Dynare/compute_posterior_mean_irfs.m` podle posteriorních průměrů `sd_demand`, `sd_supply`, `sd_monetary`). Tabulka `*_peaks_sdshock.csv` je definována jako jednotkový IRF × posteriorní průměr SD, tedy správně 1-SD šok. Oprava vyžaduje pouze přepočet krátkých IRF běhů a postprocessingu, nikoli nový MCMC odhad. Regresní kontroly jsou v `Dynare/test_m1.m` a `Dynare/test_robustness.m`.

## D19 Technické nastavení EA odhadu

Šablona `Dynare/CGG99_estimation.mod` je jediná estimation-ready šablona pro ČR i EA a její `estimation` blok už obsahuje finální nastavení D14 (`mode_compute=6`, `MCMC_jumping_covariance='hessian'`, `mh_replic=20000`, `mh_nblocks=2`, `mh_drop=0.2`). EA odhad proto toto nastavení přebírá beze změny, aby byl srovnatelný s finálním M5 ČR (kritérium M5 v PLAN.md). Režim `final_ea` v `Dynare/run_estimation.m` mění jen datový soubor a výstupní složku: `datafile` přepisuje na `ea_obs.csv` pouze v dočasné pracovní kopii `.mod` a ukládá do `results/EA/`. Sdílená šablona zůstává s `cz_obs.csv` a pro EA se nemění; CZ režim `final` se pro EA nepoužívá. Samotný EA odhad (včetně založení `results/EA/`) zůstává úkolem Osoby 4; toto rozhodnutí žádný EA běh nespouští.

## D20 Modelové momenty: teoretické místo simulovaných

PLAN.md (část 11.1) počítá s nepodmíněnou simulací. Model je lineární, proto nepodmíněné momenty spočítáme přesně z Ljapunovovy rovnice; výsledek nezávisí na seedu ani počtu replikací a dlouhá simulace k němu konverguje. Skript `results/CZ/moments/model_moments_cz.py` používá posteriorní průměry M5 a řešení ověřuje proti uloženým výstupům Dynare 6.0 (směrodatné odchylky a IRF, tolerance 1e-6).

Data mají jen 48 čtvrtletí, takže se od teoretických momentů mohou lišit i náhodou. Tabulka proto uvádí i 5. až 95. percentil momentů na simulovaných vzorcích stejné délky (20 000 replikací, seed 2012), počítaných stejnými odhady jako u dat (D7). Pásmo nezahrnuje nejistotu odhadu parametrů. Srovnatelnost vyžaduje stejný postup pro EA.
