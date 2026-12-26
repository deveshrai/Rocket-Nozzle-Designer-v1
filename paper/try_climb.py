"""The climb of Section 5 with your own assumptions. Plain Python 3, nothing to install.

    python try_climb.py                    the paper's vehicle
    python try_climb.py --propellant 0.68  one thing changed (or several)
    python try_climb.py --help             what can be changed
"""
import argparse
from math import cos, exp, log, pi, radians, sin, sqrt

# Nozzle N4, from data/designs.json: gamma, chamber pressure (Pa), throat radius (m), c* (m/s), pad thrust (N), ratio.
GAMMA, PC, RT, CSTAR, PAD, N4 = (1.22, 10000000, 0.1305222597436026, 1797.085480299943, 850075.4002610298, 22.316167314162172)
ENGINES, G0, RE = 9, 9.80665, 6371e3
AT = pi * RT ** 2
MDOT = ENGINES * PC * AT / CSTAR
GF = sqrt(GAMMA) * (2 / (GAMMA + 1)) ** ((GAMMA + 1) / (2 * (GAMMA - 1)))


def air(h):  # US Standard Atmosphere 1976: pressure and temperature
    H, p, T = 6356766 * h / (6356766 + h), 101325.0, 288.15
    for top, base, L in ((11e3, 0, -.0065), (20e3, 11e3, 0), (32e3, 20e3, .001), (47e3, 32e3, .0028),
                         (51e3, 47e3, 0), (71e3, 51e3, -.0028), (1.5e5, 71e3, -.002)):
        d = min(H, top) - base
        p *= exp(-.0341632 * d / T) if L == 0 else (T / (T + L * d)) ** (.0341632 / L)
        T += L * d
        if H <= top: break
    return p, T


AIR = [air(50.0 * i) for i in range(3001)]
def air_at(h):
    x = min(max(h, 0) / 50, 2999.0); i = int(x); f = x - i
    (p, T), (q, U) = AIR[i], AIR[i + 1]
    return p + f * (q - p), T + f * (U - T)


def root(f, a, b, n=60, tol=0):  # bisection
    s = f(a) > 0
    for _ in range(n):
        m = (a + b) / 2
        if (f(m) > 0) == s: a = m
        else: b = m
        if b - a < tol: break
    return (a + b) / 2


def ratio(x): return GF / (x ** (1 / GAMMA) * sqrt(2 * GAMMA / (GAMMA - 1) * (1 - x ** ((GAMMA - 1) / GAMMA))))
def cf_vacuum(eps):
    x = exp(root(lambda y: ratio(exp(y)) - eps, log(1e-7), log(.5)))
    return GF * sqrt(2 * GAMMA / (GAMMA - 1) * (1 - x ** ((GAMMA - 1) / GAMMA))) + x * eps


def climb(eps, kick, a, cv):
    m0 = ENGINES * PAD / (a.tw * G0)
    burn = a.propellant * m0 / MDOT
    k = .5 * pi * (a.diameter / 2) ** 2 * a.drag / 287.053
    def rate(t, y, turn):
        v, th, h = y
        p, T = air_at(h)
        r = RE + h; g = G0 * (RE / r) ** 2
        thrust = ENGINES * AT * (PC * cv - eps * p)
        return ((thrust - k * p / T * v * v) / (m0 - MDOT * t) - g * sin(th), -(g / v - v / r) * cos(th) if turn else 0, v * sin(th))
    y, t = (0.0, pi / 2, 0.0), 0.0
    for end, turn in ((12.0, False), (burn, True)):
        n = int((end - t) / .5) + 1; d = (end - t) / n
        for _ in range(n):
            A = rate(t, y, turn); B = rate(t + d / 2, [i + d / 2 * j for i, j in zip(y, A)], turn)
            C = rate(t + d / 2, [i + d / 2 * j for i, j in zip(y, B)], turn); D = rate(t + d, [i + d * j for i, j in zip(y, C)], turn)
            y = [i + d / 6 * (p + 2 * q + 2 * r + s) for i, p, q, r, s in zip(y, A, B, C, D)]; t += d
        if not turn: y = (y[0], y[1] - kick, y[2])
    return y


def burnout(eps, a):  # steered to the wanted angle; speed, height, energy per kg
    cv = cf_vacuum(eps)
    kick = root(lambda k: climb(eps, k, a, cv)[1] - radians(a.angle), radians(.01), radians(5), tol=1e-6)
    v, _, h = climb(eps, kick, a, cv)
    return v, h, v * v / 2 + G0 * h / (1 + h / RE)


def main():
    q = argparse.ArgumentParser(description="The best area ratio for a climb, by energy at burnout.")
    q.add_argument("--tw", type=float, default=1.4, help="thrust to weight at lift-off (paper: 1.4)")
    q.add_argument("--propellant", type=float, default=.72, help="first-stage propellant, share of lift-off mass (0.72)")
    q.add_argument("--drag", type=float, default=.35, help="drag coefficient (0.35)")
    q.add_argument("--diameter", type=float, default=4.5, help="vehicle diameter in metres (4.5)")
    q.add_argument("--angle", type=float, default=25, help="angle above the horizon at burnout, degrees (25)")
    a = q.parse_args()
    print("Flying the climbs, please wait ...", flush=True)
    lo, hi = 12.0, 60.0  # golden section
    s = (sqrt(5) - 1) / 2
    x, y = hi - s * (hi - lo), lo + s * (hi - lo)
    fx, fy = burnout(x, a)[2], burnout(y, a)[2]
    while hi - lo > .05:
        if fx > fy: hi, y, fy = y, x, fx; x = hi - s * (hi - lo); fx = burnout(x, a)[2]
        else: lo, x, fx = x, y, fy; y = lo + s * (hi - lo); fy = burnout(y, a)[2]
    best = (lo + hi) / 2
    v, h, e = burnout(N4, a)
    print(f"Best area ratio       {best:.1f}   (paper's vehicle: 28.0)")
    print(f"Launch limit          {ratio(.4 * 101325 / PC):.1f}")
    print(f"Stopping at N4 costs  {(burnout(best, a)[2] - e) / v:.1f} m/s at burnout")
    print(f"N4 at burnout         {v:.0f} m/s at {h / 1000:.0f} km")


if __name__ == "__main__":
    main()
