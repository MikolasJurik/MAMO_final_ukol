"""
Graf historicke dekompozice CR do paperu (ceske popisky) z CSV vystupu Osoby 3.

Spusteni z korene repa:  python results/CZ/historical_decomposition/plot_decomposition_paper.py
Vystup: graphs/hist_decomposition_paper.pdf a .png
Zavislosti: numpy, pandas, matplotlib
"""

from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
PARTS = [("demand_", "Poptávkový šok", "#4c6a92"), ("inflation_", "Nabídkový šok", "#e0a526"),
         ("interest_", "Monetární šok", "#2a9d78"), ("initial_conditions", "Počáteční podmínky", "#bdbdbd")]
PANELS = [("outputgap", "Mezera výstupu (p.b., odchylka od průměru)"),
          ("inflationq", "Inflace (p.b. ročně, odchylka od průměru)")]

fig, axes = plt.subplots(2, 1, figsize=(7.0, 6.6), sharex=True)
for ax, (var, title) in zip(axes, PANELS):
    d = pd.read_csv(HERE / f"shock_decomposition_{var}.csv")
    x, pos, neg = np.arange(len(d)), np.zeros(len(d)), np.zeros(len(d))
    for col, label, color in PARTS:
        v = d[col].to_numpy()
        ax.bar(x, v, bottom=np.where(v >= 0, pos, neg), color=color, width=0.85, label=label)
        pos, neg = pos + np.clip(v, 0, None), neg + np.clip(v, None, 0)
    ax.plot(x, d.smoothed_total, color="#191919", linewidth=1.6, label="Skutečnost")
    ax.axhline(0, color="#666666", linewidth=0.8)
    ax.grid(axis="y", color="#e7e7e7", linewidth=0.6)
    ax.set_axisbelow(True)
    ax.spines[["top", "right"]].set_visible(False)
    ax.spines[["left", "bottom"]].set_color("#c2c2c2")
    ax.tick_params(colors="#666666", labelsize=9)
    ax.set_title(title, loc="left", fontsize=10, color="#191919", pad=6)
    ax.set_xlim(-0.8, len(d) - 0.2)
    ax.set_xticks(x[::8], [q[:4] for q in d.date[::8]])
h, lab = axes[0].get_legend_handles_labels()
fig.legend(h, lab, loc="upper left", ncol=5, frameon=False, fontsize=8.5, columnspacing=1.2, handlelength=1.4)
fig.tight_layout(rect=(0, 0, 1, 0.95))
for ext in ("pdf", "png"):
    fig.savefig(HERE / "graphs" / f"hist_decomposition_paper.{ext}", dpi=200)
