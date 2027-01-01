"""
Podklady k interpretaci ceskych vysledku: odkud se berou modelove momenty a jak jsou zavery
citlive na nejistotu parametru.

Vystup: cz_diagnostics.csv (metric, value, p05, p95). Sloupce p05 a p95 jsou 5. a 95. percentil
pres 2000 zachovanych draws M5 (kazdy 16. draw z obou retezcu); u metrik bez nich je uveden
jen vysledek pri posteriornich prumerech.

Spusteni z korene repa:  python results/CZ/moments/diagnostics_cz.py
Zavislosti: numpy, scipy, pandas
"""

import numpy as np
import pandas as pd
from scipy.io import loadmat
from scipy.linalg import solve_discrete_lyapunov

from model_moments_cz import H, OUT, ROOT, SHOCKS, VARS, acf1, labels, solve, theoretical

ORDER = ["sd_demand", "sd_supply", "sd_monetary", "lambda", "sigma_e", "rho_r", "phi_pi", "phi_y"]  # poradi v x2
OBS = pd.read_csv(ROOT / "data_transformed/cz_obs.csv").set_index("date")[VARS]
DECOMP = {"outputgap": ["2008Q2", "2009Q2", "2012Q4"], "inflationq": ["2008Q1", "2009Q3", "2012Q1"]}


def model(x):
    r = x[5]
    return solve(x[3], x[4], r, (1 - r) * x[6], (1 - r) * x[7])


def shocks(P, Q):
    """Soky 2001Q2-2012Q4; model ma 3 pozorovane promenne a 3 soky, takze je lze dopocitat presne."""
    y = np.linalg.solve(H, OBS.to_numpy().T).T
    return np.linalg.solve(Q, (y[1:] - y[:-1] @ P.T).T).T


def contributions(P, Q, e):
    """Prispevky soku; od 2001Q2 se pocatecni podminky lisi od smootheru, vliv do roku 2008 odezni."""
    out, state = np.zeros((len(OBS), 3, 3)), np.zeros((3, 3))
    for t in range(1, len(OBS)):
        state = P @ state + Q * e[t - 1]
        out[t] = H @ state  # promenna x sok
    return out


def metrics(x):
    P, Q = model(x)
    sd = x[:3]
    m = dict(zip([f"Model {k}" for k in labels()], theoretical(P, Q, sd)))
    S = [H @ solve_discrete_lyapunov(P, np.outer(Q[:, k], Q[:, k]) * sd[k] ** 2) @ H.T for k in range(3)]
    for j, v in enumerate(VARS):
        for k, s in enumerate(SHOCKS):
            m[f"Podil rozptylu {v}: {s}"] = S[k][j, j] / sum(a[j, j] for a in S)
    for k, s in enumerate(SHOCKS):
        m[f"Cov(outputgap, interest): {s}"] = S[k][0, 2]
    e = pd.DataFrame(shocks(P, Q), columns=SHOCKS)
    for s in SHOCKS:
        m[f"Autokorelace soku {s}"] = acf1(e[s])
    m["Corr soku inflation_, interest_"] = e["inflation_"].corr(e["interest_"])
    c = contributions(P, Q, e.to_numpy())
    for v, dates in DECOMP.items():
        for d in dates:
            for k, s in enumerate(SHOCKS):
                m[f"Prispevek {v} {d}: {s}"] = c[OBS.index.get_loc(d), VARS.index(v), k]
    return m


def main():
    mean = pd.read_csv(ROOT / "results/CZ/posterior_mean.csv").set_index("parameter").posterior_mean[ORDER].to_numpy()
    base = metrics(mean)
    for v, dates in DECOMP.items():  # kontrola proti dekompozici z Dynare
        ref = pd.read_csv(ROOT / f"results/CZ/historical_decomposition/shock_decomposition_{v}.csv").set_index("date")
        gap = max(abs(ref.loc[d, s] - base[f"Prispevek {v} {d}: {s}"]) for d in dates for s in SHOCKS)
        print(f"odchylka od dekompozice Dynare, {v}: {gap:.4f}")
        assert gap < 0.05
    draws = np.vstack([loadmat(ROOT / f"results/CZ/metropolis/CGG99_estimation_mh1_blck{b}.mat")["x2"][4000::16]
                       for b in (1, 2)])
    d = pd.DataFrame([metrics(x) for x in draws])
    t = pd.DataFrame({"value": base, "p05": d.quantile(0.05), "p95": d.quantile(0.95)})
    e = pd.DataFrame(shocks(*model(mean)) / mean[:3], columns=SHOCKS, index=OBS.index[1:])
    for q in ("2008Q1", "2008Q4", "2009Q1"):
        t.loc[f"Monetarni sok {q} (v SD)", "value"] = e.loc[q, "interest_"]
    t.loc[list(base) + [i for i in t.index if i not in base]].round(4).to_csv(
        OUT / "cz_diagnostics.csv", index_label="metric", encoding="utf-8")


if __name__ == "__main__":
    main()
