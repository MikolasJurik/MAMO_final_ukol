"""
Datove momenty, tabulka a grafy pro CR a eurozonu (PLAN.md, krok 4, cast 7.3).

Vstup: vystupy transform_data.py. Vystupy v results/data/:
  xx_data_moments.csv          momenty jedne ekonomiky (moment, value)
  data_moments.tex             spolecna tabulka CR vs. EA pro paper
  robustness_moments.csv       momenty kontrolnich variant (sazba centralni banky, STL, bez ocisteni)
  data_series.pdf/.png         transformovane rady CR a EA, zakladni vzorek, pred centrovanim
  inflation_sa_vs_nsa.pdf/.png inflace pred a po sezonnim ocisteni
  rate_3m_vs_policy.pdf/.png   3M sazba a sazba centralni banky
Verze PDF se ukladaji i do paper_draft/images/ (pro Overleaf).

Spusteni z korene repa:  python data_transformed/data_moments.py
Zavislosti: pandas, matplotlib
"""

import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
from matplotlib.ticker import MaxNLocator

ROOT = Path(__file__).resolve().parent.parent
IN_DIR = ROOT / "data_transformed"
OUT_DIR = ROOT / "results" / "data"
PAPER_IMG = ROOT / "paper_draft" / "images"

COUNTRIES = ("CZ", "EA")
NAMES = {"CZ": "Česká republika", "EA": "Eurozóna"}
RATE_3M = {"CZ": "3M PRIBOR", "EA": "3M EURIBOR"}
RATE_POLICY = {"CZ": "2T repo sazba ČNB", "EA": "sazba MRO ECB"}
VARS = ["outputgap", "inflationq", "interest"]
PAIRS = [("outputgap", "inflationq"), ("outputgap", "interest"), ("inflationq", "interest")]
LABELS = {
    "outputgap": "Mezera výstupu (% odchylka HDP od trendu)",
    "inflationq": "Inflace (% ročně, sezónně očištěno)",
    "interest": "Tříměsíční úroková sazba (% p.a.)",
}

COLOR = {"CZ": "#257de0", "EA": "#f47230"}  # barva patri ekonomice ve vsech grafech
GRAY, TEXT, TEXT2, GRID, AXIS = "#8a8a8a", "#191919", "#666666", "#e7e7e7", "#c2c2c2"


# ---------------------------------------------------------------- momenty

def acf1(x: pd.Series) -> float:
    """Autokorelace lag 1, klasicky odhad ACF se spolecnym prumerem a rozptylem cele rady.

    Stejna definice jako populacni autokorelace v Dynare; pro modelove momenty ze simulace
    pouzit tutez funkci (DECISIONS.md D7). pandas.Series.autocorr() pocita neco jineho.
    """
    d = (x.dropna() - x.dropna().mean()).values
    return float((d[1:] * d[:-1]).sum() / (d ** 2).sum())


def load(country: str) -> tuple[pd.DataFrame, pd.DataFrame]:
    p = country.lower()
    obs = pd.read_csv(IN_DIR / f"{p}_obs.csv").set_index("date")
    full = pd.read_csv(IN_DIR / f"{p}_transformed_full.csv").set_index("date")
    return obs, full


def moments(s: pd.DataFrame) -> pd.DataFrame:
    """s: necentrovane rady za zakladni vzorek."""
    rows = [(f"Průměr {v} (před centrováním)", s[v].mean()) for v in VARS]
    rows += [(f"SD {v}", s[v].std(ddof=1)) for v in VARS]
    rows += [(f"Minimum {v} (před centrováním)", s[v].min()) for v in VARS]
    rows += [(f"Maximum {v} (před centrováním)", s[v].max()) for v in VARS]
    rows += [(f"Autokorelace {v} lag 1", acf1(s[v])) for v in VARS]
    rows += [(f"Corr({a}, {b})", s[a].corr(s[b])) for a, b in PAIRS]
    return pd.DataFrame(rows, columns=["moment", "value"])


def robustness(samples: dict) -> pd.DataFrame:
    rows = []
    for c, s in samples.items():
        for var, base in [("interest", "interest"), ("interest_policy", "interest"),
                          ("inflationq", "inflationq"), ("inflationq_stl", "inflationq"),
                          ("inflationq_nsa", "inflationq")]:
            rows.append({"economy": c, "series": var, "mean": s[var].mean(), "sd": s[var].std(ddof=1),
                         "acf1": acf1(s[var]), "corr_with_main": s[var].corr(s[base]),
                         "corr_outputgap": s[var].corr(s["outputgap"])})
    return pd.DataFrame(rows)


def fmt(x: float) -> str:
    t = f"{x:.2f}"
    t = "0.00" if t == "-0.00" else t
    return "$" + t.replace(".", "{,}") + "$"


def moments_tex(samples: dict, sample: str) -> str:
    def row(label, f):
        return label + " & " + " & ".join(fmt(f(samples[c], v)) for c in COUNTRIES for v in VARS) + r" \\"

    def corr_row(label, a):
        cells = []
        for c in COUNTRIES:
            for v in VARS:
                done = VARS.index(v) < VARS.index(a)
                cells.append("" if done else "$1$" if v == a else fmt(samples[c][a].corr(samples[c][v])))
        return label + " & " + " & ".join(cells) + r" \\"

    n = len(next(iter(samples.values())))
    return "\n".join([
        r"\begin{table}[htb]",
        r"\centering",
        rf"\caption{{Datové momenty, Česká republika a~eurozóna, {sample}. \textbf{{Zdroj:}} Eurostat; vlastní výpočty.}}",
        r"\label{tab:data_moments}",
        r"\small",
        r"\begin{tabular}{lrrrrrr}",
        r"\hline",
        r" & \multicolumn{3}{c}{\textbf{Česká republika}} & \multicolumn{3}{c}{\textbf{Eurozóna}} \\",
        r" & Mezera & Inflace & Sazba & Mezera & Inflace & Sazba \\",
        r"\hline",
        row("Průměr", lambda s, v: s[v].mean()),
        row("Směrodatná odchylka", lambda s, v: s[v].std(ddof=1)),
        row("Minimum", lambda s, v: s[v].min()),
        row("Maximum", lambda s, v: s[v].max()),
        row("Autokorelace (lag 1)", lambda s, v: acf1(s[v])),
        r"\hline",
        r"\multicolumn{7}{l}{\emph{Korelace}} \\",
        corr_row("Mezera výstupu", "outputgap"),
        corr_row("Inflace", "inflationq"),
        corr_row("Úroková sazba", "interest"),
        r"\hline",
        r"\end{tabular}",
        "",
        r"\smallskip",
        r"{\footnotesize Pozn.: Řady před centrováním, " + str(n) + r" čtvrtletí. Mezera výstupu v~\% "
        r"odchylky od~HP trendu, inflace anualizovaná mezičtvrtletní v~\%, sazba 3M PRIBOR, resp. 3M EURIBOR v~\% p.a.}",
        r"\end{table}",
        "",
    ])


# ---------------------------------------------------------------- grafy

def style_axis(ax) -> None:
    ax.grid(axis="y", color=GRID, linewidth=0.6)
    ax.set_axisbelow(True)
    ax.spines[["top", "right"]].set_visible(False)
    ax.spines[["left", "bottom"]].set_color(AXIS)
    ax.tick_params(colors=TEXT2, labelsize=9)
    ax.axhline(0, color=AXIS, linewidth=0.8)
    ax.yaxis.set_major_locator(MaxNLocator(nbins=6, integer=True))  # cela cisla, bez desetinne tecky


def time(df: pd.DataFrame) -> pd.DatetimeIndex:
    return pd.PeriodIndex(df.index, freq="Q").to_timestamp(how="start")


def top_legend(fig, ax, ncol: int) -> None:
    h, lab = ax.get_legend_handles_labels()
    fig.legend(h, lab, loc="upper left", ncol=ncol, frameon=False, fontsize=9.5, labelcolor=TEXT)


def plot_series(samples: dict) -> plt.Figure:
    fig, axes = plt.subplots(3, 1, figsize=(7.0, 7.4), sharex=True)
    for ax, v in zip(axes, VARS):
        style_axis(ax)
        for c in COUNTRIES:
            ax.plot(time(samples[c]), samples[c][v], color=COLOR[c], linewidth=2, label=NAMES[c])
        ax.set_title(LABELS[v], loc="left", fontsize=10, color=TEXT, pad=6)
    top_legend(fig, axes[0], 2)
    fig.tight_layout(rect=(0, 0, 1, 0.96))
    return fig


def plot_pair(fulls: dict, main: str, other: str, main_label: dict, other_label: dict,
              title: str, start: str, end: str) -> plt.Figure:
    """Dva panely (CR, EA) se spolecnou osou y: hlavni rada barevne, srovnavaci sede carkovane."""
    fig, axes = plt.subplots(2, 1, figsize=(7.0, 5.6), sharex=True, sharey=True)
    for ax, c in zip(axes, COUNTRIES):
        d = fulls[c]
        style_axis(ax)
        ax.axvspan(pd.Period(start, "Q").start_time, pd.Period(end, "Q").start_time, color="#f3f3f3", zorder=0)
        ax.plot(time(d), d[other], color=GRAY, linewidth=1.3, linestyle="--", label=other_label[c])
        ax.plot(time(d), d[main], color=COLOR[c], linewidth=2, label=main_label[c])
        ax.set_title(f"{NAMES[c]}: {title}", loc="left", fontsize=10, color=TEXT, pad=6)
        ax.legend(loc="upper right", frameon=False, fontsize=8.5, labelcolor=TEXT2, ncol=2)
    lo, hi = axes[0].get_ylim()
    axes[0].set_ylim(lo, hi + 0.18 * (hi - lo))  # misto pro legendu
    fig.tight_layout()
    return fig


# ---------------------------------------------------------------- hlavni beh

def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PAPER_IMG.mkdir(parents=True, exist_ok=True)
    samples, fulls = {}, {}
    for c in COUNTRIES:
        obs, full = load(c)
        fulls[c] = full
        samples[c] = full.loc[obs.index]
        gap = (samples[c][VARS] - samples[c][VARS].mean() - obs[VARS]).abs().max().max()
        if gap > 1e-5:
            raise ValueError(f"{c}: xx_obs.csv neodpovida xx_transformed_full.csv")
        m = moments(samples[c])
        m.to_csv(OUT_DIR / f"{c.lower()}_data_moments.csv", index=False, float_format="%.4f")
        print(c, m.round(3).to_string(index=False), sep="\n")
    start, end = samples["CZ"].index[0], samples["CZ"].index[-1]
    (OUT_DIR / "data_moments.tex").write_text(moments_tex(samples, f"{start}--{end}"), encoding="utf-8", newline="\n")
    rob = robustness(samples)
    rob.to_csv(OUT_DIR / "robustness_moments.csv", index=False, float_format="%.4f")
    print(rob.round(3).to_string(index=False))

    both = lambda t: {c: t for c in COUNTRIES}
    figs = {
        "data_series": plot_series(samples),
        "inflation_sa_vs_nsa": plot_pair(fulls, "inflationq", "inflationq_nsa", both("sezónně očištěno (X-13)"),
                                         both("bez očištění"), "mezičtvrtletní inflace (% ročně)", start, end),
        "rate_3m_vs_policy": plot_pair(fulls, "interest", "interest_policy", RATE_3M, RATE_POLICY,
                                       "úrokové sazby (% p.a.)", start, end),
    }
    for name, fig in figs.items():
        fig.savefig(OUT_DIR / f"{name}.png", dpi=150)
        for folder in (OUT_DIR, PAPER_IMG):
            fig.savefig(folder / f"{name}.pdf", metadata={"CreationDate": None})
        plt.close(fig)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")  # cesky vypis i v konzoli Windows
    main()
