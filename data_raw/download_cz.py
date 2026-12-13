"""
Stazeni surovych dat pro Ceskou republiku (Osoba 2).

Stahuje tri rady beze zmeny hodnot a uklada je do data_raw/:
  1. Realny HDP, sezonne a kalendarne ociscen, zretezene objemy v cenach 2020, mil. CZK
     Zdroj: Eurostat namq_10_gdp (data poskytuje CSU)        -> cz_gdp_real_sa.csv
  2. Index spotrebitelskych cen (CPI), mesicni, 2015 = 100, neociscen
     Zdroj: OECD MEI pres FRED, rada CZECPIALLMINMEI (puvodne CSU) -> cz_cpi_monthly.csv
  3. 2T repo sazba CNB, data zmen sazby v % p.a.
     Zdroj: CNB, historie repo sazby                          -> cz_repo_changes.csv

Metadata stazeni (URL, cas stazeni, vintage Eurostatu) -> download_log_cz.json

POZOR: skript prepisuje surove soubory. Data projektu jsou zmrazena k vintage v
download_log_cz.json (12. 12. 2026) a jsou v gitu. Novy beh by po revizich Eurostatu
zmenil vysledky, proto pro replikaci NESPOUSTET znovu, pouzit ulozene CSV.

Spusteni (z korene repa):  python data_raw/download_cz.py
Zavislosti: Python 3.9+, pandas
"""

import io
import json
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

import pandas as pd

OUT_DIR = Path(__file__).resolve().parent

URL_GDP = (
    "https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/namq_10_gdp"
    "?geo=CZ&unit=CLV20_MNAC&s_adj=SCA&na_item=B1GQ&format=JSON&lang=en"
)
URL_CPI = "https://fred.stlouisfed.org/graph/fredgraph.csv?id=CZECPIALLMINMEI"
URL_REPO = "https://www.cnb.cz/cs/casto-kladene-dotazy/.galleries/vyvoj_repo_historie.txt"


def fetch(url: str) -> bytes:
    # Vychozi User-Agent Pythonu; FRED odmita nektere vlastni hlavicky.
    with urllib.request.urlopen(url, timeout=60) as resp:
        return resp.read()


def download_gdp() -> tuple[pd.DataFrame, dict]:
    """Eurostat JSON-stat -> tabulka (quarter, gdp_real_mczk, flag)."""
    d = json.loads(fetch(URL_GDP))
    # JSON-stat ma ploche indexovani pres vsechny dimenze. Pozice v "value" se rovna
    # poradi casu jen tehdy, kdyz maji vsechny ostatni dimenze velikost 1.
    other = {k: s for k, s in zip(d["id"], d["size"]) if k != "time"}
    if any(s != 1 for s in other.values()):
        raise ValueError(f"Eurostat vratil vic nez jednu radu, velikosti dimenzi: {other}")
    time_index = d["dimension"]["time"]["category"]["index"]  # {"2000-Q1": 0, ...}
    values = d["value"]
    status = d.get("status", {})
    rows = []
    for period, pos in sorted(time_index.items(), key=lambda kv: kv[1]):
        rows.append(
            {
                "quarter": period.replace("-", ""),  # 2000Q1
                "gdp_real_mczk": values.get(str(pos)),
                "flag": status.get(str(pos), ""),
            }
        )
    df = pd.DataFrame(rows).dropna(subset=["gdp_real_mczk"])
    meta = {"eurostat_label": d.get("label"), "eurostat_updated": d.get("updated")}
    return df, meta


def download_cpi() -> pd.DataFrame:
    df = pd.read_csv(io.BytesIO(fetch(URL_CPI)))
    df.columns = ["date", "cpi_2015_100"]
    df["date"] = pd.to_datetime(df["date"]).dt.strftime("%Y-%m")
    df["cpi_2015_100"] = pd.to_numeric(df["cpi_2015_100"], errors="coerce")
    return df.dropna()


def download_repo() -> pd.DataFrame:
    text = fetch(URL_REPO).decode("utf-8-sig")
    rows = []
    for line in text.splitlines()[1:]:  # prvni radek je hlavicka
        line = line.strip()
        if not line:
            continue
        date_str, rate_str = line.split("|")
        rows.append(
            {
                "valid_from": datetime.strptime(date_str, "%Y%m%d").strftime("%Y-%m-%d"),
                "repo_rate_pct": float(rate_str.replace(",", ".")),
            }
        )
    return pd.DataFrame(rows)


def main() -> None:
    downloaded_at = datetime.now(timezone.utc).isoformat(timespec="seconds")

    gdp, gdp_meta = download_gdp()
    cpi = download_cpi()
    repo = download_repo()

    gdp.to_csv(OUT_DIR / "cz_gdp_real_sa.csv", index=False)
    cpi.to_csv(OUT_DIR / "cz_cpi_monthly.csv", index=False)
    repo.to_csv(OUT_DIR / "cz_repo_changes.csv", index=False)

    log = {
        "downloaded_at_utc": downloaded_at,
        "series": {
            "cz_gdp_real_sa.csv": {
                "url": URL_GDP,
                **gdp_meta,
                "first": gdp["quarter"].iloc[0],
                "last": gdp["quarter"].iloc[-1],
                "n_obs": len(gdp),
            },
            "cz_cpi_monthly.csv": {
                "url": URL_CPI,
                "first": cpi["date"].iloc[0],
                "last": cpi["date"].iloc[-1],
                "n_obs": len(cpi),
            },
            "cz_repo_changes.csv": {
                "url": URL_REPO,
                "first": repo["valid_from"].iloc[0],
                "last": repo["valid_from"].iloc[-1],
                "n_changes": len(repo),
            },
        },
    }
    with open(OUT_DIR / "download_log_cz.json", "w", encoding="utf-8") as f:
        json.dump(log, f, indent=2, ensure_ascii=False)

    print(json.dumps(log, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
