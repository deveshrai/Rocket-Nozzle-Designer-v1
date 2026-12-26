// The paper's nozzles: runs the real Rocket Nozzle Designer, sets its sliders to each design,
// and writes down what it says (designs.json), its CAD files and its views.
//   designs FOLDER
#include "designer.h"

#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QGuiApplication>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlApplicationEngine>
#include <QQuickItem>
#include <QQuickStyle>
#include <QQuickWindow>

#include <cmath>
#include <functional>

namespace {
struct Case { const char *id; int prop; double pc, thrustSl, altitude, eps, cr, lstar; bool bell; int material; int cluster; };
// eps 0: the best for the altitude. thrustSl: kN wanted on the pad.
const Case Nozzles[] = {
    {"N1", 0,  70,   50, 0, 0, 4.0, 1.10, true,  1, 1}, // pathfinder
    {"N2", 4,  40,    5, 0, 0, 6.0, 1.60, true,  2, 1}, // peroxide sled
    {"N3", 3,  45,   30, 3, 0, 4.0, 1.80, true,  2, 1}, // hybrid sounding rocket
    {"N4", 0, 100,  850, 7, 0, 2.5, 1.10, true,  1, 9}, // kerosene booster
    {"N5", 0, 100,  850, 7, 0, 2.5, 1.10, false, 1, 1}, // the same, as a cone
    {"N6", 0, 250, 2000, 7, 0, 2.0, 1.10, true,  1, 1}, // staged-combustion kerosene
    {"N7", 2, 300, 2200, 7, 0, 2.0, 1.00, true,  1, 5}, // methane booster
    {"N8", 1, 200, 1500, 7, 0, 2.0, 0.85, true,  1, 1}, // hydrogen core
};
// Engines that have flown, at their published chamber pressure (bar) and area ratio.
struct Real { const char *id; int prop; double pc, eps; };
const Real Flown[] = {{"F-1", 0, 70, 16}, {"Merlin 1D", 0, 97, 16}, {"RD-180", 0, 257, 36.87}, {"RS-25", 1, 206, 69}};

QQuickWindow *window;
Designer *designer;

void wait(int ms)
{
    QElapsedTimer t;
    t.start();
    do QCoreApplication::processEvents(QEventLoop::AllEvents, 5); while (t.elapsed() < ms);
}
void set(const char *n, const QVariant &v) { if (!designer->setProperty(n, v)) qFatal("no property %s", n); }

QJsonObject record(const QString &id)
{
    const auto &d = designer->design();
    QJsonObject o{{"id", id}, {"propellant", d.p.name}, {"gamma", d.g}, {"tc", d.p.tc}, {"molar", d.p.molar}, {"material", d.material.name},
                  {"pc", d.pc}, {"pa", d.pa}, {"eps", d.eps}, {"me", d.me}, {"pe", d.pe}, {"te", d.te}, {"cstar", d.cstar},
                  {"cf", d.cf}, {"cfSl", d.cfSl}, {"cfVac", d.cfVac}, {"isp", d.isp(d.cf)}, {"ispSl", d.isp(d.cfSl)}, {"ispVac", d.isp(d.cfVac)},
                  {"thrust", d.thrust}, {"thrustSl", d.thrustAt(d.cfSl)}, {"thrustVac", d.thrustAt(d.cfVac)}, {"mdot", d.mdot}, {"ve", d.ve},
                  {"rt", d.rt}, {"re", d.re}, {"rc", d.rc}, {"length", d.length}, {"xThroat", d.xThroat}, {"wall", d.wall}, {"stress", d.stress},
                  {"mass", d.mass}, {"separates", d.separatesAtSeaLevel()}, {"altitude", designer->property("altitude").toDouble()},
                  {"thrustSlider", designer->property("thrust").toDouble()}, {"warning", designer->warning()}};
    const auto [n, e] = Nozzle::raoAngles(d.eps);
    o["thetaN"] = n;
    o["thetaE"] = e;
    QJsonArray c;
    for (const auto &[x, r] : d.contour) c.append(QJsonArray{x, r});
    o["contour"] = c;
    QJsonArray shown;
    for (const auto &list : {designer->performance(), designer->geometry(), designer->structure()})
        for (const auto &r : list) shown.append(QJsonObject::fromVariantMap(r.toMap()));
    o["readouts"] = shown;
    return o;
}

void grab(const QString &file, QQuickItem *item = nullptr)
{
    wait(450);
    QImage i = window->grabWindow();
    if (item) {
        const double s = double(i.width()) / window->width();
        const QRectF r = item->mapRectToScene(QRectF(0, 0, item->width(), item->height()));
        i = i.copy(QRectF(r.topLeft() * s, r.size() * s).toRect());
    }
    if (i.isNull() || !i.save(file)) qFatal("no picture %s", qPrintable(file));
}
} // namespace

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    if (argc < 2) return 1;
    const QDir out(QString::fromLocal8Bit(argv[1]));
    out.mkpath("data");
    out.mkpath("img");
    out.mkpath("cad");
    QQuickStyle::setStyle("Basic");
    QQmlApplicationEngine engine;
    engine.loadFromModule("NozzleDesigner", "Main");
    window = qobject_cast<QQuickWindow *>(engine.rootObjects().value(0));
    designer = Designer::instance();
    if (!window || !designer) return 1;
    window->resize(1400, 880);
    wait(800);

    QJsonArray nozzles, flown;
    QStringList cad;
    for (const Case &c : Nozzles) {
        set("propellant", c.prop);
        set("pc", c.pc);
        set("altitude", c.altitude);
        set("expMode", c.eps > 0 ? 1 : 0);
        if (c.eps > 0) set("eps", c.eps);
        set("contraction", c.cr);
        set("lstar", c.lstar);
        set("contour", c.bell ? 0 : 1);
        set("material", c.material);
        set("cluster", 1);
        // The app sizes by the thrust at the design altitude: the one that gives thrustSl on
        // the pad, to the slider's half kN.
        const auto &d = designer->design();
        set("thrust", std::round(c.thrustSl * d.cf / d.cfSl * 2) / 2);
        QJsonObject o = record(c.id);
        o["bell"] = c.bell;
        o["contraction"] = c.cr;
        o["lstar"] = c.lstar;
        nozzles.append(o);
        const QString id = c.id;
        window->setProperty("view", 1);
        wait(100);
        designer->view()->lookFrom(-52, 16);
        grab(out.filePath("img/" + id + "-3d.png"), designer->view());
        window->setProperty("view", 0);
        grab(out.filePath("img/" + id + "-app.png"));
        window->setProperty("view", 2);
        grab(out.filePath("img/" + id + "-flow.png"));
        if (c.cluster > 1) {
            set("cluster", c.cluster);
            window->setProperty("view", 1);
            wait(100);
            designer->view()->lookFrom(-40, 22);
            grab(out.filePath("img/" + id + "-cluster.png"), designer->view());
            // From behind, for the title page.
            designer->view()->lookFrom(142, 14);
            designer->view()->zoomBy(1.25);
            grab(out.filePath("img/" + id + "-behind.png"), designer->view());
            set("cluster", 1);
        }
        cad << id;
    }
    // The CAD files last: each one saved shows a message over the window for a while.
    for (int i = 0; i < cad.size(); ++i) {
        const Case &c = Nozzles[i];
        set("propellant", c.prop);
        set("pc", c.pc);
        set("altitude", c.altitude);
        set("expMode", c.eps > 0 ? 1 : 0);
        set("contraction", c.cr);
        set("lstar", c.lstar);
        set("contour", c.bell ? 0 : 1);
        set("material", c.material);
        set("thrust", nozzles[i].toObject()["thrustSlider"].toDouble());
        if (std::abs(designer->design().rt - nozzles[i].toObject()["rt"].toDouble()) > 1e-12) qFatal("another %s", c.id);
        const QString to = out.filePath("cad/" + cad[i]);
        designer->exportTo(to);
    }
    set("altitude", 0);
    set("expMode", 1);
    for (const Real &r : Flown) {
        set("propellant", r.prop);
        set("pc", r.pc);
        set("eps", r.eps);
        flown.append(record(r.id));
    }
    QFile f(out.filePath("data/designs.json"));
    if (!f.open(QIODevice::WriteOnly)) return 1;
    f.write(QJsonDocument(QJsonObject{{"nozzles", nozzles}, {"flown", flown}}).toJson());
    return 0;
}
