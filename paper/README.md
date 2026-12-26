# Designing for the Thickest Air

[`Designing-for-the-Thickest-Air.pdf`](Designing-for-the-Thickest-Air.pdf): the paper, by Devesh Rai
([doi:10.5281/zenodo.25659000](https://doi.org/10.5281/zenodo.25659000)). The designs were made with
[Rocket Nozzle Designer](https://github.com/deveshrai/Rocket-Nozzle-Designer-v1) ([doi:10.5281/zenodo.25658603](https://doi.org/10.5281/zenodo.25658603)). The eight nozzles as STEP, STL and CSV are
with the [1.0.1 release](https://github.com/deveshrai/Rocket-Nozzle-Designer-v1/releases/tag/v1.0.1).

These are calculations with an ideal model. Nothing was built or tested, and the paper has not been peer reviewed. The
designs are not suitable for building and firing.

**Use of AI.** Claude (Anthropic), working in Claude Code at the author's direction, drafted the text, derivations, analysis code, simulation and figures. It also chose the design cases, ran the numerical checks, and calculated the hydrogen gas properties now used in the application. Gemini (Google) was used to expand the author's short review notes; its text supplied the proof that the frozen-path optimum is a maximum.

**The author's part, in their own words.** “I built Rocket Nozzle Designer specifically with the amateur rocketist in mind. The idea is to go from parameter to curve quickly. [The paper leads with an area ratio of] 28.0 to value early thrust more. [I doubted the assumption of attached flow] because the ideal thrust equation assumes smooth, fully attached, shock-free flow all the way to the nozzle rim. In real life there are factors related to engineering, material physics, even actual atmospheric parameters at different launch sites.”

License: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The app has its own, [MIT](../LICENSE) or [Apache-2.0](../LICENSE-APACHE).

## Making it again

Clone this repository and run the steps below from its folder. They need Qt 6.12,
CMake, Ninja, Python with `requirements.txt`, and the fonts STIX Two and Avenir Next (both come with macOS).

```sh
cmake -G Ninja -B build-paper -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
    -DCMAKE_PREFIX_PATH=~/Qt/6.12.0/macos \
    -DCMAKE_PROJECT_RocketNozzleDesigner_INCLUDE=$PWD/paper/designs.cmake
cmake --build build-paper --target designs
./build-paper/designs paper      # the app designs the nozzles: data/designs.json, img/, cad/
python paper/analysis.py         # checks them independently, flies the climb: data/analysis.json
python paper/sensitivity.py      # the same climb with other assumptions: data/sensitivity.json
python paper/hydrogen.py         # where the hydrogen values come from
python paper/figures.py && python paper/hero.py && python paper/build.py
```

The paper reads most of its numbers from the two JSON files. The app's own source isn't changed.

`try_climb.py` flies the climb with your own assumptions. It needs only plain Python 3, so it also runs on a tablet.
