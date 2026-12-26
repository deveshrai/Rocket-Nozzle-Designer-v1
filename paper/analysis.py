"""Checks the app's designs with an independent calculation, and flies the climb of section 4.
Reads data/designs.json (made by the app); writes data/analysis.json."""
import json, pathlib
import numpy as np
from scipy.integrate import solve_ivp, quad
from scipy.optimize import brentq, minimize_scalar

HERE = pathlib.Path(__file__).parent
G0, P0, RU = 9.80665, 101325.0, 8.314462618
D = json.load(open(HERE / "data/designs.json"))
N = {n["id"]: n for n in D["nozzles"]}


def ambient(h):  # US Standard Atmosphere 1976, metres; integrated from its lapse rates
    H = 6356766 * h / (6356766 + h)
    p, T, k = P0, 288.15, G0 * 0.0289644 / 8.31432
    for top, base, L in [(11e3, 0, -.0065), (20e3, 11e3, 0), (32e3, 20e3, .001), (47e3, 32e3, .0028),
                         (51e3, 47e3, 0), (71e3, 51e3, -.0028), (2e5, 71e3, -.002)]:
        dh = min(H, top) - base
        p *= np.exp(-k * dh / T) if L == 0 else (T / (T + L * dh)) ** (k / L)
        T += L * dh
        if H <= top:
            break
    return p, T


def gamma_fn(g): return np.sqrt(g) * (2 / (g + 1)) ** ((g + 1) / (2 * (g - 1)))
def eps_of(pr, g):  # closed form, pr = pe/pc
    return gamma_fn(g) / (pr ** (1 / g) * np.sqrt(2 * g / (g - 1) * (1 - pr ** ((g - 1) / g))))
def pr_of(eps, g):
    crit = (2 / (g + 1)) ** (g / (g - 1))
    return np.exp(brentq(lambda y: np.log(eps_of(np.exp(y), g) / eps), np.log(1e-9), np.log(crit * .999999), xtol=1e-14))
def cf_vac(eps, g):
    pr = pr_of(eps, g)
    return gamma_fn(g) * np.sqrt(2 * g / (g - 1) * (1 - pr ** ((g - 1) / g))) + pr * eps


def main():
    out = {"check": [], "real": []}
    worst = 0
    for n in D["nozzles"] + D["flown"]:
        g, pc = n["gamma"], n["pc"]
        R = RU / n["molar"] * 1000
        mine = {"cstar": np.sqrt(R * n["tc"]) / gamma_fn(g), "pe": pc * pr_of(n["eps"], g), "cfVac": cf_vac(n["eps"], g)}
        mine["cfSl"] = mine["cfVac"] - n["eps"] * P0 / pc
        mine["ispSl"] = mine["cfSl"] * mine["cstar"] / G0
        mine["ispVac"] = mine["cfVac"] * mine["cstar"] / G0
        mine["mdot"] = pc * np.pi * n["rt"] ** 2 / mine["cstar"]
        if n["id"][0] == "N":
            mine["eps"] = eps_of(ambient(n["altitude"] * 1000)[0] / pc, g)
        e = max(abs(v / n[k] - 1) for k, v in mine.items())
        worst = max(worst, e)
        out["check"].append([n["id"], e])
    out["worst"] = worst

    # The climb: nine N4 on a two-stage vehicle, flat-Earth gravity turn, no wind, constant Cd.
    n4 = N["N4"]
    g, pc, At, NE = n4["gamma"], n4["pc"], np.pi * n4["rt"] ** 2, 9
    mdot = NE * pc * At / n4["cstar"]
    TW, FP, CD, S = 1.4, 0.72, 0.35, np.pi * 2.25 ** 2
    m0 = NE * n4["thrustSl"] / (TW * G0)
    tb = FP * m0 / mdot
    KICK_T, FPA_END = 12.0, np.radians(25)


    def fly_kick(eps, kick):
        cv = cf_vac(eps, g)
        def rhs(t, y):
            v, th, h, x, dv, ip, iw, q0 = y
            p, T = ambient(max(h, 0))
            m = m0 - mdot * t
            F = NE * At * (pc * cv - eps * p)
            rho = p / (287.053 * T)
            drag = .5 * rho * v * v * S * CD
            r = 6371e3 + h
            gr = G0 * (6371e3 / r) ** 2
            dth = 0 if t < KICK_T else -(gr / max(v, 1) - v / r) * np.cos(th)
            return [(F - drag) / m - gr * np.sin(th), dth, v * np.sin(th), v * np.cos(th), F / m, p / m, 1 / m, gr * np.sin(th)]
        a = solve_ivp(rhs, (0, KICK_T), [0, np.pi / 2, 0, 0, 0, 0, 0, 0], rtol=1e-8, atol=1e-8, max_step=4)
        y = a.y[:, -1].copy(); y[1] -= kick
        b = solve_ivp(rhs, (KICK_T, tb), y, rtol=1e-8, atol=1e-8, max_step=4)
        return np.r_[a.t, b.t], np.c_[a.y, b.y]


    def fly(eps):  # every climb is steered to the same angle at burnout, so that they compare
        k = brentq(lambda k: fly_kick(eps, k)[1][1, -1] - FPA_END, np.radians(.01), np.radians(5), xtol=1e-7)
        return fly_kick(eps, k)


    t, y = fly(n4["eps"])
    end = y[:, -1]
    pm = end[5] / end[6]
    eps_star = eps_of(pm / pc, g)                          # theorem on the reference climb
    out["climb"] = dict(m0=m0, tb=tb, mdot=mdot, v=end[0], fpa=np.degrees(end[1]), h=end[2], dv=end[4], grav=end[7],
                        pmean=pm, pmean_time=float(np.trapezoid([ambient(h)[0] for h in y[2]], t) / tb), eps_star=eps_star,
                        alt_star=brentq(lambda h: ambient(h)[0] - pm, 0, 5e4), t04=float(np.interp(.4 * P0, [ambient(h)[0] for h in y[2]][::-1], t[::-1])))
    dv = lambda e: fly(e)[1][4, -1]
    best = minimize_scalar(lambda e: -dv(e), bounds=(12, 60), method="bounded", options=dict(xatol=.02))
    out["climb"]["eps_flown"] = best.x                     # optimum with every climb flown again
    # The exact condition, pe = d(eps <pa>)/d eps along the flown climbs, at that optimum:
    mean = lambda e: (lambda q: q[5] / q[6])(fly(e)[1][:, -1])
    h = .5
    rhs_ = ((best.x + h) * mean(best.x + h) - (best.x - h) * mean(best.x - h)) / (2 * h)
    out["climb"].update(cond_pe=pc * pr_of(best.x, g), cond_rhs=rhs_, cond_mean=mean(best.x))
    energy = lambda e: (lambda q: q[0] ** 2 / 2 + G0 * q[2] / (1 + q[2] / 6371e3))(fly(e)[1][:, -1])
    out["climb"]["eps_energy"] = minimize_scalar(lambda e: -energy(e), bounds=(8, 60), method="bounded", options=dict(xatol=.05)).x
    # What stopping at N4 costs in energy, as speed at burnout; and that both peaks are the only ones.
    e4, eb, em = energy(n4["eps"]), energy(out["climb"]["eps_energy"]), energy(eps_of(P0 / pc, g))
    vb = fly(n4["eps"])[1][0, -1]
    out["climb"].update(cost7=(eb - e4) / vb, cost0=(eb - em) / vb)
    for name, f in (("dv", dv), ("energy", energy)):
        v = np.array([f(x) for x in np.linspace(8, 60, 53)])
        out["climb"]["peaks_" + name] = int(((v[1:-1] > v[:-2]) & (v[1:-1] > v[2:])).sum())
    grid = np.r_[np.linspace(6, 30, 13), np.linspace(33, 60, 10)]
    fixed = lambda e: NE * At / 1 * (pc * cf_vac(e, g) * end[6] - e * end[5])
    out["sweep"] = dict(eps=list(grid), dv=[dv(e) for e in grid], fixed=[fixed(e) for e in grid])
    e0 = eps_of(P0 / pc, g)
    out["climb"].update(eps0=e0, dv0=dv(e0), dv7=dv(n4["eps"]), dvstar=dv(best.x), epssep=eps_of(.4 * P0 / pc, g),
                        dvsep=dv(eps_of(.4 * P0 / pc, g)))
    out["path"] = dict(t=list(t), h=list(y[2]), v=list(y[0]), p=[ambient(h)[0] for h in y[2]], w=list(1 / (m0 - mdot * t)))

    for r, sl, vac in [("F-1", 263, 304), ("Merlin 1D", 282, 311), ("RD-180", 311.3, 337.8), ("RS-25", 366, 452.3)]:
        n = next(x for x in D["flown"] if x["id"] == r)
        out["real"].append([r, n["pc"] / 1e5, n["eps"], n["ispSl"], sl, sl / n["ispSl"], n["ispVac"], vac, vac / n["ispVac"], n["pe"] / P0])

    # Each design against the pad: thrust per exit area, tallest vehicle, Schmucker's limit, penalties.
    # The launch limit by Schmucker's rule instead: where the exit pressure meets his separation pressure.
    def spare(e):
        q = pr_of(e, g)
        return q * pc / P0 - (1.88 * np.sqrt((q ** (-(g - 1) / g) - 1) * 2 / (g - 1)) - 1) ** -.64
    out["climb"]["epsschm"] = brentq(spare, 5, 200)
    out["h70"] = brentq(lambda h: ambient(h)[0] - .7 * N["N4"]["pe"] / .4, 0, 2e4)
    out["rows"] = {}
    for k, n in N.items():
        g, pc = n["gamma"], n["pc"]
        out["rows"][k] = dict(FA=n["thrustSl"] / (np.pi * n["re"] ** 2), pep0=n["pe"] / P0, schm=(1.88 * n["me"] - 1) ** -.64,
            eps0=eps_of(P0 / pc, g), epsmax=eps_of(.4 * P0 / pc, g),
            loss=1 - n["cfSl"] / (cf_vac(eps_of(P0 / pc, g), g) - eps_of(P0 / pc, g) * P0 / pc),
            vacgain=n["cfVac"] / cf_vac(eps_of(P0 / pc, g), g) - 1,
            divlen=(n["length"] - n["xThroat"]))
    json.dump(out, open(HERE / "data/analysis.json", "w"), indent=1, default=float)
    print("worst disagreement with the app", worst)
    for k in ("climb", "real", "rows"): print(json.dumps(out[k], default=lambda v: float(v), indent=None).replace("}, ", "},\n"))


if __name__ == "__main__":
    main()
