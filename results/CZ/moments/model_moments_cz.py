"""
Modelove momenty CR pri posteriornich prumerech M5 (PLAN.md, cast 11.1; DECISIONS.md D20).

Linearni model z Dynare/CGG99_estimation.mod se vyresi pro racionalni ocekavani (zobecneny
Schuruv rozklad, kontrola Blanchardovy-Kahnovy podminky) a nepodminene momenty se spocitaji
presne z Ljapunovovy rovnice. Simulace se pouziva jen pro kontrolu a pro rozptyl momentu
na vzorcich o 48 ctvrtletich.

Vstup:  results/CZ/posterior_mean.csv, data_transformed/cz_obs.csv
        (kontrola: results/calibrated/, results/robustness/, Dynare/extracted_params.csv)
Vystup v results/CZ/moments/:
  cz_model_moments.csv   data, model a 5.-95. percentil modelu na vzorcich o 48 ctvrtletich
  cz_model_moments.tex   tabulka do paperu
  checks.txt             porovnani s vystupy Dynare

Spusteni z korene repa:  python results/CZ/moments/model_moments_cz.py
Zavislosti: numpy, scipy, pandas
"""

import sys
from pathlib import Path

import numpy as np
import pandas as pd
from scipy.linalg import ordqz, solve_discrete_lyapunov

ROOT = Path(__file__).resolve().parents[3]
OUT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "data_transformed"))
from data_moments import PAIRS, VARS, acf1  # noqa: E402  stejna definice momentu jako u dat (D7)

BETA, THETA, PHI = 1 / (1 + 0.035 / 4), 0.44, 0.48
SHOCKS = ["demand_", "inflation_", "interest_"]
H = np.array([[1.0, 0, 0], [0, 4, 0], [0, 0, 4]])  # (x, pi, i) -> (outputgap, inflationq, interest)
SEED, N_SAMPLES, T, BURN = 2012, 20_000, 48, 500


def solve(lam, sigma_e, rho, c_pi, c_x, c_xlag=0.0, theta=THETA, phi=PHI):
    """Reseni y_t = P y_{t-1} + Q e_t pro y = (x, pi, i) a jednotkove soky.

    Pravidlo: interest = rho*interest(-1) + c_pi*inflationq + c_x*outputgap + c_xlag*outputgap(-1) + e.
    Soustava: F y(+1) + G y + K y(-1) + M e = 0.
    """
    F = np.array([[1 - theta, sigma_e, 0], [0, (1 - phi) * BETA, 0], [0, 0, 0]])
    G = np.array([[-1, 0, -sigma_e], [lam, -1, 0], [c_x, 4 * c_pi, -4]])
    K = np.array([[theta, 0, 0], [0, phi, 0], [c_xlag, 0, 4 * rho]])
    n, I, Z = 3, np.eye(3), np.zeros((3, 3))
    # [I 0; 0 F] (y_t, y_{t+1})' = [0 I; -K -G] (y_{t-1}, y_t)'
    A, B = np.block([[Z, I], [-K, -G]]), np.block([[I, Z], [Z, F]])
    _, _, a, b, _, z = ordqz(A, B, sort=lambda a, b: np.abs(a) < np.abs(b), output="complex")
    stable = int((np.abs(a) < np.abs(b)).sum())
    if stable != n:
        raise ValueError(f"Blanchardova-Kahnova podminka nesplnena: {stable} stabilnich korenu misto {n}")
    P = np.real(z[n:, :n] @ np.linalg.inv(z[:n, :n]))
    Q = -np.linalg.solve(F @ P + G, I)
    if np.abs(F @ P @ P + G @ P + K).max() > 1e-9:
        raise ValueError("reseni nesplnuje rovnice modelu")
    return P, Q


def labels():
    return ([f"SD {v}" for v in VARS] + [f"Autokorelace {v} lag 1" for v in VARS]
            + [f"Corr({a}, {b})" for a, b in PAIRS])


def theoretical(P, Q, sd):
    S = solve_discrete_lyapunov(P, Q @ np.diag(np.square(sd)) @ Q.T)
    V, C1 = H @ S @ H.T, H @ P @ S @ H.T
    s = np.sqrt(np.diag(V))
    R = V / np.outer(s, s)
    return np.r_[s, np.diag(C1) / np.diag(V), R[0, 1], R[0, 2], R[1, 2]]


def sample_moments(y):
    """y: (..., cas, 3); stejne odhady jako pro data: SD s N-1, autokorelace klasickou ACF."""
    d = y - y.mean(axis=-2, keepdims=True)
    ss = (d ** 2).sum(axis=-2)
    ac = (d[..., 1:, :] * d[..., :-1, :]).sum(axis=-2) / ss
    def corr(i, j):
        return (d[..., i] * d[..., j]).sum(axis=-1) / np.sqrt(ss[..., i] * ss[..., j])
    return np.concatenate([np.sqrt(ss / (y.shape[-2] - 1)), ac,
                           np.stack([corr(0, 1), corr(0, 2), corr(1, 2)], axis=-1)], axis=-1)


def simulate(P, Q, sd, n_samples, periods, rng):
    y, out = np.zeros((n_samples, 3)), np.empty((n_samples, periods, 3))
    for t in range(BURN + periods):
        y = y @ P.T + (rng.standard_normal((n_samples, 3)) * sd) @ Q.T
        if t >= BURN:
            out[:, t - BURN] = y @ H.T
    return out


def irf_gap(P, Q, path):
    """Nejvetsi odchylka od IRF z Dynare (jednotkove soky, D18)."""
    d = pd.read_csv(ROOT / path)
    gap = 0.0
    for k, shock in enumerate(SHOCKS):
        y = Q[:, k]
        ours = []
        for _ in range(40):
            ours.append(H @ y)
            y = P @ y
        for j, v in enumerate(VARS):
            ref = d[(d.shock == shock) & (d.variable == v)].sort_values("period").response.to_numpy()
            assert len(ref) == 40, (path, shock, v)
            gap = max(gap, np.abs(ref - np.array(ours)[:, j]).max())
    return gap


def sd_gap(P, Q, sd, path):
    ref = pd.read_csv(ROOT / path).set_index("variable").sd
    return np.abs(theoretical(P, Q, sd)[:3] - ref[VARS].to_numpy()).max()


def tex(t):
    def f(x):
        return "$" + f"{x:.2f}".replace("-0.00", "0.00").replace(".", "{,}") + "$"
    names = ["Mezera výstupu", "Inflace", "Úroková sazba"] * 2 + [
        "Mezera výstupu a~inflace", "Mezera výstupu a~sazba", "Inflace a~sazba"]
    heads = {0: "Směrodatná odchylka", 3: "Autokorelace (lag 1)", 6: "Korelace"}
    L = [r"% Automaticky generovano: results/CZ/moments/model_moments_cz.py", r"\begin{table}[htb]",
         r"\centering",
         r"\caption{Datové a~modelové momenty, Česká republika. \textbf{Zdroj:} Eurostat; vlastní výpočty.}",
         r"\label{tab:momenty-cr}", r"\small", r"\begin{tabular}{lrrr}", r"\hline",
         r" & \textbf{Data} & \textbf{Model} & \textbf{Model, 48 čtvrtletí} \\", r"\hline"]
    for k, r in enumerate(t.itertuples()):
        if k in heads:
            L.append(rf"\multicolumn{{4}}{{l}}{{\emph{{{heads[k]}}}}} \\")
        L.append(f"{names[k]} & {f(r.data)} & {f(r.model)} & {f(r.model_p05)} až {f(r.model_p95)} \\\\")
    L += [r"\hline", r"\end{tabular}", "", r"\smallskip",
          r"{\footnotesize Pozn.: Data 2001Q1--2012Q4. Model: teoretické nepodmíněné momenty při "
          r"posteriorních průměrech. Poslední sloupec: 5.~až 95.~percentil momentů spočtených na "
          r"20\,000 simulovaných vzorcích o~48 čtvrtletích.}", r"\end{table}", ""]
    return "\n".join(L)


def main():
    p = pd.read_csv(ROOT / "results/CZ/posterior_mean.csv").set_index("parameter").posterior_mean
    r = p.rho_r
    P, Q = solve(p["lambda"], p.sigma_e, r, (1 - r) * p.phi_pi, (1 - r) * p.phi_y)
    sd = p[["sd_demand", "sd_supply", "sd_monetary"]].to_numpy()
    model = theoretical(P, Q, sd)

    # kontrola reseni proti vystupum Dynare
    c = pd.read_csv(ROOT / "Dynare/extracted_params.csv").set_index("parameter").value.astype(float)
    rule = (c.cofintintb1, c.cofintinf0, c.cofintout, c.cofintoutb1)
    cal = solve(0.0244, 6.25, *rule)
    noh = solve(0.0244, 6.25, *rule, theta=0.0, phi=0.0)
    sd_cal = np.array([0.63, 0.4, 1.0])
    checks = {
        "SD, kalibrovany model": sd_gap(*cal, sd_cal, "results/calibrated/moments.csv"),
        "SD, bez hybridnich clenu": sd_gap(*noh, sd_cal, "results/robustness/nohybrid/moments.csv"),
        "IRF, kalibrovany model": irf_gap(*cal, "results/calibrated/irfs.csv"),
        "IRF, bez hybridnich clenu": irf_gap(*noh, "results/robustness/nohybrid/irfs.csv"),
        "IRF, odhad CR": irf_gap(P, Q, "results/robustness/final_m5/irfs.csv"),
    }
    rng = np.random.default_rng(SEED)
    long_gap = np.abs(sample_moments(simulate(P, Q, sd, 200, 20_000, rng)).mean(axis=0) - model).max()
    lines = ["Nejvetsi absolutni odchylka od Dynare 6.0 (tolerance 1e-6):"]
    lines += [f"  {k}: {v:.1e}" for k, v in checks.items()]
    lines += [f"Dlouha simulace vs. teorie, 9 momentu (200 x 20000, tolerance 0.02): {long_gap:.1e}",
              "Vlastni cisla reseni: " + ", ".join(f"{e:.4f}" for e in sorted(np.abs(np.linalg.eigvals(P))))]
    ok = max(checks.values()) < 1e-6 and long_gap < 0.02
    lines.append("OVERALL: " + ("PASS" if ok else "FAIL"))
    print("\n".join(lines))
    if not ok:
        sys.exit("Kontrola neprosla, vystupy nebyly ulozeny.")

    obs = pd.read_csv(ROOT / "data_transformed/cz_obs.csv")[VARS]
    data = np.array([obs[v].std(ddof=1) for v in VARS] + [acf1(obs[v]) for v in VARS]
                    + [obs[a].corr(obs[b]) for a, b in PAIRS])
    assert np.allclose(data, sample_moments(obs.to_numpy()))
    short = sample_moments(simulate(P, Q, sd, N_SAMPLES, T, rng))
    lo, med, hi = np.percentile(short, [5, 50, 95], axis=0)
    t = pd.DataFrame({"moment": labels(), "data": data, "model": model,
                      "model_p05": lo, "model_p50": med, "model_p95": hi})
    t.round(4).to_csv(OUT / "cz_model_moments.csv", index=False, encoding="utf-8")
    (OUT / "cz_model_moments.tex").write_text(tex(t), encoding="utf-8")
    (OUT / "checks.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(t.round(3).to_string(index=False))


if __name__ == "__main__":
    main()
