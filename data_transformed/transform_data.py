"""
Spolecny transformacni skript pro CR i eurozonu (PLAN.md, krok 4, cast 7.2).

Postup (stejny pro obe ekonomiky):
  1. Mezera vystupu: 100 * cyklicka slozka HP filtru (lambda = 1600) z log realneho HDP.
     HP filtr se aplikuje na cele okno HP_START-HP_END (dodana delka surovych dat).
  2. Inflace: mesicni cenovy index -> sezonni ocisteni X-13ARIMA-SEATS (U.S. Census Bureau;
     multiplikativne, automaticky regARIMA model, automaticka detekce odlehlych hodnot AO/LS,
     dekompozice X-11) -> ctvrtletni prumer -> 400 * (log P_t - log P_{t-1}),
     tj. anualizovana mezictvrtletni inflace v p.b. Index CPI/HICP neni sezonne ocisten
     a bez ocisteni ma mezictvrtletni inflace silny vzor (skok v Q1). Pro CR oficialni
     SA rada neexistuje, proto se stejna metoda pouziva pro obe ekonomiky.
     Pro kontrolu robustnosti se pocita i varianta STL (robustni, perioda 4, na ctvrtletnim
     log indexu) a neocistena inflace.
     Potreba program x13as: tools/x13as/x13as_ascii.exe (Windows) nebo cesta v promenne
     prostredi X13PATH (Linux/macOS, viz chybova hlaska).
  3. Urokova sazba: ctvrtletni prumer v % p.a.
     - format "changes": seznam dnu zmeny sazby -> denni schodovita rada -> prumer pres kalendarni dny
     - format "monthly": mesicni hodnoty -> prumer tri mesicu
  4. Orez na zakladni vzorek SAMPLE_START-SAMPLE_END.
  5. Centrovani: odecteni prumeru za zakladni vzorek (pro kazdou promennou a ekonomiku zvlast).

Vystupy v data_transformed/ (XX = kod zeme):
  XX_obs.csv              date, outputgap, inflationq, interest   (centrovano, vstup do Dynare)
  XX_transformed_full.csv tytez rady necentrovane za cele okno HP_START-HP_END (grafy, robustnost),
                          navic inflationq_stl = inflace ocistena robustni STL (robustnost)
                          a inflationq_nsa = inflace bez sezonniho ocisteni (pro kontrolu)
  XX_x13_output.txt       uplny vystup X-13 (zvoleny model, odlehle hodnoty, diagnostika)
  XX_sample_means.csv     prumery pred centrovanim (tabulka steady-state/kalibrace)

Spusteni z korene repa:
  python data_transformed/transform_data.py CZ
  python data_transformed/transform_data.py EA      (po doplneni konfigurace EA, Osoba 4)

Zavislosti: pandas, numpy, statsmodels
"""

import os
import re
import sys
import warnings
from pathlib import Path

import numpy as np
import pandas as pd
from statsmodels.tsa.filters.hp_filter import hpfilter
from statsmodels.tsa.seasonal import STL
from statsmodels.tsa.x13 import x13_arima_analysis

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "data_raw"
OUT_DIR = ROOT / "data_transformed"

HP_LAMBDA = 1600
HP_START, HP_END = "2000Q1", "2019Q4"          # okno pro HP filtr (cela dodana delka)
SAMPLE_START, SAMPLE_END = "2001Q1", "2012Q4"  # zakladni vzorek odhadu
STL_PERIOD = 4                                 # ctvrtletni sezonnost (varianta STL)
# Sezonni ocisteni cenoveho indexu se odhaduje na okne (HP_START - 1 ctvrtleti) az HP_END,
# u X-13 na mesicich tohoto okna.
X13_DIR = Path(os.getenv("X13PATH", ROOT / "tools" / "x13as"))

# Konfigurace vstupu pro kazdou ekonomiku. Surove soubory musi mit uvedene sloupce.
CONFIG = {
    "CZ": {
        "gdp": {"file": "cz_gdp_real_sa.csv", "period_col": "quarter", "value_col": "gdp_real_mczk"},
        "price": {"file": "cz_cpi_monthly.csv", "date_col": "date", "value_col": "cpi_2015_100"},
        "rate": {
            "file": "cz_repo_changes.csv",
            "format": "changes",
            "date_col": "valid_from",
            "value_col": "repo_rate_pct",
        },
    },
    # Eurozona v promenlivem slozeni: HDP SCA a HICP z Eurostatu, sazba MRO ECB (data_raw/download_ea.py).
    "EA": {
        "gdp": {"file": "ea_gdp_real_sa.csv", "period_col": "quarter", "value_col": "gdp_real_meur"},
        "price": {"file": "ea_hicp_monthly.csv", "date_col": "date", "value_col": "hicp_2015_100"},
        "rate": {
            "file": "ea_mro_changes.csv",
            "format": "changes",
            "date_col": "valid_from",
            "value_col": "mro_rate_pct",
        },
    },
}


# ---------------------------------------------------------------- nacteni a agregace

def load_gdp(cfg: dict) -> pd.Series:
    df = pd.read_csv(RAW_DIR / cfg["file"])
    s = pd.Series(df[cfg["value_col"]].values, index=pd.PeriodIndex(df[cfg["period_col"]], freq="Q"))
    return s.sort_index()


def load_price_monthly(cfg: dict) -> pd.Series:
    df = pd.read_csv(RAW_DIR / cfg["file"])
    s = pd.Series(df[cfg["value_col"]].values, index=pd.PeriodIndex(df[cfg["date_col"]], freq="M"))
    return s.sort_index()


def to_quarterly(monthly: pd.Series) -> pd.Series:
    """Mesicni rada -> ctvrtletni prumer. Ctvrtleti bez vsech 3 mesicu se vyradi."""
    q = monthly.groupby(monthly.index.asfreq("Q"))
    return q.mean()[q.count() == 3]


def x13_seasadj(monthly: pd.Series) -> tuple[pd.Series, str]:
    """Sezonni ocisteni mesicni rady programem X-13ARIMA-SEATS (dekompozice X-11).

    log=True: multiplikativni model. outlier=True: automaticka detekce aditivnich odlehlych
    hodnot (AO) a posunu urovne (LS). Ty se pri odhadu sezonni slozky vyrazuji, ale ve vysledne
    ocistene rade zustavaji, takze jednorazove skoky (napr. zmeny DPH) nejsou sezonnost.
    trading=False: efekt pracovnich dnu se u cenoveho indexu neodhaduje.
    """
    if not any((X13_DIR / b).exists() for b in ("x13as_ascii.exe", "x13as.exe", "x13as", "x13as_ascii")):
        raise FileNotFoundError(
            f"Program X-13 nenalezen v {X13_DIR}. Windows: stahnout x13as_ascii-v1-1-b62.zip z "
            "https://www2.census.gov/software/x-13arima-seats/x13as/windows/program-archives/ "
            "a rozbalit do tools/x13as/. Linux/macOS: binarku x13as (Census Bureau, pro macOS "
            "napr. z R balicku x13binary) a jeji slozku nastavit do promenne prostredi X13PATH."
        )
    ts = monthly.copy()
    ts.index = ts.index.to_timestamp()
    ts.index.freq = "MS"
    with warnings.catch_warnings(record=True) as caught:
        warnings.simplefilter("always")
        res = x13_arima_analysis(ts, log=True, outlier=True, trading=False, x12path=str(X13_DIR))
    for w in caught:
        if "unclosed file" not in str(w.message):
            print("X-13 upozorneni:", str(w.message).strip())
    sa = pd.Series(np.asarray(res.seasadj), index=monthly.index)
    return sa, res.results


def x13_summary(output: str) -> str:
    model = re.search(r"ARIMA Model:\s*(.+)", output)
    outliers = sorted(set(re.findall(r"^\s*((?:AO|LS|TC)\d{4}\.\w{3})\s", output, flags=re.M)))
    return (f"model {model.group(1).strip() if model else '?'}, "
            f"odlehle hodnoty: {', '.join(outliers) if outliers else 'zadne'}")


def load_rate_quarterly(cfg: dict) -> pd.Series:
    """Sazba -> ctvrtletni prumer v % p.a."""
    df = pd.read_csv(RAW_DIR / cfg["file"])
    if cfg["format"] == "changes":
        changes = pd.Series(
            df[cfg["value_col"]].values, index=pd.to_datetime(df[cfg["date_col"]])
        ).sort_index()
        if changes.index.duplicated().any():
            raise ValueError("Duplicitni datum zmeny sazby v " + cfg["file"])
        # denni schodovita rada: sazba plati od data zmeny do dalsi zmeny
        end = pd.Period(HP_END, freq="Q").end_time.normalize()
        days = pd.date_range(changes.index[0], end, freq="D")
        daily = changes.reindex(days).ffill()
        q = daily.groupby(daily.index.to_period("Q"))
        out = q.mean()
        # pouze ctvrtleti, kde sazba platila po cele ctvrtleti
        first_full_q = changes.index[0].to_period("Q")
        if changes.index[0] != first_full_q.start_time:
            first_full_q += 1
        return out[out.index >= first_full_q]
    if cfg["format"] == "monthly":
        s = pd.Series(df[cfg["value_col"]].values, index=pd.PeriodIndex(df[cfg["date_col"]], freq="M"))
        q = s.sort_index().groupby(s.index.asfreq("Q"))
        return q.mean()[q.count() == 3]
    raise ValueError("Neznamy format sazby: " + cfg["format"])


# ---------------------------------------------------------------- kontroly

def check_quarterly(name: str, s: pd.Series, start: str, end: str, positive: bool = False) -> None:
    window = s[(s.index >= pd.Period(start, "Q")) & (s.index <= pd.Period(end, "Q"))]
    expected = pd.period_range(start, end, freq="Q")
    missing = expected.difference(window.index)
    if len(missing):
        raise ValueError(f"{name}: chybi ctvrtleti {list(missing.astype(str))}")
    if window.index.duplicated().any():
        raise ValueError(f"{name}: duplicitni ctvrtleti")
    if window.isna().any():
        raise ValueError(f"{name}: chybejici hodnoty")
    if positive and (window <= 0).any():
        raise ValueError(f"{name}: nulove nebo zaporne hodnoty pred logaritmem")


def check_rate_in_percent(s: pd.Series) -> None:
    # Sazby v desetinnem tvaru (0.035 misto 3.5) by mely maximum hluboko pod 1.
    if s.max() < 1:
        raise ValueError("Sazba vypada jako desetinny tvar, ne procenta (max < 1).")


# ---------------------------------------------------------------- transformace

def transform(country: str) -> None:
    cfg = CONFIG[country]
    q_hp = pd.period_range(HP_START, HP_END, freq="Q")

    gdp = load_gdp(cfg["gdp"])
    price_m = load_price_monthly(cfg["price"])
    price = to_quarterly(price_m)
    rate = load_rate_quarterly(cfg["rate"])

    # Inflace pro HP_START potrebuje cenu z predchoziho ctvrtleti.
    prev_q = (pd.Period(HP_START, "Q") - 1).strftime("%YQ%q")
    check_quarterly("HDP", gdp, HP_START, HP_END, positive=True)
    check_quarterly("Cenovy index", price, prev_q, HP_END, positive=True)
    check_quarterly("Sazba", rate, HP_START, HP_END)

    # 1. mezera vystupu
    log_gdp = np.log(gdp.loc[q_hp])
    cycle, _trend = hpfilter(log_gdp, lamb=HP_LAMBDA)
    outputgap = 100 * cycle

    # 2. anualizovana inflace ze sezonne ocisteneho indexu
    q_price = pd.period_range(prev_q, HP_END, freq="Q")
    m_price = pd.period_range(q_price[0].asfreq("M", "start"), q_price[-1].asfreq("M", "end"), freq="M")
    missing_m = m_price.difference(price_m.index)
    if len(missing_m):
        raise ValueError(f"Cenovy index: chybi mesice {list(missing_m.astype(str))}")
    #    a) hlavni varianta: X-13ARIMA-SEATS na mesicnim indexu, pak ctvrtletni prumer
    price_sa_m, x13_out = x13_seasadj(price_m.loc[m_price])
    log_p_sa = np.log(to_quarterly(price_sa_m).loc[q_price])
    inflationq = (400 * log_p_sa.diff()).loc[q_hp]
    #    b) robustnost: robustni STL na ctvrtletnim log indexu
    log_p = np.log(price.loc[q_price])
    stl = STL(log_p.values, period=STL_PERIOD, robust=True).fit()
    inflationq_stl = (400 * pd.Series(log_p.values - stl.seasonal, index=q_price).diff()).loc[q_hp]
    #    c) kontrola: bez sezonniho ocisteni
    inflationq_nsa = (400 * log_p.diff()).loc[q_hp]

    # 3. sazba
    interest = rate.loc[q_hp]
    check_rate_in_percent(interest)

    full = pd.DataFrame({"outputgap": outputgap, "inflationq": inflationq, "interest": interest})
    if full.isna().any().any():
        raise ValueError("Chybejici hodnoty po transformaci")

    # 4. orez a 5. centrovani
    sample = full.loc[pd.Period(SAMPLE_START, "Q"):pd.Period(SAMPLE_END, "Q")]
    means = sample.mean()
    obs = sample - means

    OUT_DIR.mkdir(exist_ok=True)
    prefix = country.lower()

    def write(df: pd.DataFrame, fname: str) -> None:
        out = df.copy()
        out.insert(0, "date", out.index.strftime("%YQ%q"))
        out.to_csv(OUT_DIR / fname, index=False, float_format="%.6f")

    write(full.assign(inflationq_stl=inflationq_stl, inflationq_nsa=inflationq_nsa),
          f"{prefix}_transformed_full.csv")
    (OUT_DIR / f"{prefix}_x13_output.txt").write_text(x13_out, encoding="utf-8")
    write(obs, f"{prefix}_obs.csv")
    means.rename("mean_" + SAMPLE_START + "_" + SAMPLE_END).to_frame().rename_axis("variable").to_csv(
        OUT_DIR / f"{prefix}_sample_means.csv", float_format="%.6f"
    )

    print(f"{country}: hotovo, vzorek {SAMPLE_START}-{SAMPLE_END}, {len(obs)} ctvrtleti")
    print(f"X-13 ({m_price[0]} az {m_price[-1]}): {x13_summary(x13_out)}")
    print("Prumery pred centrovanim:")
    print(means.round(3).to_string())


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in CONFIG:
        sys.exit("Pouziti: python data_transformed/transform_data.py {" + "|".join(CONFIG) + "}")
    transform(sys.argv[1])
