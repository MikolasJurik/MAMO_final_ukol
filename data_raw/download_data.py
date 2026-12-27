"""
Stazeni surovych dat pro CR a eurozonu.

Hlavni data jsou vsechna z Eurostatu (DECISIONS.md D2) a ukladaji se beze zmeny hodnot:
  xx_gdp_real_sa.csv      realny HDP, sezonne a kalendarne ocisteny (SCA), zretezene objemy 2020
                          namq_10_gdp; CR geo=CZ (mil. CZK), eurozona geo=EA12 (mil. EUR)
  xx_hicp_monthly.csv     HICP, vsechny polozky, index 2015 = 100, neocisteny
                          prc_hicp_midx; geo=CZ, geo=EA
  xx_rate_3m_monthly.csv  trimesicni sazba penezniho trhu (PRIBOR 3M, EURIBOR 3M), % p.a.
                          irt_st_m, int_rt=IRT_M3; geo=CZ, geo=EA

Pouze pro kontrolu robustnosti (do odhadu nevstupuji):
  cz_policy_rate_changes.csv  2T repo sazba CNB, dny zmen (web CNB)
  ea_policy_rate_changes.csv  sazba MRO ECB, dny zmen (ECB Data Portal; pevna sazba a v obdobi
                              28. 6. 2000 - 14. 10. 2008 minimalni nabidkova sazba)

Metadata stazeni (URL, cas, vintage) -> download_log.json

POZOR: skript prepisuje surove soubory. Data projektu jsou zmrazena k vintage v download_log.json,
Eurostat HDP reviduje. Pro replikaci pouzit ulozene CSV a skript znovu NESPOUSTET.

Spusteni z korene repa:  python data_raw/download_data.py
Zavislosti: Python 3.9+, pandas
"""

import io
import json
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path

import pandas as pd

OUT_DIR = Path(__file__).resolve().parent

EUROSTAT = "https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/"
GDP = "namq_10_gdp?geo={geo}&unit={unit}&s_adj=SCA&na_item=B1GQ"
HICP = "prc_hicp_midx?geo={geo}&unit=I15&coicop=CP00"
RATE = "irt_st_m?geo={geo}&int_rt=IRT_M3"

# soubor: (dotaz, nazev sloupce obdobi, nazev sloupce hodnoty)
EUROSTAT_SERIES = {
    "cz_gdp_real_sa.csv": (GDP.format(geo="CZ", unit="CLV20_MNAC"), "quarter", "gdp_real_mczk"),
    "ea_gdp_real_sa.csv": (GDP.format(geo="EA12", unit="CLV20_MEUR"), "quarter", "gdp_real_meur"),
    "cz_hicp_monthly.csv": (HICP.format(geo="CZ"), "date", "hicp_2015_100"),
    "ea_hicp_monthly.csv": (HICP.format(geo="EA"), "date", "hicp_2015_100"),
    "cz_rate_3m_monthly.csv": (RATE.format(geo="CZ"), "date", "rate_3m_pct"),
    "ea_rate_3m_monthly.csv": (RATE.format(geo="EA"), "date", "rate_3m_pct"),
}

URL_REPO = "https://www.cnb.cz/cs/casto-kladene-dotazy/.galleries/vyvoj_repo_historie.txt"
ECB = "https://data-api.ecb.europa.eu/service/data/FM/D.U2.EUR.4F.KR.{}.LEV?format=csvdata"
URL_MRO = [ECB.format("MRR_FR"), ECB.format("MRR_MBR")]


def fetch(url: str, attempts: int = 3) -> bytes:
    for i in range(attempts):  # Eurostat obcas vrati prechodnou chybu 5xx
        try:
            with urllib.request.urlopen(url, timeout=60) as resp:
                return resp.read()
        except urllib.error.HTTPError as e:
            if e.code < 500 or i == attempts - 1:
                raise
            time.sleep(3 * (i + 1))


def eurostat_series(query: str, period_col: str, value_col: str) -> tuple[pd.DataFrame, dict]:
    """Eurostat JSON-stat s jedinou radou -> tabulka (obdobi, hodnota, flag)."""
    url = EUROSTAT + query + "&format=JSON&lang=en"
    d = json.loads(fetch(url))
    # Plochy index JSON-stat se rovna poradi casu jen tehdy, maji-li ostatni dimenze velikost 1.
    other = {k: s for k, s in zip(d["id"], d["size"]) if k != "time"}
    if any(s != 1 for s in other.values()):
        raise ValueError(f"Eurostat vratil vic nez jednu radu: {other}")
    values, status = d["value"], d.get("status", {})
    times = sorted(d["dimension"]["time"]["category"]["index"].items(), key=lambda kv: kv[1])
    df = pd.DataFrame(
        [{period_col: p.replace("-Q", "Q"), value_col: values.get(str(i)), "flag": status.get(str(i), "")}
         for p, i in times]
    ).dropna(subset=[value_col])
    meta = {
        "url": url,
        "label": d.get("label"),
        "eurostat_updated": d.get("updated"),
        "geo": d["dimension"]["geo"]["category"]["label"],
        "first": df[period_col].iloc[0],
        "last": df[period_col].iloc[-1],
        "n_obs": len(df),
    }
    return df, meta


def policy_cz() -> tuple[pd.DataFrame, dict]:
    lines = fetch(URL_REPO).decode("utf-8-sig").splitlines()[1:]
    rows = [ln.strip().split("|") for ln in lines if ln.strip()]
    df = pd.DataFrame({
        "valid_from": [datetime.strptime(d, "%Y%m%d").strftime("%Y-%m-%d") for d, _ in rows],
        "policy_rate_pct": [float(r.replace(",", ".")) for _, r in rows],
    })
    return df, {"url": URL_REPO, "first": df.valid_from.iloc[0], "last": df.valid_from.iloc[-1], "n_changes": len(df)}


def policy_ea() -> tuple[pd.DataFrame, dict]:
    parts = []
    for url in URL_MRO:
        d = pd.read_csv(io.BytesIO(fetch(url)), usecols=["TIME_PERIOD", "OBS_VALUE"]).dropna()
        parts.append(pd.Series(d["OBS_VALUE"].values, index=pd.to_datetime(d["TIME_PERIOD"])))
    daily = pd.concat(parts).sort_index()
    if daily.index.duplicated().any():
        raise ValueError("Rady MRR_FR a MRR_MBR se prekryvaji")
    ch = daily[daily.ne(daily.shift())]
    df = pd.DataFrame({"valid_from": ch.index.strftime("%Y-%m-%d"), "policy_rate_pct": ch.values})
    return df, {"url": URL_MRO, "first": df.valid_from.iloc[0], "last": df.valid_from.iloc[-1], "n_changes": len(df)}


def main() -> None:
    started = datetime.now(timezone.utc).isoformat(timespec="seconds")
    with ThreadPoolExecutor(4) as ex:
        jobs = {f: ex.submit(eurostat_series, *args) for f, args in EUROSTAT_SERIES.items()}
        jobs["cz_policy_rate_changes.csv"] = ex.submit(policy_cz)
        jobs["ea_policy_rate_changes.csv"] = ex.submit(policy_ea)
        results = {f: j.result() for f, j in jobs.items()}  # pri chybe se nic neprepise
    log = {"downloaded_at_utc": started, "series": {}}
    for fname, (df, meta) in results.items():
        df.to_csv(OUT_DIR / fname, index=False)
        log["series"][fname] = meta
        print(f"{fname:30s} {meta['first']} az {meta['last']}, n = {len(df)}")
    (OUT_DIR / "download_log.json").write_text(json.dumps(log, indent=2, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    main()
