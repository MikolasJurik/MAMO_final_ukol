# Části paperu za Osobu 2: jak je vložit

Hotový text k datům (ČR i eurozóna), modelovým momentům ČR a historické dekompozici ČR. Jak má výsledek vypadat, ukazuje `nahled.pdf`.

## Kam co patří

| Soubor | Místo v paperu | Začíná |
|---|---|---|
| `data.tex` | samostatná sekce Data (PLAN.md 12.1, bod 5) | `\section` |
| `momenty_cr.tex` | sekce Výsledky (bod 7) | `\subsection` |
| `dekompozice_cr.tex` | sekce Výsledky, hned za momenty | `\subsection` |
| `priloha_data.tex` | sekce Přílohy (bod 11) | `\subsection` |
| `literatura.tex` | společný seznam literatury | viz krok 3 |

`nahled.tex`, `garfield.sty` a `posterior_cr.tex` slouží jen pro samostatný náhled, do paperu se nevkládají.

## Postup

1. Zkopírujte soubory z tabulky vedle `paper.tex` a čtyři PDF ze složky `images/` do složky `images/` u paperu.
2. Vložte části v tomto pořadí:

   ```latex
   \input{data}
   \input{odhad_cr_diagnostika}   % Osoba 3
   \section{Výsledky}
   \input{momenty_cr}
   \input{dekompozice_cr}
   % ... literatura ...
   \section{Přílohy}
   \input{priloha_data}
   \input{replication_appendix}   % Osoba 3
   ```

   Ostatní výsledky (posteriory ČR a EA, IRF, eurozóna) doplňte do sekce Výsledky podle PLAN.md.
3. V paperu smí být jen jedno prostředí `thebibliography`. Položky `\bibitem` z `literatura.tex` přesuňte do společného seznamu.
4. Přeložte dvakrát přes `pdflatex`. Stačí balíčky ze školní šablony.

Zkušební překlad se šablonou a oběma částmi Osoby 3 prošel bez chyb, nevyřešených odkazů a duplicitních labelů.

## Na co si dát pozor

- `momenty_cr.tex` odkazuje na `tab:posterior-cr`. Tabulka je v části Osoby 3, bez ní se místo čísla ukáže `??`.
- Text odkazuje na graf inflace v příloze (`obr:sa_nsa`), `priloha_data.tex` proto nevynechávejte.
- Čísla v tabulkách neupravujte ručně. Pocházejí ze skriptů `data_transformed/data_moments.py` a `results/CZ/moments/model_moments_cz.py`.

## Pro Osobu 4

Modelové momenty ČR jsou přesné teoretické momenty, ne simulace (DECISIONS.md, D20). Momenty eurozóny je potřeba spočítat stejně, jinak nebudou srovnatelné.

## Pro Osobu 1: omezení dat

Sekce Data omezení samostatně nerozebírá. Do části Robustnost a omezení patří (DECISIONS.md, D9):

- HP filtr i sezónní očištění využívají i data z let 2013-2019, která centrální banky v době rozhodování neměly.
- Tříměsíční sazby obsahují rizikovou prémii. PRIBOR převyšoval repo sazbu nejvíc v 2008Q4, o 1,1 p.b. Model to může vyložit jako monetární šok.
- ČNB má cíl definovaný na národním CPI, ne na HICP.
- Průměrná reálná sazba ve vzorku je asi 0,3 % (ČR) a 0,4 % (EA), kalibrace beta odpovídá 3,5 %. Model pracuje s odchylkami, odhad to neovlivní.
- HDP eurozóny je v pevném složení EA12, HICP v proměnlivém.
