"""
Stazeni surovych dat pro eurozonu (pripravila Osoba 2, kontroluje Osoba 4; DECISIONS.md D10).

Stahuje tri rady beze zmeny hodnot a uklada je do data_raw/:
  1. Realny HDP, sezonne a kalendarne ociscen, zretezene objemy v cenach 2020, mil. EUR
     Zdroj: Eurostat namq_10_gdp, geo=EA (eurozona v promenlivem slozeni)  -> ea_gdp_real_sa.csv
  2. HICP, vsechny polozky, mesicni index 2015 = 100, neociscen
     Zdroj: Eurostat prc_hicp_midx, geo=EA (promenlive slozeni)            -> ea_hicp_monthly.csv
  3. Sazba hlavnich refinancnich operaci ECB (MRO), data zmen v % p.a.
     Zdroj: ECB Data Portal, rady FM.D.U2.EUR.4F.KR.MRR_FR.LEV (pevna sazba) a
     FM.D.U2.EUR.4F.KR.MRR_MBR.LEV (minimalni nabidkova sazba pri tendrech s promennou
     sazbou 28. 6. 2000 - 14. 10. 2008); spojeno do jednoho seznamu zmen -> ea_mro_changes.csv

Eurozona v promenlivem slozeni (EA12 v roce 2001, EA13 2007, EA15 2008, EA16 2009, EA17 2011 ...)
odpovida oblasti, pro kterou ECB v danem case delala menovou politiku; na HICP v tomto
slozeni je definovan i inflacni cil ECB.

Metadata stazeni (URL, cas, vintage Eurostatu) -> download_log_ea.json

POZOR: skript prepisuje surove soubory. Data projektu jsou zmrazena k vintage
v download_log_ea.json a jsou v gitu, pro replikaci NESPOUSTET znovu.

Spusteni (z korene repa):  python data_raw/download_ea.py
Zavislosti: Python 3.9+, pandas
"""

import io
import json
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

import pandas as pd

OUT_DIR = Path(__file__).resolve().parent

EUROSTAT = "https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/"
URL_GDP = EUROSTAT + "namq_10_gdp?geo=EA&unit=CLV20_MEUR&s_adj=SCA&na_item=B1GQ&format=JSON&lang=en"
URL_HICP = EUROSTAT + "prc_hicp_midx?geo=EA&unit=I15&coicop=CP00&format=JSON&lang=en"
ECB = "https://data-api.ecb.europa.eu/service/data/FM/"
URL_MRO_FR = ECB + "D.U2.EUR.4F.KR.MRR_FR.LEV?format=csvdata"
URL_MRO_MBR = ECB + "D.U2.EUR.4F.KR.MRR_MBR.LEV?format=csvdata"


def fetch(url: str, attempts: int = 3) -> bytes:
    # Eurostat obcas vrati prechodnou chybu 5xx, proto nekolik pokusu.
    for i in range(attempts):
        try:
            with urllib.request.urlopen(url, timeout=120) as resp:
                return resp.read()
        except urllib.error.HTTPError as e:
            if e.code < 500 or i == attempts - 1:
                raise
            time.sleep(5 * (i + 1))


def eurostat_series(url: str) -> tuple[pd.DataFrame, dict]:
    """Eurostat JSON-stat s jedinou radou -> tabulka (period, value, flag)."""
    d = json.loads(fetch(url))
    # Plochy index JSON-stat se rovna poradi casu jen pri jedine rade (ostatni dimenze velikosti 1).
    other = {k: s for k, s in zip(d["id"], d["size"]) if k != "time"}
    if any(s != 1 for s in other.values()):
        raise ValueError(f"Eurostat vratil vic nez jednu radu, velikosti dimenzi: {other}")
    time_index = d["dimension"]["time"]["category"]["index"]
    values, status = d["value"], d.get("status", {})
    rows = [
        {"period": p, "value": values.get(str(i)), "flag": status.get(str(i), "")}
        for p, i in sorted(time_index.items(), key=lambda kv: kv[1])
    ]
    df = pd.DataFrame(rows).dropna(subset=["value"])
    meta = {
        "eurostat_label": d.get("label"),
        "eurostat_updated": d.get("updated"),
        "geo_label": d["dimension"]["geo"]["category"]["label"],
    }
    return df, meta


def download_gdp() -> tuple[pd.DataFrame, dict]:
    df, meta = eurostat_series(URL_GDP)
    df = df.rename(columns={"period": "quarter", "value": "gdp_real_meur"})
    df["quarter"] = df["quarter"].str.replace("-", "")  # 2000-Q1 -> 2000Q1
    return df[["quarter", "gdp_real_meur", "flag"]], meta


def download_hicp() -> tuple[pd.DataFrame, dict]:
    df, meta = eurostat_series(URL_HICP)
    df = df.rename(columns={"period": "date", "value": "hicp_2015_100"})
    pd.PeriodIndex(df["date"], freq="M")  # kontrola formatu YYYY-MM
    return df[["date", "hicp_2015_100", "flag"]], meta


def ecb_daily(url: str) -> pd.Series:
    df = pd.read_csv(io.BytesIO(fetch(url)), usecols=["TIME_PERIOD", "OBS_VALUE"]).dropna()
    return pd.Series(df["OBS_VALUE"].values, index=pd.to_datetime(df["TIME_PERIOD"])).sort_index()


def download_mro() -> pd.DataFrame:
    """Spoji pevnou a minimalni nabidkovou sazbu MRO do seznamu dnu zmen."""
    fr = ecb_daily(URL_MRO_FR)
    mbr = ecb_daily(URL_MRO_MBR)
    if fr.index.intersection(mbr.index).size:
        raise ValueError("Rady MRR_FR a MRR_MBR se prekryvaji, nelze je jednoznacne spojit")
    daily = pd.concat([fr.rename("rate").to_frame().assign(source="MRR_FR"),
                       mbr.rename("rate").to_frame().assign(source="MRR_MBR")]).sort_index()
    changed = daily["rate"].ne(daily["rate"].shift()) | daily["source"].ne(daily["source"].shift())
    out = daily[changed].reset_index(names="valid_from")
    # zmena zdroje bez zmeny sazby neni zmenou sazby
    out = out[out["rate"].ne(out["rate"].shift())]
    out["valid_from"] = out["valid_from"].dt.strftime("%Y-%m-%d")
    return out.rename(columns={"rate": "mro_rate_pct"})[["valid_from", "mro_rate_pct", "source"]]


def main() -> None:
    downloaded_at = datetime.now(timezone.utc).isoformat(timespec="seconds")

    gdp, gdp_meta = download_gdp()
    hicp, hicp_meta = download_hicp()
    mro = download_mro()

    gdp.to_csv(OUT_DIR / "ea_gdp_real_sa.csv", index=False)
    hicp.to_csv(OUT_DIR / "ea_hicp_monthly.csv", index=False)
    mro.to_csv(OUT_DIR / "ea_mro_changes.csv", index=False)

    log = {
        "downloaded_at_utc": downloaded_at,
        "series": {
            "ea_gdp_real_sa.csv": {"url": URL_GDP, **gdp_meta, "first": gdp["quarter"].iloc[0],
                                   "last": gdp["quarter"].iloc[-1], "n_obs": len(gdp)},
            "ea_hicp_monthly.csv": {"url": URL_HICP, **hicp_meta, "first": hicp["date"].iloc[0],
                                    "last": hicp["date"].iloc[-1], "n_obs": len(hicp)},
            "ea_mro_changes.csv": {"url": [URL_MRO_FR, URL_MRO_MBR], "first": mro["valid_from"].iloc[0],
                                   "last": mro["valid_from"].iloc[-1], "n_changes": len(mro)},
        },
    }
    with open(OUT_DIR / "download_log_ea.json", "w", encoding="utf-8") as f:
        json.dump(log, f, indent=2, ensure_ascii=False)
    print(json.dumps(log, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
