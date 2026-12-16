"""
Grafy a datove momenty transformovanych rad (PLAN.md, krok 4, cast 7.3).

Vstup: vystupy transform_data.py v data_transformed/ (XX = kod zeme).
Vystupy v results/data/:
  xx_data_moments.csv            momenty v dlouhem formatu (moment, value), poradi jako tabulka 11.1
  xx_data_moments.tex            tabulka pro paper (desetinna carka)
  xx_data_series.pdf/.png        transformovane rady za zakladni vzorek (necentrovane)
  xx_inflation_sa_vs_nsa.pdf/.png  inflace s/bez sezonniho ocisteni (podklad k DECISIONS.md D5)

Momenty: SD, autokorelace lag 1 (klasicka ACF, viz acf1) a parove korelace se pocitaji z centrovanych rad
xx_obs.csv (centrovani je nemeni); prumery jsou prumery pred centrovanim.

Spusteni z korene repa:  python data_transformed/data_moments.py CZ
Zavislosti: pandas, numpy, matplotlib
"""

import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
IN_DIR = ROOT / "data_transformed"
OUT_DIR = ROOT / "results" / "data"

COUNTRY_NAMES = {"CZ": "Česká republika", "EA": "Eurozóna"}
SOURCES = {
    "CZ": "ČSÚ (Eurostat), OECD MEI, ČNB",
    "EA": "Eurostat, ECB",  # Osoba 4 upresni podle skutecne pouzitych zdroju
}
VARS = ["outputgap", "inflationq", "interest"]
LABELS = {
    "outputgap": "Mezera výstupu (% odchylka HDP od trendu)",
    "inflationq": "Inflace (% ročně, sezónně očištěno)",
    "interest": "Krátká úroková sazba (% p.a.)",
}
VAR_TEX = {"outputgap": "mezera výstupu", "inflationq": "inflace", "interest": "úroková sazba"}

# Barvy a styl (validovana reference paleta, svetly rezim)
BLUE = "#257de0"
GRAY = "#8a8a8a"
TEXT = "#191919"
TEXT2 = "#666666"
GRID = "#e7e7e7"
AXIS = "#c2c2c2"


def style_axis(ax) -> None:
    ax.grid(axis="y", color=GRID, linewidth=0.6)
    ax.set_axisbelow(True)
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    for side in ("left", "bottom"):
        ax.spines[side].set_color(AXIS)
    ax.tick_params(colors=TEXT2, labelsize=9)


def quarter_to_time(dates: pd.Series) -> pd.DatetimeIndex:
    return pd.PeriodIndex(dates, freq="Q").to_timestamp(how="start")


# ---------------------------------------------------------------- momenty

def acf1(x: pd.Series) -> float:
    """Autokorelace lag 1, klasicky odhad ACF: sum((x_t - m)(x_{t-1} - m)) / sum((x_t - m)^2).

    Spolecny prumer a rozptyl cele rady, stejna definice jako populacni autokorelace
    v Dynare. pandas.Series.autocorr() pocita Pearsonovu korelaci dvou posunutych
    podvzorku zvlast, coz u trendujicich rad (sazba 2001-2012) vychazi vyrazne vys.
    Pro modelove momenty ze simulace se musi pouzit stejna funkce.
    """
    d = x.dropna() - x.dropna().mean()
    return float((d.iloc[1:].values * d.iloc[:-1].values).sum() / (d.values ** 2).sum())


def compute_moments(obs: pd.DataFrame, means: pd.Series) -> pd.DataFrame:
    rows = []
    for v in VARS:
        rows.append((f"Průměr {v} (před centrováním)", means[v]))
    for v in VARS:
        rows.append((f"SD {v}", obs[v].std(ddof=1)))
    for v in VARS:
        rows.append((f"Autokorelace {v} lag 1", acf1(obs[v])))
    for a, b in [("outputgap", "inflationq"), ("outputgap", "interest"), ("inflationq", "interest")]:
        rows.append((f"Corr({a}, {b})", obs[a].corr(obs[b])))
    return pd.DataFrame(rows, columns=["moment", "value"])


def fmt(x: float) -> str:
    return f"{x:.2f}".replace(".", "{,}").replace("-", "$-$")


def moments_tex(obs: pd.DataFrame, means: pd.Series, country: str, sample: str) -> str:
    corr = obs[VARS].corr()
    lines = [
        r"\begin{table}[htbp]",
        r"\centering",
        rf"\caption{{Datové momenty, {COUNTRY_NAMES.get(country, country)}, {sample}}}",
        rf"\label{{tab:data_moments_{country.lower()}}}",
        r"\begin{tabular}{lrrr}",
        r"\hline",
        r" & Mezera výstupu & Inflace & Úroková sazba \\",
        r"\hline",
        "Průměr před centrováním & " + " & ".join(fmt(means[v]) for v in VARS) + r" \\",
        "Směrodatná odchylka & " + " & ".join(fmt(obs[v].std(ddof=1)) for v in VARS) + r" \\",
        "Autokorelace (lag 1) & " + " & ".join(fmt(acf1(obs[v])) for v in VARS) + r" \\",
        r"\hline",
        r"\multicolumn{4}{l}{Korelace} \\",
        "Mezera výstupu & 1 & " + fmt(corr.loc["outputgap", "inflationq"]) + " & "
        + fmt(corr.loc["outputgap", "interest"]) + r" \\",
        "Inflace & & 1 & " + fmt(corr.loc["inflationq", "interest"]) + r" \\",
        r"Úroková sazba & & & 1 \\",
        r"\hline",
        r"\end{tabular}",
        r"\par\smallskip\footnotesize Pozn.: Mezera výstupu v \% odchylky od HP trendu ($\lambda=1600$), "
        r"inflace anualizovaná mezičtvrtletní ze sezónně očištěného indexu (X-13ARIMA-SEATS), sazba v \% p.a. "
        rf"{len(obs)} čtvrtletních pozorování.",
        r"\end{table}",
        "",
    ]
    return "\n".join(lines)


# ---------------------------------------------------------------- grafy

def plot_series(full: pd.DataFrame, sample_mask: pd.Series, country: str, sample: str) -> plt.Figure:
    d = full[sample_mask]
    t = quarter_to_time(d["date"])
    fig, axes = plt.subplots(3, 1, figsize=(7.0, 7.2), sharex=True)
    for ax, v in zip(axes, VARS):
        style_axis(ax)
        ax.axhline(0, color=AXIS, linewidth=0.8)
        ax.plot(t, d[v], color=BLUE, linewidth=2)
        ax.set_title(LABELS[v], loc="left", fontsize=10, color=TEXT, pad=6)
    fig.suptitle(
        f"{COUNTRY_NAMES.get(country, country)}: transformované řady, {sample}",
        x=0.01, ha="left", fontsize=11, color=TEXT,
    )
    fig.text(
        0.01, 0.005,
        f"Zdroj: {SOURCES.get(country, '?')}; vlastní výpočty. Řady před centrováním.",
        fontsize=8, color=TEXT2,
    )
    fig.tight_layout(rect=(0, 0.02, 1, 0.97))
    return fig


def plot_sa_vs_nsa(full: pd.DataFrame, country: str, sample_start: str, sample_end: str) -> plt.Figure:
    t = quarter_to_time(full["date"])
    fig, ax = plt.subplots(figsize=(7.0, 3.4))
    style_axis(ax)
    ax.axhline(0, color=AXIS, linewidth=0.8)
    s0 = pd.Period(sample_start, "Q").start_time
    s1 = pd.Period(sample_end, "Q").end_time
    ax.axvspan(s0, s1, color="#f3f3f3", zorder=0)
    ax.text(s0, 1.0, " základní vzorek", transform=ax.get_xaxis_transform(),
            va="top", fontsize=8, color=TEXT2)
    ax.plot(t, full["inflationq_nsa"], color=GRAY, linewidth=1.2, linestyle="--",
            label="bez sezónního očištění")
    ax.plot(t, full["inflationq"], color=BLUE, linewidth=2, label="sezónně očištěno (X-13ARIMA-SEATS)")
    lo, hi = ax.get_ylim()
    ax.set_ylim(lo, hi + 0.3 * (hi - lo))  # misto pro legendu nad daty
    ax.legend(frameon=False, fontsize=9, loc="upper right", labelcolor=TEXT2, ncol=2)
    ax.set_title(
        f"{COUNTRY_NAMES.get(country, country)}: anualizovaná mezičtvrtletní inflace (%)",
        loc="left", fontsize=10, color=TEXT, pad=6,
    )
    fig.tight_layout()
    return fig


# ---------------------------------------------------------------- hlavni beh

def run(country: str) -> None:
    prefix = country.lower()
    obs = pd.read_csv(IN_DIR / f"{prefix}_obs.csv")
    full = pd.read_csv(IN_DIR / f"{prefix}_transformed_full.csv")
    means = pd.read_csv(IN_DIR / f"{prefix}_sample_means.csv", index_col=0).iloc[:, 0]

    start, end = obs["date"].iloc[0], obs["date"].iloc[-1]
    sample = f"{start}–{end}"
    mask = (full["date"] >= start) & (full["date"] <= end)

    OUT_DIR.mkdir(parents=True, exist_ok=True)

    moments = compute_moments(obs, means)
    moments.to_csv(OUT_DIR / f"{prefix}_data_moments.csv", index=False, float_format="%.4f")
    (OUT_DIR / f"{prefix}_data_moments.tex").write_text(
        moments_tex(obs, means, country, sample), encoding="utf-8"
    )

    for fig, name in [
        (plot_series(full, mask, country, sample), f"{prefix}_data_series"),
        (plot_sa_vs_nsa(full, country, start, end), f"{prefix}_inflation_sa_vs_nsa"),
    ]:
        fig.savefig(OUT_DIR / f"{name}.pdf")
        fig.savefig(OUT_DIR / f"{name}.png", dpi=150)
        plt.close(fig)

    print(f"{country}: momenty a grafy ulozeny do results/data/")
    print(moments.round(3).to_string(index=False))


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")  # cesky vypis i v konzoli Windows
    if len(sys.argv) != 2:
        sys.exit("Pouziti: python data_transformed/data_moments.py {CZ|EA}")
    run(sys.argv[1])
