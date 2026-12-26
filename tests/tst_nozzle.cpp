// The physics against published tables and values worked by hand, the contour over the
// whole range of the inputs, and the solids and their files.
#include "nozzle.h"
#include "solid.h"

#include <QTest>

#include <cmath>
#include <map>

using namespace Nozzle;

class TstNozzle : public QObject
{
    Q_OBJECT

    static bool near(double a, double b, double relative) { return std::abs(a - b) <= relative * std::abs(b); }

private slots:
    void gasDynamics()
    {
        // NACA 1135, gamma 1.4: M 2 is A/A* 1.6875, p/p0 0.1278, T/T0 0.5556; M 3 is 4.2346.
        QVERIFY(near(areaRatio(2, 1.4), 1.6875, 1e-4));
        QVERIFY(near(pressureRatio(2, 1.4), 0.1278, 1e-3));
        QVERIFY(near(temperatureRatio(2, 1.4), 0.5556, 1e-3));
        QVERIFY(near(areaRatio(3, 1.4), 4.2346, 1e-4));
        // And back again, on both sides of the throat.
        QVERIFY(near(mach(4.2346, 1.4, true), 3, 1e-4));
        QVERIFY(near(mach(areaRatio(0.3, 1.2), 1.2, false), 0.3, 1e-6));
    }

    void standardAtmosphere()
    {
        // US Standard Atmosphere 1976, by geometric altitude.
        const std::pair<double, double> table[] = {{0, 101325}, {5, 54048}, {11, 22700}, {20, 5529.3}, {30, 1197.0},
                                                   {40, 287.14}, {50, 79.779}, {60, 21.958}, {70, 5.2209}, {80, 1.0524}};
        for (const auto &[km, pa] : table)
            QVERIFY2(near(ambient(km), pa, 0.002), qPrintable(QStringLiteral("%1 km: %2 Pa").arg(km).arg(ambient(km))));
    }

    void performance()
    {
        Inputs in; // LOX / RP-1, 70 bar, 50 kN at sea level, best expansion there
        const Design d = design(in);
        QVERIFY(near(d.pe, 101325, 1e-6)); // the best expansion: exit pressure is the ambient one
        QVERIFY(near(d.thrust, 50000, 1e-9));
        QVERIFY(near(d.mdot * d.isp(d.cf) * G0, d.thrust, 1e-9));  // F = m Isp g0
        QVERIFY(near(d.mdot * d.ve, d.thrust, 1e-9));              // no pressure term when it's matched
        QVERIFY(d.cstar > 1700 && d.cstar < 1900);
        // The best ratio really is the best: a little more or less gives less thrust for the same throat.
        for (double f : {0.9, 1.1}) {
            Inputs other = in;
            other.eps = d.eps * f;
            QVERIFY(design(other).cf < d.cf);
        }
    }

    void flownEngines()
    {
        // An ideal engine does better than the real one, but not by much: vacuum Isp at the
        // published chamber pressure (bar) and expansion ratio.
        const struct { const char *name; int propellant; double pc, eps, ispVac; } engines[] = {
            {"F-1", 0, 70, 16, 304}, {"Merlin 1D", 0, 97, 16, 311}, {"RD-180", 0, 257, 36.87, 337.8}, {"RS-25", 1, 206, 69, 452.3}};
        for (const auto &e : engines) {
            Inputs in;
            in.propellant = e.propellant;
            in.pc = e.pc;
            in.eps = e.eps;
            const Design d = design(in);
            const double efficiency = e.ispVac / d.isp(d.cfVac);
            QVERIFY2(efficiency > 0.9 && efficiency < 1, qPrintable(QStringLiteral("%1: %2").arg(QLatin1String(e.name)).arg(efficiency)));
        }
    }

    void contours()
    {
        // Over everything the sliders allow: from chamber to exit without a jump, narrowing to
        // the throat, widening after it.
        for (int p = 0; p < int(Propellants.size()); ++p)
            for (double pc : {5., 70., 300.})
                for (double cr = 1.5; cr < 10.05; cr += 0.1)
                    for (double eps : {0., 1.5, 4., 12., 100., 300.})
                        for (bool bell : {true, false}) {
                            Inputs in;
                            in.propellant = p;
                            in.pc = pc;
                            in.contraction = cr;
                            in.bell = bell;
                            if (eps > 0) in.eps = eps;
                            const Design d = design(in);
                            const auto &c = d.contour;
                            for (size_t k = 1; k < c.size(); ++k) {
                                QVERIFY(c[k].first > c[k - 1].first - 1e-12);
                                if (c[k].first <= d.xThroat) QVERIFY(c[k].second <= c[k - 1].second + 1e-12);
                                else QVERIFY(c[k].second >= c[k - 1].second - 1e-12);
                            }
                            QVERIFY(near(c.back().second, d.re, 1e-9));
                            // The curves for CAD join up, and smoothly are the same wall.
                            for (size_t k = 1; k < d.curves.size(); ++k) {
                                const auto a = d.curves[k - 1].pts.back(), b = d.curves[k].pts.front();
                                QVERIFY(std::hypot(a.first - b.first, a.second - b.second) < 1e-9);
                            }
                            QCOMPARE(d.curves.front().pts.front(), c.front());
                            QVERIFY(near(d.curves.back().pts.back().first, d.length, 1e-9));
                        }
    }

    void solids()
    {
        const Design d = design(Inputs());
        const Solid::Mesh m = Solid::revolve(d.contour, d.wall, 48);
        // Closed: each edge is shared by two triangles, once in each direction.
        std::map<std::pair<quint32, quint32>, int> edges;
        for (const auto &t : m.t)
            for (int k = 0; k < 3; ++k) ++edges[{t[k], t[(k + 1) % 3]}];
        for (const auto &[e, n] : edges) QVERIFY(n == 1 && edges.count({e.second, e.first}));
        QCOMPARE(Solid::stl(m, QStringLiteral("n")).size(), qsizetype(84 + 50 * m.t.size()));

        const auto ring = Solid::cluster(4, 100);
        QVERIFY(near(std::hypot(ring[0].first - ring[1].first, ring[0].second - ring[1].second), 100, 1e-9));
        for (int n = 1; n <= 9; ++n) {
            const auto engines = Solid::cluster(n, 100);
            QCOMPARE(int(engines.size()), n);
            const QByteArray step = Solid::step(d, engines, QStringLiteral("nozzle"));
            QCOMPARE(step.count("MANIFOLD_SOLID_BREP("), n);
            QCOMPARE(step.count("ADVANCED_FACE("), n * (2 * qsizetype(d.curves.size()) + 2));
        }
    }
};

QTEST_APPLESS_MAIN(TstNozzle)
#include "tst_nozzle.moc"
