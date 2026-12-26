"""How far the climb's best area ratios move when its assumptions change, one at a time.
Its own small integrator (RK4), so it also checks analysis.py. Writes data/sensitivity.json."""
import json, pathlib
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from scipy.optimize import brentq, minimize_scalar
from analysis import N, G0, ambient, cf_vac, eps_of

HERE = pathlib.Path(__file__).parent
n = N["N4"]
g, pc, At, NE = n["gamma"], n["pc"], np.pi * n["rt"] ** 2, 9
MDOT = NE * pc * At / n["cstar"]
HS = np.linspace(0, 1.5e5, 6001)
AIR = np.array([ambient(h) for h in HS])
BASE = dict(tw=1.4, prop=.72, cd=.35, angle=25.0)


def climb(eps, kick, tw, prop, cd, angle, dt=.25):
    m0 = NE * n["thrustSl"] / (tw * G0)
    tb = prop * m0 / MDOT
    cv, S = cf_vac(eps, g), np.pi * 2.25 ** 2
    def rhs(t, y, turning):
        v, th, h, _, _ = y
        p, T = np.interp(h, HS, AIR[:, 0]), np.interp(h, HS, AIR[:, 1])
        m, r = m0 - MDOT * t, 6371e3 + h
        gr = G0 * (6371e3 / r) ** 2
        F = NE * At * (pc * cv - eps * p)
        a = (F - .5 * p / (287.053 * T) * v * v * S * cd) / m - gr * np.sin(th)
        return np.array([a, -(gr / v - v / r) * np.cos(th) if turning else 0, v * np.sin(th), F / m, p / m])
    y, t = np.array([0, np.pi / 2, 0, 0, 0.]), 0.
    for end, turning in ((12., False), (tb, True)):
        k = int(np.ceil((end - t) / dt)); d = (end - t) / k
        for _ in range(k):
            a = rhs(t, y, turning); b = rhs(t + d / 2, y + d / 2 * a, turning)
            c = rhs(t + d / 2, y + d / 2 * b, turning); e = rhs(t + d, y + d * c, turning)
            y = y + d / 6 * (a + 2 * b + 2 * c + e); t += d
        if not turning: y[1] -= kick
    return y, tb, m0


def flown(eps, **a):  # steered to the wanted angle at burnout
    k = brentq(lambda k: climb(eps, k, **a)[0][1] - np.radians(a["angle"]), np.radians(.01), np.radians(6), xtol=1e-6)
    return climb(eps, k, **a)[0]


def energy(y): return y[0] ** 2 / 2 + G0 * y[2] / (1 + y[2] / 6371e3)


def case(c):
    name, change = c
    a = {**BASE, **change}
    best = lambda f: minimize_scalar(lambda e: -f(flown(e, **a)), bounds=(12, 60), method="bounded", options=dict(xatol=.05)).x
    d, e = best(lambda y: y[3]), best(energy)
    y0, y1 = flown(n["eps"], **a), flown(e, **a)
    return name, dict(dv=d, energy=e, cost=(energy(y1) - energy(y0)) / y0[0], h=y0[2], v=y0[0])


CASES = [("As in the paper", {}), ("Pad thrust to weight 1.25", dict(tw=1.25)), ("Pad thrust to weight 1.55", dict(tw=1.55)),
         ("Propellant 65%", dict(prop=.65)), ("Propellant 78%", dict(prop=.78)), ("Drag 0.2", dict(cd=.2)), ("Drag 0.5", dict(cd=.5)),
         ("Burnout angle 15°", dict(angle=15.)), ("Burnout angle 40°", dict(angle=40.))]
if __name__ == "__main__":
    with ProcessPoolExecutor(5) as ex: out = dict(ex.map(case, CASES))
    out["limit"] = eps_of(.4 * 101325 / pc, g)
    json.dump(out, open(HERE / "data/sensitivity.json", "w"), indent=1, default=float)
    for k, v in out.items(): print(k, v if k == "limit" else {a: round(float(b), 1) for a, b in v.items()})
