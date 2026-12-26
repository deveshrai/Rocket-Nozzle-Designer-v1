<p align="center"><img src="icons/app-icon.svg" width="120" alt=""></p>
<h1 align="center">Rocket Nozzle Designer</h1>
<p align="center">Pick a propellant, a chamber pressure and a thrust. Get the nozzle: its shape, its performance,<br>
a 3D model, and files for CAD and 3D printing. For Mac and Android.</p>
<p align="center"><a href="https://github.com/deveshrai/Rocket-Nozzle-Designer-v1/releases/latest"><b>Download for Mac or Android</b></a></p>

![The bell growing as the design altitude goes from sea level to 25 km](docs/altitude.gif)

*Raising the design altitude: the best bell for thin air is much larger, and past a point its
flow would separate from the wall at sea level. The app says so instead of quoting a thrust.*

## What it does

- **Five propellants**: LOX / RP-1, LOX / LH2, LOX / methane, N2O / HTPB and 90% H2O2.
- **Size it your way**: by the thrust you want at an altitude, or by the throat's diameter.
- **Expansion**: the best ratio for a design altitude, or one you set.
- **Contour**: a Rao 80% bell or a 15° cone.
- **Performance**: thrust and specific impulse at the design altitude, at sea level and in
  vacuum; thrust coefficient, c*, propellant flow, exhaust velocity, exit Mach number,
  pressure and temperature.
- **Structure**: wall thickness and mass for six materials, with a safety factor.
- **Clusters** of up to nine engines.
- **Export**: STL, STEP and CSV.

Every number and drawing follows the sliders as you move them. Nothing goes online: the
Android app doesn't ask for a single permission.

## See it

### In 3D

Drag to turn, right-drag or use two fingers to slide, scroll or pinch to zoom, double-click to
see it all.

![Turning the model, adding engines, changing the material](docs/model.gif)

### The flow inside

Colored by Mach number, with Mach, pressure and temperature along the nozzle below it.

![The flow as the chamber pressure rises from 70 to 250 bar](docs/flow.gif)

### More

| A 50 kN sea-level engine | A hydrogen upper stage, designed for 25 km |
|---|---|
| ![](docs/profile.png) | ![](docs/upper-stage.png) |
| **A cluster of five** | **In a copper alloy** |
| ![](docs/cluster.png) | ![](docs/model.png) |

On a phone, the nozzle is on top and the settings, results and exports are tabs below it. On a
tablet it looks much like the Mac app.

<p align="center"><img src="docs/android.png" width="620" alt="The app on an Android phone"></p>

## Install

Get the files from [Releases](https://github.com/deveshrai/Rocket-Nozzle-Designer-v1/releases/latest).

**Mac** (macOS 14.4 or later, Apple Silicon or Intel): open the `.dmg` and drag the app to
Applications. The app isn't notarized by Apple, so macOS blocks it the first time. Try to open
it once, then go to **System Settings › Privacy & Security**, scroll down, and choose **Open
Anyway**.

**Android** (9 or later, 64-bit ARM): open the `.apk` on the device and allow your browser or
file manager to install apps when Android asks.

## The exports

| File | What's in it | Good for |
|---|---|---|
| **STEP** | A real solid for each engine, with true curved surfaces: 14 faces, not thousands of triangles | CAD: measure it, cut it, add flanges and cooling channels |
| **STL** | A watertight mesh in millimetres | 3D printing |
| **CSV** | The inner wall, point by point, with Mach number, p/pc and T/Tc | Spreadsheets, your own analysis |

The STEP files are checked with [Open CASCADE](https://dev.opencascade.org), which FreeCAD and
KiCad use to read them: 80 designs across the settings' range, each one a valid closed solid
whose volume matches its STL. (As exported, the STL is about 0.1% off: its circles have 96 sides.)

From a terminal, the Mac app writes all three and quits:

```sh
"/Applications/Rocket Nozzle Designer.app/Contents/MacOS/Rocket Nozzle Designer" \
    --cluster 5 --altitude 10 --export ~/Desktop/nozzle
```

## The physics

Ideal-rocket theory: steady, one-dimensional, isentropic flow of a perfect gas whose
composition stays as it was in the chamber.

The gas sets the characteristic velocity, from its heat capacity ratio $\gamma$, chamber
temperature $T_c$ and gas constant $R$:

$$c^* = \frac{\sqrt{R\,T_c}}{\sqrt{\gamma}\,\left(\frac{2}{\gamma+1}\right)^{\frac{\gamma+1}{2(\gamma-1)}}}$$

The expansion ratio $\varepsilon = A_e/A_t$ sets the exit Mach number $M_e$:

$$\varepsilon = \frac{1}{M_e}\left[\frac{2}{\gamma+1}\left(1+\frac{\gamma-1}{2}M_e^2\right)\right]^{\frac{\gamma+1}{2(\gamma-1)}}$$

And the thrust follows from the thrust coefficient, $F = C_F\,p_c\,A_t$:

$$C_F = \sqrt{\frac{2\gamma^2}{\gamma-1}\left(\frac{2}{\gamma+1}\right)^{\frac{\gamma+1}{\gamma-1}}\left[1-\left(\frac{p_e}{p_c}\right)^{\frac{\gamma-1}{\gamma}}\right]} + \frac{p_e-p_a}{p_c}\,\varepsilon$$

- **Best expansion** makes the exit pressure equal to the air's at the design altitude (US
  Standard Atmosphere 1976), up to a ratio of 300.
- **Separation** at sea level is flagged when the exit pressure is below 0.4 of the air's
  (Summerfield's criterion).
- **The contour**: a chamber whose volume comes from L*, a 30° converging cone, arcs of 1.5
  and 0.382 throat radii either side of the throat, then a parabola with Rao's angles, or a
  cone.
- **The wall**: thin-walled hoop stress at the chamber, the same thickness all along, at least
  1 mm.

### What it leaves out

Real engines come in a few percent lower: there's no boundary layer, divergence loss,
incomplete combustion or change of chemistry along the way. The propellants are typical
values, not a chemical-equilibrium calculation like NASA's CEA, except that LOX / LH2 is fitted
to one: its exhaust recombines as it expands, which gives back too much energy to ignore. Cooling, thermal stress,
buckling and the injector aren't considered at all.

> [!WARNING]
> This is for learning, comparing ideas and first sketches. Don't build and fire something
> from its numbers alone: rocket engines can explode and kill.

## Build it

You need Qt 6.9 or later with Qt Shader Tools (6.12 is what the downloads use), CMake and a
C++17 compiler.

```sh
cmake -B build -DCMAKE_PREFIX_PATH=~/Qt/6.12.0/macos
cmake --build build
ctest --test-dir build
```

Or open `CMakeLists.txt` in Qt Creator, or in
[Quarry](https://github.com/deveshrai/qt-android-fullport) on an Android tablet.
`tools/make-dmg.sh` and `tools/make-apk.sh` make the downloads, and `tools/pictures.sh` the
pictures on this page.

| | |
|---|---|
| `src/nozzle.cpp` | The physics and the contour. No Qt in it |
| `src/solid.cpp` | The solid, clusters, and the STL and STEP files |
| `src/designer.cpp` | The settings and the results the window shows |
| `src/plots.cpp` | The profile and flow drawings |
| `src/scene.cpp`, `src/sceneview.cpp` | The 3D view, drawn by the graphics chip |
| `qml/` | The window |
| `tests/` | The physics against published tables, every contour the sliders allow, the solids |

It should build for Windows and Linux too, but nobody has tried yet.

## The paper

[**Designing for the Thickest Air**](paper/Designing-for-the-Thickest-Air.pdf) (PDF, 5 pages,
[doi:10.5281/zenodo.25659000](https://doi.org/10.5281/zenodo.25659000)): the
mathematics of nozzles that must work at sea level, and eight launch nozzles made with this app.
Its sources, and how AI was used for it, are in [`paper/`](paper).

## Citing it

> Rai, D. (2026). *Rocket Nozzle Designer* (Version 1.0.1) [Computer software]. Zenodo.
> https://doi.org/10.5281/zenodo.25658603

[10.5281/zenodo.25658602](https://doi.org/10.5281/zenodo.25658602) always leads to the newest version.

## Where it comes from

It began as a sample app for [PeroxIDE](https://github.com/deveshrai/perox-tools), written in
Rust, and was then ported to Qt as a sample for
[Quarry](https://github.com/deveshrai/qt-android-fullport). This is the Qt version as an app of
its own, with a better STEP export, the full standard atmosphere, and fixes.

## License

[MIT](LICENSE) or [Apache-2.0](LICENSE-APACHE), as you like. The downloads include Qt, under
the LGPL version 3: see [THIRD-PARTY.md](THIRD-PARTY.md).

The paper is under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
