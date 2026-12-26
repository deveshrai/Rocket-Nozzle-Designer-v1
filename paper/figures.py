"""The paper's charts, from data/designs.json and data/analysis.json, as SVG in img/."""
import json, pathlib
import numpy as np
import matplotlib as mpl
import matplotlib.pyplot as plt
from analysis import D, N, P0, ambient, eps_of, pr_of, cf_vac

H = pathlib.Path(__file__).parent
A = json.load(open(H / "data/analysis.json"))
INK, SOFT, GRID = "#191919", "#666666", "#e4e6ea"
C = ["#257de0", "#f47230", "#00b894", "#f2a600"]
mpl.rcParams.update({"font.family": "Avenir Next", "font.size": 7.2, "axes.edgecolor": "#b9bec6", "axes.linewidth": .6,
    "axes.labelcolor": SOFT, "xtick.color": SOFT, "ytick.color": SOFT, "text.color": INK, "axes.spines.top": False,
    "axes.spines.right": False, "axes.grid": True, "grid.color": GRID, "grid.linewidth": .5, "axes.axisbelow": True,
    "xtick.major.size": 0, "ytick.major.size": 0, "lines.linewidth": 1.5, "lines.solid_capstyle": "round",
    "mathtext.fontset": "stix", "svg.fonttype": "path", "figure.constrained_layout.use": True})
dot = dict(marker="o", ms=5.2, mec="white", mew=1, ls="none", zorder=6)
def save(f, n): f.savefig(H / f"img/{n}.svg", transparent=True); plt.close(f)

# 1. Thrust coefficient against area ratio, one curve for each altitude: N4's gas and pressure.
g, pc = N["N4"]["gamma"], N["N4"]["pc"]
e = np.geomspace(2, 150, 260)
cv = np.array([cf_vac(x, g) for x in e])
f, a = plt.subplots(figsize=(3.42, 2.5))
ramp = ["#0b3a75", "#1c5fb4", "#257de0", "#6fabef", "#a9cdf6"]
lim = eps_of(.4 * P0 / pc, g)
for km, col in zip([0, 5, 10, 16, 30], ramp):
    p = ambient(km * 1e3)[0]
    y = cv - e * p / pc
    ok = e <= lim if km == 0 else e > 0
    a.plot(e[ok], y[ok], color=col)
    if km == 0: a.plot(e[~ok], y[~ok], color=col, lw=1, ls=(0, (2, 2)))
    b = eps_of(p / pc, g)
    if b < 150: a.plot(b, cf_vac(b, g) - b * p / pc, color=INK, **dot)
    ye = y[-1]
    if ye > 1.31: a.annotate(f"{km} km", (150, ye), (3, 0), textcoords="offset points", va="center", fontsize=6.8)
    else:
        k = np.argmin(abs(y - 1.335) + (e < 20) * 9); a.annotate(f"{km} km", (e[k], y[k]), (4, 1), textcoords="offset points", fontsize=6.8)
a.axvline(lim, color=SOFT, lw=1, ls=(0, (6, 4)), zorder=1)
a.text(lim * .95, 1.312, f"launch limit\nε = {lim:.1f}", fontsize=6.6, color=SOFT, va="bottom", ha="right")
a.set(xscale="log", xlim=(2, 150), ylim=(1.3, 1.95), xlabel="Area ratio  ε = Ae/At", ylabel="Thrust coefficient  $C_F$")
a.set_xticks([2, 5, 10, 20, 50, 100], ["2", "5", "10", "20", "50", "100"]); a.minorticks_off()
save(f, "fig-cf")

# 2. The corridor: matched on the pad, and as large as the ground allows, against chamber pressure.
f, a = plt.subplots(figsize=(3.42, 2.45))
P = np.linspace(15, 330, 200) * 1e5
lo = np.array([eps_of(P0 / p, 1.22) for p in P]); hi = np.array([eps_of(.4 * P0 / p, 1.22) for p in P])
a.fill_between(P / 1e5, lo, hi, color=C[0], alpha=.1, lw=0)
a.plot(P / 1e5, lo, color=C[0]); a.plot(P / 1e5, hi, color=C[1])
a.text(262, 17.5, "matched on the pad", fontsize=6.8, ha="center"); a.text(105, 37, "launch limit, $p_e=0.4\\,p_0$", fontsize=6.8, ha="center", rotation=0)
off = {"N1": (0, -9), "N2": (0, -9), "N3": (-9, 0), "N4": (8, -8), "N6": (7, -8), "N7": (-3, 6), "N8": (7, -8)}
for k, o in off.items():
    a.plot(N[k]["pc"] / 1e5, N[k]["eps"], color=INK, **dot)
    a.annotate(k if k != "N4" else "N4, N5", (N[k]["pc"] / 1e5, N[k]["eps"]), o, textcoords="offset points", ha="center" if o[0] <= 0 else "left", fontsize=6.8, weight="semibold")
a.set(xlim=(0, 330), ylim=(0, 64), xlabel="Chamber pressure  $p_c$  (bar)", ylabel="Area ratio  ε")
save(f, "fig-corridor")

# 3. What the climb is worth, against area ratio.
c, s = A["climb"], A["sweep"]
x = np.array(s["eps"])
f, a = plt.subplots(figsize=(3.42, 2.35))
a.axvspan(c["epssep"], 62, color="#f1f2f4", lw=0, zorder=0)
a.plot(x, s["fixed"], color=C[1]); a.plot(x, s["dv"], color=C[0])
a.text(61.5, 4072, "path frozen", ha="right", fontsize=6.8); a.text(56.5, s["dv"][-1] - 4, "each climb flown", ha="right", fontsize=6.8, va="top")
for ee, dd, lab, o, ha in [(c["eps0"], c["dv0"], f"matched on the pad\nε {c['eps0']:.1f}", (6, -9), "left"),
                       (N["N4"]["eps"], c["dv7"], f"N4\nε {N['N4']['eps']:.1f}", (-5, 0), "right"),
                       (c["eps_energy"], np.interp(c["eps_energy"], x, s["dv"]), f"best energy\nε {c['eps_energy']:.1f}", (0, -32), "center"),
                       (c["eps_flown"], c["dvstar"], f"most Δv\nε {c['eps_flown']:.1f}", (11, -33), "left")]:
    a.plot(ee, dd, color=INK, **dot); a.annotate(lab, (ee, dd), o, textcoords="offset points", ha=ha, fontsize=6.6, linespacing=1.05)
a.text(61.5, 3858, "past the 0.4 rule on the pad", ha="right", fontsize=6.6, color=SOFT)
a.set(xlim=(6, 62), ylim=(3850, 4090), xlabel="Area ratio  ε", ylabel="Ideal Δv of the stage  (m/s)")
a.yaxis.set_major_formatter(lambda v, _: f"{v:,.0f}")
save(f, "fig-climb")

# 4. The eight walls, to one scale for each row (throat at x = 0).
f = plt.figure(figsize=(7.1, 2.35), layout="none")
def row(keys, y0, hgt, bar, barlab):
    W = 7.1; gap = .22
    tot = sum(N[k]["length"] for k in keys); sc = min((W - gap * (len(keys) + 1)) / tot, hgt / (2 * max(N[k]["re"] for k in keys)))
    free = (W - sc * tot) / (len(keys) + 1); xx = free
    for k in keys:
        n = N[k]; xy = np.array(n["contour"]) * sc
        X = (xx + xy[:, 0]) / W; R = xy[:, 1] / 2.35
        pr = np.array([1.0] * len(X)); rr = (np.array(n["contour"])[:, 1] / n["rt"]) ** 2
        axx.fill_between(X, y0 - R, y0 + R, color=C[0], alpha=.13, lw=0)
        for sgn in (1, -1): axx.plot(X, y0 + sgn * R, color="#1c5fb4", lw=1.3)
        axx.plot([X[0] - .006, X[-1] + .006], [y0, y0], color="#9aa3af", lw=.5, ls=(0, (8, 2, 2, 2)))
        t = X[0] + n["xThroat"] * sc / W
        axx.plot([t, t], [y0 - n["rt"] * sc / 2.35, y0 + n["rt"] * sc / 2.35], color=C[1], lw=1.3)
        axx.text(X[0], y0 + n["rc"] * sc / 2.35 + .025, k, weight="bold", fontsize=8.5, va="bottom")
        xx += n["length"] * sc + free
    return sc
axx = f.add_axes([0, 0, 1, 1]); axx.set(xlim=(0, 1), ylim=(0, 1)); axx.axis("off")
for keys, y0, h, L, lab in [(("N2", "N1", "N3"), .77, .85, .2, "0.2 m"), (("N4", "N5", "N6", "N7", "N8"), .31, 1.15, .5, "0.5 m")]:
    sc = row(keys, y0, h, L, lab)
    yb = y0 - h / 2 / 2.35 - .035
    yb += .02
    axx.plot([.965 - L * sc / 7.1, .965], [yb, yb], color=SOFT, lw=1.2, solid_capstyle="butt"); axx.text(.965 - L * sc / 14.2, yb - .012, lab, ha="center", va="top", fontsize=6.6, color=SOFT)
save(f, "fig-walls")

# 5. Specific impulse on the way up.
f, a = plt.subplots(figsize=(3.42, 2.3))
h = np.linspace(0, 30, 200); p = np.array([ambient(v * 1e3)[0] for v in h])
for k, col in zip(["N8", "N7", "N6", "N4"], C):
    n = N[k]; y = n["cstar"] / 9.80665 * (n["cfVac"] - n["eps"] * p / n["pc"])
    a.plot(h, y, color=col); a.annotate(f"{k}  {n['propellant'].split('/ ')[1].replace('Methane', 'CH$_4$').replace('LH2', 'LH$_2$')}", (30, y[-1]), (3, 0), textcoords="offset points", va="center", fontsize=6.8)
a.set(xlim=(0, 30), ylim=(275, 470), xlabel="Altitude  (km)", ylabel="Specific impulse  (s)")
save(f, "fig-isp")

# 6. The largest bell that still flows full at sea level, against the deepest throttle setting used there.
f, a = plt.subplots(figsize=(3.42, 2.15))
th = np.linspace(.3, 1, 120)
for k, col in zip(["N7", "N6", "N4"], [C[1], C[2], C[3]]):
    n = N[k]; y = [eps_of(.4 * P0 / (v * n["pc"]), n["gamma"]) for v in th]
    a.plot(th * 100, y, color=col); a.annotate(k, (100, y[-1]), (3, 0), textcoords="offset points", va="center", fontsize=6.8)
    a.plot(40, eps_of(P0 / n["pc"], n["gamma"]), color=INK, **dot)
a.text(41.5, 4.2, "dots: matched on the pad", fontsize=6.6, color=SOFT)
a.set(xlim=(30, 100), ylim=(0, 60), xlabel="Lowest throttle at sea level  (%)", ylabel="Largest area ratio  ε")
save(f, "fig-throttle")
