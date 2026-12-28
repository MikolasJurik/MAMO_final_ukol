
# Guide k obhajobě tezí — NK_CGG99 (ČR vs. eurozóna)

> [!abstract] Co je a co není tahle obhajoba
> Toto je **obhajoba tezí**: obhajujete *záměr, otázku, model a plán řešení* projektu, podle struktury vzorové prezentace [[MAMO_TEZE.pdf]].
> Neobhajujete výsledky — žádná data, odhad, log-linearizace ani odvození zatím neexistují a v prezentaci se netvrdí, že ano.
> Vše ostatní (FOC, log-linearizace, data, odhad, IRF, momenty) je až další fáze projektu podle [[PLAN]] a na slidu „Metody řešení“ se uvádí v **budoucím čase**.

## 0. Rychlý přehled souborů

| Soubor | K čemu slouží |
|---|---|
| `prezentace/prez.pptx` | **hlavní prezentace (9 slidů)** — s touto verzí se pracuje, má poznámky řečníka |
| `prezentace/MAMO_TEZE.pdf` | vzorová prezentace — určuje *obsahovou* strukturu (ne grafiku) |
| [[PLAN]] | zmrazené zadání projektu: otázka, rozdělení rolí, kroky, banka dotazů |
| [[smaz]] | podmínky obhajoby tezí (účast, čas, přínos každého člena) |
| `Clarida.pdf` | Clarida–Galí–Gertler (1999) — povinný zdroj modelu |
| `NK_CGG99/NK_CGG99.mod` | dodaný Dynare model; rovnice na slidu 7 jsou odtud |



## 1. Podmínky zadání ([[smaz]]) a kde jsou splněny

- [ ] **Nadpoloviční účast týmu.** Nepřítomný člen s doloženým důvodem dodá **1 stranu A4** o svém přínosu.
- [ ] **Každý přítomný přednese aktivně vlastní část** a umí odpovídat i na dotazy k částem ostatních — neučit se jen „svůj“ blok.
- [ ] **Čas rozdělen rovnoměrně:** 4 obhájci × 2,5 min = 10:00 (viz kap. 2).
- [ ] **Délka cca 10 min + diskuze 5–10 min.**
- [ ] **Každý jasně specifikuje svůj přínos** — tabulka na titulním slidu + první věta každého bloku (šablony v kap. 3).

> [!warning] Chybějící záložní slide — rozhodněte předem
> V `prez.pptx` byl ze vzoru převzatý slide „Podmínky splnění tezí“ odstraněn (prezentace končí poděkováním, slide 9).
> Poznámka řečníka na slidu 1 přitom odkazuje na „přehled přínosů na posledním slidu“, který tam už není.
> **Před obhajobou buď** přidejte slide s podmínkami a přínosy jako zálohu za slide 9 (nepřednáší se, jen pro organizační dotaz), **nebo** buďte připraveni podmínky a přínosy říct zpaměti. Nenechávejte to na improvizaci.

## 2. Časování a rozdělení obhájců

Celkem **10:00**, tempo cca 120–130 slov/min ⇒ na blok 2:30 připadá zhruba 300–330 slov. Čas obhájce je uveden na každém slidu vpravo nahoře — hlídejte si svou hranici, další člověk navazuje přesně v ní.

| Čas | Obhájce | Slidy | Obsah |
|---|---|---|---|
| 0:00–0:30 | Osoba 1 — teorie a model | 1 | Titul, tým, pravidlo 4×2:30 |
| 0:30–1:30 | Osoba 1 | 2 | Cíl práce |
| 1:30–2:30 | Osoba 1 | 3 | Motivace |
| 2:30–3:45 | Osoba 2 — data ČR | 4 | Motivace II |
| 3:45–5:00 | Osoba 2 | 5 | Model (výchozí práce) |
| 5:00–6:10 | Osoba 3 — Dynare a odhad ČR | 6 | Model II – struktura (schéma) |
| 6:10–7:30 | Osoba 3 | 7 | Model III – domácnosti a firmy (rovnice) |
| 7:30–9:20 | Osoba 4 — eurozóna, výsledky a integrace | 8 | Metody řešení |
| 9:20–10:00 | Osoba 4 | 9 | Poděkování + pozvánka k diskuzi |

Přechodové věty (říct nahlas, nezdržují čas):

1. Osoba 1 → 2: „Po cíli a motivaci vysvětlí kolegyně/kolega, proč obě ekonomiky srovnáváme stejným modelem a obdobím.“
2. Osoba 2 → 3: „Na motivaci navazuje samotný model — jeho strukturu představí kolega zajišťující Dynare implementaci.“
3. Osoba 3 → 4: „Rovnice jsou na stole; jak je v další fázi použijeme na datech obou ekonomik, uzavře kolega zodpovědný za eurozónu a integraci.“

## 3. Krok za krokem — slide po slidu

Poznámky řečníka jsou uloženy přímo v `prez.pptx` (Presenter View / zobrazení Poznámky). Níže je rozepsané, co říct navíc ke každému slidu, čemu se vyhnout a jaká je vazba na vzor.

### Slide 1 — Titulní slide (Osoba 1, 0:00–0:30)

- **Říct:** název práce (reakce na monetární, poptávkový a nabídkový šok v ČR a eurozóně v hybridním modelu CGG99), že obhajoba trvá 10 minut ve čtyřech blocích a každý představí svou roli.
- **Neříkat:** obsah, výsledky ani strukturu práce — na to je zbytek času.
- **Před obhajobou:** nahradit `[Jméno]` u všech čtyř osob skutečnými jmény. Tabulka rolí na tomto slidu je první splnění podmínky „každý specifikuje přínos“.

### Slide 2 — Cíl práce (Osoba 1, 0:30–1:30)

- **Říct:** přečíst čtyři cíle v infinitivu (porovnat reakce → vysvětlit rozdíly → ověřit Taylorův princip → formulovat závěry). Jednou větou podtrhnout, že jde o teze k ověření v další fázi, ne o dosažené výsledky.
- **Vzor:** stejný formát jako „Cíl práce“ ve vzoru — úvodní věta + tři až čtyři infinitivové odrážky.
- **Odpověď na možnou otázku „proč zrovna tyto tři proměnné a tři šoky“:** jsou to pozorovatelné proměnné a šoky zmrazeného zadání projektu ([[PLAN]], oddíl 0); zbytek je další fáze.

### Slide 3 — Motivace (Osoba 1, 1:30–2:30)

- **Říct:** institucionální rozdíl (ČNB samostatně vs. ECB jednotně pro eurozónu), stejné typy šoků v obou ekonomikách, nejistota ohledně síly a rychlosti přenosu impulsu.
- **Neříkat:** žádná data, žádné grafy, žádná čísla z dat. Motivace je čistě ekonomicko-institucionální.
- **Konec bloku Osoby 1:** předat slovo větou z kap. 2.

### Slide 4 — Motivace II (Osoba 2, 2:30–3:45)

- **Začít přínosem:** „Můj přínos v projektu: data ČR a jejich transformace; tady obhajuji premise srovnatelnosti obou ekonomik.“
- **Říct:** stejný model ⇒ rozdíly patří ekonomice, ne specifikaci; hybridní rozšíření zachycuje setrvačnost, kterou čistě dopředný model nemá; společné období 2001Q1–2012Q4 převážně předchází nulové dolní mezi a kurzovému závazku ČNB (2013–2017).
- **Vzor:** analogie slidu „Motivace II“ — proč se otázkou zabývat, i když se na první pohled „nic nemění“.

### Slide 5 — Model (výchozí práce) (Osoba 2, 3:45–5:00)

- **Říct:** jen tři výchozí práce, u každé jednou větou proč: CGG (1999) včetně hybridního rozšíření ze sekce 6; MacroMod NK_CGG99 jako dodaný Dynare soubor; Rotemberg–Woodford (1997) jako kalibrační základ MacroMod verze.
- **Neříkat:** žádný popis odhadu, priors ani dat — to je další fáze.
- **Vzor:** přesná kopie formátu slidu „Model“ ve vzoru (seznam prací).

### Slide 6 — Model II – struktura (Osoba 3, 5:00–6:10)

- **Začít přínosem:** „Můj přínos: audit a technická stránka modelu v Dynare.“
- **Říct:** projít schéma zleva doprava — domácnosti (Eulerova podmínka → IS), firmy (Calvo rigidita → Phillipsova křivka), centrální banka (Taylorovo pravidlo); pod schématem tři šoky a jejich místo v modelu. U zpětné vazby říct, že domácnosti reagují na **reálnou** sazbu (nominální sazba minus očekávaná inflace).
- **Neříkat:** žádné rovnice — slide je záměrně jen schéma, stejně jako „Figure 1“ ve vzoru.
- **Pozor:** směry šipek jsou schematické zjednodušení přenosu (mezera výstupu → inflace → reakce sazby → zpět k domácnostem); při dotazu stačí říct, že jde o schéma vazeb tří rovnic, které následují na dalším slidu.

### Slide 7 — Model III – domácnosti a firmy (Osoba 3, 6:10–7:30)

Toto je jediný slide s rovnicemi — odpovídá vzorovému slidu „Model III – sektor netrpělivých domácností“, který uvádí hotové rovnice jednoho sektoru. Hloubka je stejná: **hotové výchozí rovnice, žádné odvození.**

- **Rovnice (1)** `max E₀ Σ βᵗ u(cₜ, Lₜ)` — problém domácností: maximalizují očekávaný diskontovaný užitek ze spotřeby a práce. Obecná podoba `u(c,L)` je záměrná — CGG (1999) agregátní rovnice zavádějí přímo bez konkrétní specifikace užitku; konkrétní FOC odvodíme v paperu.
- **Rovnice (2) – hybridní IS křivka:** mezera výstupu reaguje na reálnou sazbu `iₜ − πₜ₊₁` s citlivostí σ, na vlastní minulou hodnotu s vahou θ a na očekávanou budoucí hodnotu s vahou (1−θ), plus poptávkový šok. Pozn.: v původním souboru `NK_CGG99.mod` je citlivost zapsaná jako parametr `sigma = −6,25` u výrazu `sigma·(i − π₊₁)`; v další fázi odhadu se bude používat kladné `sigma_e` se znaménkem minus — teď stačí vědět, že jde o totéž se stejnou hodnotou 6,25.
- **Rovnice (3) – hybridní Phillipsova křivka:** inflace = sklon `λ` × mezera výstupu + setrvačnost přes minulou inflaci `φ` + dopředný člen `(1−φ)β·π_{t+1}` + nabídkový šok.
- **Parametry pod rovnicemi:** `θ = 0,44` setrvačnost mezery výstupu, `φ = 0,48` indexace inflace, `σ` citlivost poptávky na reálnou sazbu, `λ` sklon Phillipsovy křivky. Věta na slidu říká hlavní tezi: právě tyto parametry se mají mezi ČR a eurozónou lišit.
- **Co tu záměrně není:** Taylorovo pravidlo jako rovnice ani odvození FOC/log-linearizace. Rovnice pravidla v odhadnutelné podobě a odvození patří do další fáze ([[PLAN]], kroky 3 a 5); Taylorův princip zatím obhajujeme jako tezi ze slidu 2. Kdyby padl dotaz, odpovězte větou z kap. 6, číslo 7.

### Slide 8 — Metody řešení (Osoba 4, 7:30–9:20)

- **Začít přínosem:** „Můj přínos: data eurozóny, srovnání výsledků obou ekonomik a integrace projektu.“
- **Říct** čtyři odrážky v budoucím čase, každou jednou až dvěma větami:
  1. odvození FOC a log-linearizace v Dynare, strukturu modelu nezměníme;
  2. odhad na čtvrtletních datech ČR a EA (mezera výstupu, anualizovaná inflace, krátká sazba; ČSÚ/ČNB, resp. Eurostat/ECB) za 2001Q1–2012Q4;
  3. porovnání odhadnutých parametrů a impulsních reakcí na tři šoky, shoda momentů modelu s daty, Taylorův princip;
  4. robustnost bez hybridních členů (θ=φ=0) a závěry pro měnovou politiku.
- **Neříkat:** žádné konkrétní hodnoty odhadů, posteriorů ani IRF — neexistují. Kdyby se examinátor ptal na detailní nastavení odhadu (priors, MCMC), odkažte na další fázi projektu a odpovězte plánem z kap. 6.

### Slide 9 — Poděkování (Osoba 4, 9:20–10:00)

- **Říct:** jednou větou zopakovat výzkumnou otázku (liší se reakce ČR a EA a proč), poděkovat a pozvat k diskuzi (5–10 min).
- **Nepřidávat** nové teze ani neotevírat další témata — čas na ně je v diskuzi.

## 4. Příprava krok za krokem (před obhajobou)

- [ ] Nahradit všechna `[Jméno]` na slidu 1 skutečnými jmény; zkontrolovat pořadí obhájců a časy.
- [ ] Rozhodnout o záložním slidu „Podmínky splnění tezí“ (viz kap. 1) — přidat za slide 9, nebo mít přehled přínosů připravený zpaměti.
- [ ] Ověřit účast: nadpoloviční počet přítomný; pro nepřítomného člena jednostránkový dokument o přínosu (max. 1 str. A4: co vytvořil, které soubory, jak ověřil, vazba na ostatní, slabiny) + doložený důvod absence.
- [ ] Každý si připraví úvodní větu o svém přínosu (šablony v kap. 3, slidy 4–8; Osoba 1 ji má na slidu 1).
- [ ] Naučit se **celou** prezentaci, ne jen vlastní blok — podmínka aktivní účasti v rozpravě.
- [ ] Připravit si dotazy pro kolegy (zadání): Osoba 1 draft banky dotazů, každý další člen min. 2 vlastní dotazy ke konkrétním cizím paperům.
- [ ] Exportovat PDF zálohu (`prez.pptx` → PDF) na flash disk / mail pro případ výpadku PowerPointu.
- [ ] Zkouška techniky: projektor, Presenter View s poznámkami, myš/klikr, zvuk není potřeba.

## 5. Nácvik a časování

1. **První průchod se stopkami** — každý si změří svůj blok zvlášť; cílových 2:30 na osobu, tolerance ±0:15.
2. **Poslech nahrávky** (mobil) — škrtnout věty, které zdržují (typicky dovysvětlování slidu 6 nad rámec schématu).
3. **Druhý průchod celý tým** — hlídat přechodové věty a celkový čas 10:00.
4. **Když nestíháte:** zkracovat v tomto pořadí — slide 5 (vypustit větu u Rotemberga–Woodforda), slide 6 (jen názvy sektorů a šoků), slide 4 (třetí odrážka). Nikdy nezkracovat slide 7 (rovnice) ani přechody.
5. **Když máte čas navíc:** nepřidávat obsah; zpomalit a nechat prostor pro diskuzi. Přetáhnout přes 10:00 je horší než skončit o minutu dřív.

## 6. Banka dotazů examinátora (odpovědi v kostce)

Vlastník otázky odpovídá první; ostatní doplní jen souvislost ze svého bloku. Nikdo neodpovídá „to není moje část“.

1. **Proč hybridní verze a ne čistý baseline?** (Osoba 1) Hybridní rozšíření je přímo v CGG (1999, oddíl 6, rovnice 6.1–6.2) a v dodaném modelu NK_CGG99; zachycuje setrvačnost výstupu a inflace. Baseline bez hybridních členů (θ=φ=0) počítáme jako robustnostní variantu ve fázi řešení.
2. **Proč jsou θ a φ fixní?** (Osoba 1 / 3) Jsou převzaté z MacroMod kalibrace (0,44 a 0,48); na 48 čtvrtletích jsou slabě identifikovatelné, proto je fixujeme a citlivost ověříme robustností, místo odhadování dalších parametrů.
3. **Proč stejné priors pro ČR a EA?** (Osoba 3) Aby rozdíl výsledků odrážel data, ne volbu výzkumníka. Konkrétní priors jsou až věc odhadu v další fázi projektu.
4. **Jak jsou definovány jednotky proměnných?** (Osoba 2 / 3) Mezera výstupu v % odchylky HDP od trendu; inflace v modelu čtvrtletní, anualizovaná je `4·π`; sazba čtvrtletní, anualizovaná `4·i`. Přesné datové transformace jsou další fáze.
5. **Proč končí vzorek rokem 2012?** (Osoba 2 / 4) Od 2013 režim nulové dolní meze a kurzový závazek ČNB (do 2017) mění režim politiky; společné období 2001Q1–2012Q4 drží srovnatelnost obou ekonomik.
6. **Proč repo sazba ČNB a MRO sazba ECB?** (Osoba 2 / 4) Obě jsou hlavní politické (klíčové) sazby svých centrálních bank. EURIBOR obsahuje tržní prémii a do pravidla politiky nepatří.
7. **Jak poznáte Taylorův princip v odhadu?** (Osoba 3 / 4) Až v odhadu: dlouhodobá reakce politiky na inflaci `φ_π` má být větší než 1 (sazba roste silněji než inflace). Teď je to teze k ověření, žádnou hodnotu neuvádíme.
8. **Co když se posteriorní intervaly ČR a EA překrývají?** (Osoba 4) Pak rozdíl bodových odhadů neinterpretujeme jako statisticky významný; závěr formulujeme podle intervalů, ne podle bodů. (To je pravidlo interpretace pro další fázi.)
9. **Proč model neobsahuje kurz a kapitál?** (Osoba 1) Dodaný model je třírovnicový NK model uzavřené ekonomiky bez kapitálu; pro malou otevřenou ekonomiku ČR je to známé omezení, které deklarujeme a navrhneme jako rozšíření — strukturu zadaného modelu neměníme.
10. **Jak se rekonstruovaly koeficienty z `NK_CGG99_results.mat`?** (Osoba 3) Parametry obecného pravidla se extrahují z výsledkového souboru dodaného modelu (chybějící `policy_param.mat` se nahrazuje extrakcí); dlouhodobé reakce z nich odvozené slouží jako výchozí hodnoty pro priors. Detail je technická část další fáze (audit modelu).

Navíc držte odpověď na otázku ke slidu 7: **„Proč tam není rovnice Taylorova pravidla?“** — Protože stejně jako vzor uvádíme hotové rovnice klíčových sektorů; podoba pravidla pro odhad a jeho parametry jsou další fáze projektu. Tezi Taylorova principu obhajujeme na slidech 2 a 8 bez předstírání odhadu.

## 7. Den obhajoby — postup

1. Přijít včas, zapojit projektor, pustit prezentaci z PDF zálohy i z .pptx, zkontrolovat Presenter View.
2. Sedět v pořadí obhájců; časomíru (i s mezičasy 2:30 / 5:00 / 7:30) má u sebe předem domluvený člen.
3. Mluví vždy jeden — přechody podle kap. 2, bez vzájemného skákání do řeči.
4. Po slidu 9 pozvat k diskuzi a nechat prostor 5–10 min; odpovídá vlastník dotazu, ostatní doplní.
5. Když padne organizační dotaz (podmínky účasti, přínosy), použít záložní slide / přehled z kap. 1 a 3.

## 8. Časté chyby — čemu se vyhnout

- [ ] Tvrdit výsledky, grafy dat nebo odhadu — **neexistují**, obhajoba tezí je předchází.
- [ ] Přidávat slidy s daty, posteriorními odhady, IRF nebo log-linearizací — porušuje rozsah obhajoby tezí podle vzoru.
- [ ] Číst odrážky doslovně a dál nic neříct — examinátor slyší, co čtete; říkejte vlastními slovy a slidy používejte jako oporu.
- [ ] Znat jen vlastní blok — porušení podmínky rozpravy; každý musí umět rovnice, motivaci i metody.
- [ ] Přetáhnout svůj blok — další obhájce pak nemá čas; hlídejte si časové značky na slidu.
- [ ] Nechat `[Jméno]` na titulním slidu.
- [ ] Přegenerovat prezentaci skriptem `build_teze_presentation.py` — přepíše aktuální `prez.pptx` starší verzí.

## 9. Po obhajobě — co následuje

Teprve teď začíná řešení projektu podle [[PLAN]]: odvození FOC a log-linearizace (krok 3), data a transformace (krok 4), estimation-ready Dynare soubor (krok 5), bayesovský odhad ČR a EA se stejnými priors (krok 6), srovnání IRF a momentů (kroky 7–8) a paper s prezentací výsledků. Rovnice ze slidu 7 jsou přitom východiskem, které se v paperu odvodí — ne přepíše.

---

Související: [[PLAN]] · [[smaz]] · `prezentace/prez.pptx` · `prezentace/MAMO_TEZE.pdf` · `Clarida.pdf`
