# Instalace Dynare na macOS (MATLAB) a test

Postup ověřen proti stránce https://www.dynare.org/download/ k 12. 12. 2026 (aktuální verze Dynare 7.2).

## 1. Zjisti typ Macu a verzi MATLABu

1. Menu Apple > **O tomto Macu**. U položky „Čip“ je buď **Apple M1/M2/M3/...** (Apple Silicon), nebo **Intel**.
2. V MATLABu napiš do Command Window:

   ```matlab
   version
   computer('arch')
   ```

   - `maca64` = MATLAB pro Apple Silicon, potřebuješ verzi **R2023b až R2026b** a balíček **arm64**.
   - `maci64` = MATLAB pro Intel, potřebuješ verzi **R2020a až R2025b** a balíček **x86-64**. (Platí i pro Intel MATLAB spuštěný přes Rosettu na Apple Silicon.)

   Rozhoduje výsledek `computer('arch')`, ne typ čipu.

## 2. Stáhni a nainstaluj Dynare

1. Na https://www.dynare.org/download/ v záložce **macOS** stáhni **Dynare 7.2 (arm64)** nebo **Dynare 7.2 (x86-64)** podle bodu 1.
2. Balíček není podepsaný, macOS ho napoprvé zablokuje:
   - dvakrát klikni na stažený `.pkg` a v okně s varováním zvol **Hotovo**,
   - otevři **Nastavení systému > Soukromí a zabezpečení**, sjeď dolů a u názvu instalátoru klikni na **Přesto otevřít**,
   - projdi instalátor (výchozí volby stačí).
3. Dynare se nainstaluje do složky `/Applications/Dynare/`. Ve Finderu (Aplikace > Dynare) zjisti přesný název podsložky, např. `7.2-arm64`.

## 3. Připoj Dynare do MATLABu

V MATLABu (cestu uprav podle názvu složky z bodu 2.3):

```matlab
addpath('/Applications/Dynare/7.2-arm64/matlab')
dynare_version
```

Má se vypsat `7.2`. Aby cesta zůstala i po restartu MATLABu, napiš ještě `savepath` (pokud MATLAB hlásí chybu oprávnění, stačí `addpath` zadávat při každém spuštění).

## 4. Stáhni soubory projektu

Možnost A, bez gitu: na https://github.com/MikolasJurik/MAMO_final_ukol přepni větev na **osoba2**, klikni na **Code > Download ZIP** a rozbal třeba do `~/MAMO`.

Možnost B, s gitem (v Terminálu):

```bash
git clone -b osoba2 https://github.com/MikolasJurik/MAMO_final_ukol.git ~/MAMO
```

Pozor: Dynare nemá rád mezery a diakritiku v cestě. Proto složka `~/MAMO`, ne třeba `~/Školní projekty/...`.

## 5. Spusť test

V MATLABu:

```matlab
cd ~/MAMO/tools/dynare_test        % u ZIPu uprav cestu podle rozbalené složky
run_test
```

Běh trvá pár sekund. Test spočítá teoretické momenty modelu CGG99 s kalibrovanými parametry (původní pravidlo z MacroModu, jen poptávkový a nabídkový šok). Nejde o výsledek projektu, ale o ověření, že Dynare funguje.

## 6. Co zkontrolovat a poslat zpět

Ve výpisu musí být:

1. výpis `EIGENVALUES` a pod ním věta typu `There are N eigenvalue(s) larger than 1 in modulus for N forward-looking variable(s)` se **stejným číslem N** na obou místech, případně `The rank condition is verified` nebo `Blanchard & Kahn conditions are verified` (model má jednoznačné stabilní řešení),
2. tabulka `THEORETICAL MOMENTS` a `MATRIX OF CORRELATIONS` od Dynare,
3. na konci tabulka s 9 momenty a řádek `HOTOVO`.

Pošli zpět:

- celý výpis z Command Window (zkopíruj a vlož do chatu), nebo
- soubor `test_model_moments.csv`, který se vytvoří ve složce `tools/dynare_test`.

## Časté problémy

| Problém | Řešení |
|---|---|
| `Undefined function 'dynare'` | špatná cesta v `addpath`, zkontroluj název složky v `/Applications/Dynare/` |
| Instalátor nejde otevřít | krok 2.2, tlačítko **Přesto otevřít** v Soukromí a zabezpečení |
| Chyba o nekompatibilní architektuře / MEX souborech | nesedí balíček a `computer('arch')`, stáhni druhou variantu (arm64 vs. x86-64) |
| Starší MATLAB než R2023b na Apple Silicon | použij Intel MATLAB (`maci64`) s balíčkem x86-64, nebo MATLAB Online s balíčkem `.mltbx` ze stejné stránky |
| Chyba s cestou | přesuň projekt do složky bez mezer a diakritiky |
