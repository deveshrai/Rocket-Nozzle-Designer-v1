// Makes the README's pictures: runs the real app, moves its settings and writes what its
// window shows, frame by frame, as PNG files (tools/pictures.sh turns them into GIFs).
//   pictures FOLDER
#include "designer.h"

#include <QDir>
#include <QElapsedTimer>
#include <QGuiApplication>
#include <QImage>
#include <QQmlApplicationEngine>
#include <QQuickItem>
#include <QQuickStyle>
#include <QQuickWindow>

#include <functional>

namespace {

QQuickWindow *window;
Designer *designer;
QDir folder;

void wait(int ms)
{
    QElapsedTimer t;
    t.start();
    do QCoreApplication::processEvents(QEventLoop::AllEvents, 5); while (t.elapsed() < ms);
}

void grab(const QString &file)
{
    const QImage image = window->grabWindow();
    if (image.isNull() || !image.save(folder.filePath(file))) qFatal("no picture: %s", qPrintable(file));
}

void set(const char *name, const QVariant &value) { designer->setProperty(name, value); }
void view(int index) { window->setProperty("view", index); }

// The inputs' page, scrolled so that `y` (in the app's own units) is at its top.
void scrollInputs(double y)
{
    std::function<QQuickItem *(QQuickItem *)> find = [&](QQuickItem *i) -> QQuickItem * {
        if (i->isVisible() && i->inherits("QQuickFlickable")) return i;
        for (QQuickItem *c : i->childItems())
            if (QQuickItem *f = find(c)) return f;
        return nullptr;
    };
    if (QQuickItem *f = find(window->contentItem()))
        f->setProperty("contentY", std::clamp(y, 0.0, std::max(0.0, f->property("contentHeight").toDouble() - f->height())));
}

void still(const QString &file)
{
    wait(400); // the 3D view smooths its edges once it stands still
    grab(file + QStringLiteral(".png"));
}

// `frames` pictures in a folder; step(t), t from 0 to 1, slow at both ends.
class Film
{
public:
    explicit Film(const QString &name) : m_name(name) { folder.mkpath(name); }
    void move(int frames, const std::function<void(double)> &step)
    {
        for (int k = 1; k <= frames; ++k) {
            const double t = double(k) / frames;
            step(t * t * (3 - 2 * t));
            wait(5);
            grab(QStringLiteral("%1/%2.png").arg(m_name).arg(m_frame++, 4, 10, QLatin1Char('0')));
        }
    }
    void hold(int frames) { move(frames, [](double) {}); }

private:
    QString m_name;
    int m_frame = 0;
};

double mix(double a, double b, double t) { return a + (b - a) * t; }
double snap(double v, double step) { return std::round(v / step) * step; }

} // namespace

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    if (argc < 2) return 1;
    folder.setPath(QString::fromLocal8Bit(argv[1]));
    folder.mkpath(QStringLiteral("."));
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    QQmlApplicationEngine engine;
    engine.loadFromModule("NozzleDesigner", "Main");
    window = qobject_cast<QQuickWindow *>(engine.rootObjects().value(0));
    designer = Designer::instance();
    if (!window || !designer) return 1;
    window->resize(1400, 880);
    wait(800);

    // Stills.
    view(0);
    still(QStringLiteral("profile"));
    view(2);
    still(QStringLiteral("flow"));
    view(1);
    set("material", 0);
    still(QStringLiteral("model"));
    set("material", 1);
    scrollInputs(1e6);
    set("cluster", 5);
    still(QStringLiteral("cluster"));
    set("cluster", 1);
    view(0);
    set("propellant", 1);
    set("altitude", 25);
    scrollInputs(400);
    still(QStringLiteral("upper-stage"));
    set("propellant", 0);
    set("altitude", 0);

    { // The design altitude: the bell grows for thinner air, the exhaust separates at sea level.
        Film f(QStringLiteral("altitude"));
        view(0);
        scrollInputs(400);
        wait(300);
        f.hold(10);
        f.move(70, [](double t) { set("altitude", snap(mix(0, 25, t), 0.5)); });
        f.hold(16);
        f.move(44, [](double t) { set("altitude", snap(mix(25, 0, t), 0.5)); });
        f.hold(4);
    }
    { // In 3D: turned round, then more engines, then another material.
        Film f(QStringLiteral("model"));
        view(1);
        scrollInputs(1e6);
        designer->resetView();
        wait(400);
        f.hold(6);
        double last = 0;
        f.move(56, [&](double t) { designer->view()->turnBy((t - last) * 420, (t - last) * 24); last = t; });
        for (int n : {3, 5, 9}) {
            set("cluster", n);
            f.hold(13);
        }
        last = 0;
        f.move(40, [&](double t) { designer->view()->turnBy((t - last) * -420, (t - last) * -24); last = t; });
        set("material", 0);
        f.hold(16);
        set("material", 1);
        set("cluster", 1);
        f.hold(6);
    }
    { // The flow, as the chamber pressure rises, for a bell and a cone.
        Film f(QStringLiteral("flow"));
        view(2);
        scrollInputs(0);
        wait(300);
        f.hold(10);
        f.move(56, [](double t) { set("pc", snap(mix(70, 250, t), 1)); });
        f.hold(12);
        f.move(40, [](double t) { set("pc", snap(mix(250, 70, t), 1)); });
        f.hold(4);
    }
    return 0;
}
