// The DOI Zenodo reserves for this record, once there is one: "10.5281/zenodo.…"
#let doi = "10.5281/zenodo.25659000"
#let D = json("data/designs.json")
#let A = json("data/analysis.json")
#let N = (:)
#for n in D.nozzles { N.insert(n.id, n) }
#let c = A.climb
#let f(x, d: 0) = {
  let s = str(calc.round(calc.abs(x), digits: d))
  let p = s.split(".")
  let (i, r) = (p.at(0), "")
  while i.len() > 3 { r = "," + i.slice(-3) + r; i = i.slice(0, -3) }
  let frac = if p.len() > 1 { p.at(1) } else { "" }
  while frac.len() < d { frac += "0" }
  (if x < 0 { "−" } else { "" }) + i + r + (if d > 0 { "." + frac } else { "" })
}
// The factor of the loss estimate, for N4's gas and pressure matched at sea level.
#let est = {
  let (g, q) = (N.N4.gamma, 101325 / N.N4.pc)
  let m2 = 2 / (g - 1) * (calc.pow(q, -(g - 1) / g) - 1)
  let cm = N.N4.cfSl / (1 - A.rows.N4.loss)
  (k: .5 * c.eps0 * q / cm * g * m2 / (m2 - 1), m: calc.sqrt(m2), cm: cm)
}
#let navy = rgb("#0d1a2f"); #let blue = rgb("#1c5fb4"); #let hot = rgb("#f47230"); #let soft = rgb("#5c6675"); #let pale = rgb("#f1f5fb")
#let sans = "Avenir Next"

#set document(author: "Devesh Rai", title: "Designing for the Thickest Air: the mathematics of sea-level rocket nozzles")
#set page(paper: "a4", margin: (x: 17mm, top: 17mm, bottom: 16mm), columns: 2,
  header: context if counter(page).get().first() > 1 { text(font: sans, size: 7.2pt, fill: soft)[Designing for the Thickest Air #h(1fr) The mathematics of sea-level rocket nozzles]; linebreak(); v(-4pt); line(length: 100%, stroke: .4pt + rgb("#ccd3dd")) },
  footer: context align(center, text(font: sans, size: 7.4pt, fill: soft, counter(page).display())))
#set columns(gutter: 6.5mm)
#set text(font: "STIX Two Text", size: 9.6pt, lang: "en")
#show math.equation: set text(font: "STIX Two Math")
#set par(justify: true, leading: .56em, spacing: .56em, first-line-indent: 1.1em)
#set math.equation(numbering: n => text(font: "STIX Two Text", size: 8.6pt, fill: soft)[(#n)])
#show math.equation.where(block: true): set block(spacing: .78em)
#show ref: it => if it.element != none and it.element.func() == math.equation { link(it.element.location())[(#numbering("1", ..counter(math.equation).at(it.element.location())))] } else { it }
#set heading(numbering: "1")
#show heading: it => block(above: 1.15em, below: .6em, sticky: true, text(font: sans, size: 10.6pt, weight: "bold", fill: navy)[#text(fill: hot, counter(heading).display()) #h(.35em) #it.body])
#show figure.caption: it => align(left, par(first-line-indent: 0pt, justify: false, leading: .48em, text(font: sans, size: 7.3pt, fill: soft)[#text(weight: "bold", fill: navy)[#it.supplement #context it.counter.display()] #h(.2em) #it.body]))
#set figure(gap: 5pt)
#show figure: set block(spacing: 1em)
#show figure.where(kind: table): set figure.caption(position: top)
#let theorem(title, body) = block(width: 100%, fill: pale, inset: (left: 9pt, right: 8pt, y: 7pt), radius: 3pt, spacing: .9em, stroke: (left: 2.2pt + blue))[#set par(first-line-indent: 0pt); #text(font: sans, weight: "bold", size: 8.4pt, fill: blue)[#title] #h(.3em) #body]
#let id(x) = text(font: sans, weight: "semibold", size: .92em, x)
#let cite(..n) = [\[#n.pos().map(str).join(", ")\]]

// ---- Title ----
#place(top + center, float: true, scope: "parent", clearance: 13pt)[
  #block(width: 100%, height: 77mm)[
    #place(top + left, dx: -17mm, dy: -17mm, image("img/hero.png", width: 210mm, height: 94mm))
    #place(top + left, dy: 0mm, block(width: 98mm)[
      #set par(justify: false, first-line-indent: 0pt)
      #set align(left)
      #text(font: sans, size: 8pt, weight: "semibold", tracking: 1.3pt, fill: hot)[SEA-LEVEL PROPULSION]
      #v(5pt)
      #text(font: sans, size: 28pt, weight: "bold", fill: white)[#set par(leading: .5em); Designing for \ the Thickest Air]
      #v(5pt)
      #par(leading: .45em, text(font: sans, size: 11.5pt, fill: rgb("#b9c9de"))[The mathematics of rocket nozzles that must \ start on the ground, and eight of them designed])
      #v(5.5mm)
      #text(font: sans, size: 12pt, weight: "semibold", fill: white)[Devesh Rai]
      #v(3pt)
      #text(font: sans, size: 7.6pt, fill: rgb("#8ea2bd"))[Designs and renders: Rocket Nozzle Designer, written by the author \ Code: #link("https://github.com/deveshrai/Rocket-Nozzle-Designer-v1")[github.com/deveshrai/Rocket-Nozzle-Designer-v1] \ Shown: nine #text(weight: "bold", fill: white)[N4] kerosene engines, 7.65 MN at lift-off \ 26 December 2026 #if doi != "" [ · #link("https://doi.org/" + doi)[doi.org/#doi]]]
    ])
  ]
]

#block(width: 100%, spacing: 1em)[#set par(first-line-indent: 0pt)
#text(font: sans, weight: "bold", size: 8.6pt, fill: blue)[Abstract] #h(.3em) A booster's nozzle is born into the worst air it will ever meet. At sea level the atmosphere pushes back on the exit plane with #f(101.325, d: 1) kPa, and it can tear the jet off the wall of a bell that is too large. We derive the ideal-rocket equations that govern this regime, show that Summerfield's separation rule permits about _twice_ the pressure-matched exit area, and prove a compact condition for the best fixed nozzle over a whole climb, including the effect of the nozzle on the climb itself. We then design eight launch nozzles, from 5 kN to 2.2 MN, and check the model against four engines that have flown.]

= Thrust, standing on the pad
Draw a control volume around the engine and cut it at the exit plane. Momentum leaves at the rate $dot(m) v_e$. Ambient pressure $p_a$ acts on every outer face and cancels, except over the exit area $A_e$, where the gas has its own pressure $p_e$:
$ F = dot(m) v_e + (p_e - p_a) A_e. $ <thrust>
All the difficulty of a sea-level launch is in the last term. In vacuum it only helps. On the pad, where $p_a = p_0 = 101325$ Pa, it charges #f(101.3, d: 1) kN for each square metre of exit. The vehicle leaves the ground only if
$ F_0 = tau_0 m_0 g_0, quad tau_0 > 1, $ <liftoff>
and the margin matters. If a fraction $zeta$ of the lift-off mass is burned at impulse $I_0$, the burn lasts $t_b = zeta m_0 \/ dot(m) = zeta I_0 \/ tau_0$, and gravity can take no more than a vertical climb would lose:
$ Delta v_g = integral_0^(t_b) g sin psi thin dif t <= g_0 t_b = (zeta g_0 I_0) / tau_0. $ <grav>
The bound falls as $1 \/ tau_0$, hence the usual $tau_0 approx 1.2$ to $1.5$. For the booster flown in Section 5 it is #f(9.80665 * c.tb) m/s, and the simulated loss is #f(c.grav) m/s.

= From chamber to exit
Take steady, one-dimensional, isentropic flow of a perfect gas with constant $gamma$ and $R = cal(R) \/ cal(M)$. Energy conservation, $c_p T + v^2 \/ 2 = c_p T_c$, gives
$ T_c / T = 1 + (gamma - 1) / 2 M^2, quad p_c / p = (T_c / T)^(gamma / (gamma - 1)). $ <stag>
Between chamber and exit the enthalpy drop becomes speed:
$ v_e = sqrt((2 gamma) / (gamma - 1) R T_c [1 - (p_e / p_c)^((gamma - 1) / gamma)]). $ <ve>
Mass flow per unit area, $rho v = p M sqrt(gamma \/ (R T))$, becomes with @stag
$ dot(m) / A = p_c sqrt(gamma / (R T_c)) M (1 + (gamma - 1) / 2 M^2)^(-(gamma + 1) / (2 (gamma - 1))). $ <flux>
Its derivative in $M$ is a positive factor times $1 - M^2$. The flux therefore peaks at $M = 1$, so the throat is where the flow turns sonic, and nothing downstream can change the mass flow:
$ dot(m) = (p_c A_t) / c^*, quad c^* = sqrt(R T_c) / Gamma, quad Gamma = sqrt(gamma) (2 / (gamma + 1))^((gamma + 1) / (2 (gamma - 1))). $ <cstar>
Setting @flux at the exit equal to its value at the throat fixes $M_e$ from the area ratio $epsilon = A_e \/ A_t$ alone:
$ epsilon = 1 / M_e [2 / (gamma + 1) (1 + (gamma - 1) / 2 M_e^2)]^((gamma + 1) / (2 (gamma - 1))). $ <area>
Dividing @thrust by $p_c A_t$ separates the chamber from the nozzle. The thrust coefficient is
$ C_F = underbrace(Gamma sqrt((2 gamma) / (gamma - 1) [1 - (p_e / p_c)^((gamma - 1) / gamma)]) + p_e / p_c epsilon, C_(F,"v") (epsilon)) - p_a / p_c epsilon, $ <cf>
so that $F = C_F p_c A_t$ and $I_"sp" = C_F c^* \/ g_0$. Air enters through one linear term: *altitude subtracts a straight line of slope $p_a \/ p_c$ from the vacuum curve.* High chamber pressure is therefore a sea-level virtue. It flattens the line.

= The best nozzle at one pressure
#theorem[Theorem 1 (matching).][At fixed $p_c$, $A_t$ and $p_a$, thrust is greatest when $p_e = p_a$.]
This is a standard result #cite(1); the short proof is given because its key step returns in Section 5.

_Proof._ Differentiate @thrust along the nozzle. The momentum equation $rho v dif v = -dif p$, times the area, is $dot(m) dif v_e = -A_e dif p_e$. Hence
$ dif F &= dot(m) dif v_e + A_e dif p_e + (p_e - p_a) dif A_e \ &= (p_e - p_a) dif A_e, $ <dF>
which vanishes at $p_e = p_a$. As $p_e$ falls with $A_e$, it is a maximum. #h(1fr) $#text(size: .7em)[□]$

In coefficients, $C'_(F,"v") (epsilon) = p_e \/ p_c$, an identity used twice more below. Eliminating $M_e$ gives the matched ratio in closed form, with $pi = p_a \/ p_c$:
$ epsilon_"m" (pi) = Gamma / (pi^(1 \/ gamma) sqrt((2 gamma) / (gamma - 1) (1 - pi^((gamma - 1) \/ gamma)))). $ <epsopt>

#figure(image("img/fig-cf.svg"), caption: [Thrust coefficient at five altitudes ($p_c = 100$ bar, $gamma = 1.22$). Dots mark the matched nozzle, @epsopt. Past the launch limit of the 0.4 rule the sea-level curve is dashed.]) <figcf>

*The price of missing.* Along the nozzle $dif p \/ p = -gamma M^2 \/ (M^2 - 1) dif A \/ A$. Differentiating once more,
$ C''_F = -p_e / p_c (gamma M_e^2) / (M_e^2 - 1) 1 / epsilon, $ <curv>
so the loss is second order. It is best measured in $ln epsilon$, in which the peaks of @figcf are nearly symmetric:
$ (Delta C_F) / C_F approx -1 / 2 (epsilon_"m" pi) / C_F (gamma M_e^2) / (M_e^2 - 1) (ln epsilon / epsilon_"m")^2. $ <loss>
For $gamma = 1.22$ at 100 bar the factor before the logarithm is about #f(est.k, d: 3). Doubling the matched area therefore costs near #f(100 * est.k * calc.pow(calc.ln(2), 2), d: 0)% of the thrust. A designer can move far to the right of a peak at small cost. The question is how far.

= The ground's veto
An overexpanded jet reaches the lip below ambient pressure. The boundary layer can climb only a limited pressure rise. Beyond it, the flow leaves the wall, usually unevenly, and side loads follow. Summerfield's rule of thumb #cite(3) puts the limit at
$ p_e >= phi p_0, quad phi approx 0.4, $ <summ>
and Schmucker's fit #cite(4) lets it vary with Mach number, $p_"sep" \/ p_a = (1.88 M - 1)^(-0.64)$. For #id[N4] below that is #f(A.rows.N4.schm, d: 2), so @summ, which the tool uses, is the cautious one. The largest launchable ratio is @epsopt evaluated at $pi = phi p_0 \/ p_c$, and
$ epsilon_"max" / epsilon_"m" = phi^(-1 \/ gamma) sqrt((1 - pi_0^((gamma - 1) \/ gamma)) / (1 - (phi pi_0)^((gamma - 1) \/ gamma))), quad pi_0 = p_0 / p_c. $ <twice>
For $gamma = 1.22$ the first factor is #f(calc.pow(0.4, -1 / 1.22), d: 2) and the root is slightly below one. The result is a rule worth remembering: *under the 0.4 rule the ground allows about twice the matched area*, namely #f(A.rows.N1.epsmax / A.rows.N1.eps0, d: 2) times for #id[N1] at 70 bar and #f(A.rows.N7.epsmax / A.rows.N7.eps0, d: 2) times for #id[N7] at 300 bar.

By @loss the detour is cheap. #id[N4], almost at the limit, should give up #f(100 * est.k * calc.pow(calc.ln(N.N4.eps / c.eps0), 2), d: 1)% of its pad thrust. Exactly computed, it gives up #f(100 * A.rows.N4.loss, d: 1)% and gains #f(100 * A.rows.N4.vacgain, d: 1)% in vacuum over the nozzle matched at sea level.

#figure(image("img/fig-corridor.svg"), caption: [The launch corridor for $gamma = 1.22$, and the eight designs. Gases with a lower $gamma$ (#id[N7], 1.21, and #id[N8], 1.16) need more area for the same expansion.]) <figcor>

= The climb: one nozzle, all the air
A fixed bell meets every pressure from $p_0$ down to nearly none. Let the engine burn at constant $dot(m)$, so $m(t) = m_0 - dot(m) t$ whatever the nozzle. The ideal velocity gained is $Delta v = integral F \/ m thin dif t$. Since @cf is linear in $p_a$, the whole atmosphere collapses into one number, the mean pressure weighted by $1\/m$:
$ macron(p) = (integral p_a \/ m thin dif t) / (integral dif t \/ m), quad Delta v = c^* [C_(F,"v") (epsilon) - epsilon macron(p) / p_c] ln m_0 / m_f. $ <dv>
This is Tsiolkovsky's equation with the atmosphere inside it.

#theorem[Theorem 2 (the best fixed nozzle).][Over a whole climb, $Delta v$ is stationary when
$ p_e = dif / (dif epsilon) (epsilon macron(p)) = macron(p) (1 + (dif ln macron(p)) / (dif ln epsilon)). $ <thm2>]
_Proof._ Differentiate @dv, noting that $m(t)$ does not depend on $epsilon$, and use $C'_(F,"v") = p_e \/ p_c$. #h(1fr) $#text(size: .7em)[□]$

If the flight path is frozen, $macron(p)$ is constant and the rule is simply $p_e = macron(p)$: match the average, not the pad. That is a true maximum, and the only one, since $dif^2 Delta v \/ dif epsilon^2 prop dif p_e \/ dif epsilon < 0$ throughout supersonic flow. But a larger bell lifts off more weakly, lingers in thick air and _raises_ $macron(p)$. The logarithmic derivative is that feedback, and while it is positive it argues for a smaller nozzle than the average alone would. With it, @thm2 marks a stationary point and no longer proves a maximum.

*A test.* We flew nine #id[N4] engines under a #f(c.m0 / 1000) t vehicle ($tau_0 = 1.4$, 72% of it first-stage propellant, $C_D = 0.35$) through a gravity turn in the 1976 standard atmosphere #cite(5), ignoring separation and always steering to 25° at burnout. *The best nozzle for this climb has $epsilon = #f(c.eps_energy, d: 1)$*, judged by the energy the vehicle holds at burnout, which counts what gravity and drag have taken.

Ideal $Delta v$ leaves those losses out and so asks for more. With $macron(p) = #f(c.pmean / 1000, d: 1)$ kPa, the air at #f(c.alt_star / 1000, d: 1) km, the frozen rule gives $epsilon = #f(c.eps_star, d: 1)$, and flying each $epsilon$ gives #f(c.eps_flown, d: 1). There the two sides of @thm2, computed separately, are #f(c.cond_pe / 1000, d: 2) and #f(c.cond_rhs / 1000, d: 2) kPa. Both flown optima are the only peaks found between $epsilon = 8$ and 60, by calculation and not by proof.

#figure(image("img/fig-climb.svg"), caption: [Ideal $Delta v$ over the climb. The best nozzles, by energy at burnout or by $Delta v$, lie beyond the 0.4 rule (shaded), but the curve is nearly flat there.]) <figclimb>

All of these lie past the launch limit of #f(c.epssep, d: 1), so *under the cautious 0.4 rule the ground, not the climb, decides this nozzle.* That depends on the rule. Schmucker's puts the limit at #f(c.epsschm, d: 1), where the best nozzle just fits, with almost no margin. The cautious choice is nearly free. Against the best nozzle, stopping at #id[N4] costs energy worth #f(c.cost7) m/s at burnout (#f(c.dvstar - c.dv7) m/s of ideal $Delta v$ against its own optimum). Matching on the pad would cost #f(c.cost0) m/s. So we design at the cautious limit. In the tool that is a design altitude of 7 km, the last step of its slider before $p_a$ falls below $0.4 p_0$.

= The wall
The throat follows from the thrust, $A_t = F \/ (C_F p_c)$, and the chamber from its characteristic length, $V_c = L^* A_t$. Arcs of $1.5 R_t$ and $0.382 R_t$ join either side of the throat. A 15° cone then has length
$ L_15 = (R_t (sqrt(epsilon) - 1) + 0.382 R_t (sec 15° - 1)) / (tan 15°), $ <cone>
and Rao's bell #cite(2) takes 80% of it. The bell is a parabola, written as a quadratic Bézier curve from the inflection $bold(P)_0$ at angle $theta_n$ to the exit $bold(P)_2$ at $theta_e$:
$ bold(r) (s) = (1 - s)^2 bold(P)_0 + 2 s (1 - s) bold(P)_1 + s^2 bold(P)_2, $ <bezier>
where $bold(P)_1$ is the point at which the two end tangents meet.

Why bend the wall? Gas leaving a cone of half-angle $alpha$ fans over a spherical cap, and only its axial part pushes:
$ lambda = (integral_0^alpha cos theta sin theta dif theta) / (integral_0^alpha sin theta dif theta) = (1 + cos alpha) / 2. $ <lambda>
At 15° that is #f((1 + calc.cos(15deg)) / 2, d: 3), a loss of 1.7% of the momentum thrust. A bell that turns the flow back to $theta_e approx 7°$ does about as well as the cone in four fifths of the length #cite(1). Last, the wall must hold the chamber's pressure. As a thin shell with safety factor $S$ and strength $sigma$,
$ t_w = S p_c R_c \/ sigma. $ <hoop>

= One design by hand
@tabhand takes #id[N4] through the equations. The only choices are the propellant, 100 bar, #f(N.N4.thrustSl / 1000) kN on the pad and expansion to the air at 7 km. Everything else is forced.

#figure(caption: [#id[N4] step by step. Inputs: $gamma = 1.22$, $T_c = 3670$ K, $cal(M) = 22.2$ g/mol, $p_c = 100$ bar.], {
  set text(size: 8.3pt)
  let n = N.N4
  let g = n.gamma
  let Gm = calc.sqrt(g) * calc.pow(2 / (g + 1), (g + 1) / (2 * (g - 1)))
  let at = calc.pi * n.rt * n.rt
  table(columns: (auto, 1fr, auto), stroke: none, inset: (x: 4pt, y: 3.6pt), align: (left + horizon, left + horizon, right + horizon),
    fill: (x, y) => if calc.odd(y) { pale },
    table.hline(stroke: .9pt + navy),
    [@cstar], [$R = 8314.46 \/ 22.2$], [#f(8314.462 / n.molar, d: 1) J/(kg K)],
    [], [$Gamma (1.22)$], [#f(Gm, d: 4)],
    [], [$c^* = sqrt(R T_c) \/ Gamma$], [#f(n.cstar) m/s],
    [@summ], [$p_e = p_a (7 "km")$, over $p_0$: #f(n.pe / 101325, d: 3)], [#f(n.pe / 1000, d: 2) kPa],
    [@epsopt], [$epsilon = epsilon_"m" (#f(n.pe / n.pc, d: 5))$], [#f(n.eps, d: 2)],
    [@stag], [$M_e = sqrt(2 / (gamma - 1) [(p_c \/ p_e)^((gamma - 1) \/ gamma) - 1])$], [#f(n.me, d: 3)],
    [@ve], [$v_e$], [#f(n.ve) m/s],
    [@cf], [$C_(F,"v")$], [#f(n.cfVac, d: 4)],
    [], [$C_(F,0) = C_(F,"v") - epsilon p_0 \/ p_c$], [#f(n.cfSl, d: 4)],
    [], [$A_t = F_0 \/ (C_(F,0) p_c)$], [#f(at * 1e4, d: 1) cm²],
    [], [$D_t = 2 sqrt(A_t \/ pi)$, #h(.3em) $D_e = D_t sqrt(epsilon)$], [#f(2000 * n.rt) and #f(2000 * n.re) mm],
    [@cstar], [$dot(m) = p_c A_t \/ c^*$], [#f(n.mdot, d: 1) kg/s],
    [@cone], [$0.8 L_15$], [#f(A.rows.N4.divlen, d: 3) m],
    [@hoop], [$t_w = 2 dot 10^7 dot #f(n.rc, d: 4) \/ (900 dot 10^6)$], [#f(n.wall * 1000, d: 2) mm],
    table.hline(stroke: .5pt + navy),
    [@thrust], [Check: $dot(m) v_e + (p_e - p_0) A_e$], [*#f((n.mdot * n.ve + (n.pe - 101325) * calc.pi * n.re * n.re) / 1000, d: 1) kN*],
    table.hline(stroke: .9pt + navy))
}) <tabhand>

= Eight nozzles
#figure(placement: bottom, scope: "parent", caption: [Eight launch nozzles, as computed by the author's Rocket Nozzle Designer. $h_d$ is the design altitude, $F_0$ and $I_0$ are thrust and specific impulse at sea level, $I_"v"$ in vacuum, and $L$ is the length from injector to exit. Mass is of the bare wall at uniform thickness. Safety factor 2 throughout.], {
  set text(font: sans, size: 7.25pt)
  let role = (N1: "Pathfinder", N2: "Rocket sled", N3: "Sounding rocket", N4: "Booster, ×9", N5: "N4 as a cone", N6: "Heavy booster", N7: "Methane booster, ×5", N8: "Hydrogen core")
  let prop = ("LOX / RP-1": [LOX/RP-1], "H2O2 (90%)": [H#sub[2]O#sub[2] 90%], "N2O / HTPB": [N#sub[2]O/HTPB], "LOX / Methane": [LOX/CH#sub[4]], "LOX / LH2": [LOX/LH#sub[2]])
  let h(a, b) = [#a #linebreak() #text(weight: "regular", fill: soft, b)]
  table(columns: (auto, 1.55fr, 1.15fr) + (auto,) * 14, stroke: none, inset: (x: 3.1pt, y: 3.3pt), align: (x, y) => if x < 3 { left } else { right } + horizon,
    fill: (x, y) => if y > 0 and calc.even(y) { pale },
    table.hline(stroke: .9pt + navy),
    table.header(..([], h([*Role*], []), h([*Propellant*], []), h($p_c$, [bar]), h($h_d$, [km]), h($epsilon$, []), h($M_e$, []), h($p_e \/ p_0$, []), h($C_(F,0)$, []), h($F_0$, [kN]), h($I_0$, [s]), h($I_"v"$, [s]), h($dot(m)$, [kg/s]), h($D_t$, [mm]), h($D_e$, [mm]), h($L$, [m]), h([Mass], [kg]))),
    table.hline(stroke: .5pt + navy),
    ..D.nozzles.map(n => ([*#n.id*], role.at(n.id), prop.at(n.propellant), f(n.pc / 1e5), f(n.altitude), f(n.eps, d: 1), f(n.me, d: 2), f(n.pe / 101325, d: 2), f(n.cfSl, d: 3), [*#f(n.thrustSl / 1000)*], [*#f(n.ispSl)*], f(n.ispVac), f(n.mdot, d: if n.mdot < 100 { 1 } else { 0 }), f(2000 * n.rt), f(2000 * n.re), f(n.length, d: 2), f(n.mass, d: if n.mass < 10 { 1 } else { 0 }))).flatten(),
    table.hline(stroke: .9pt + navy))
}) <tab>

#figure(placement: top, scope: "parent", kind: image, supplement: [Figure], caption: [Top: the inner walls as exported by the tool, each row to its own scale, throats in orange. Bottom: the tool's 3D view of #id[N4], of #id[N7] in a cluster of five, and its Mach-number view of #id[N4].], {
  image("img/fig-walls.svg", width: 100%)
  v(-2pt)
  let H = 43mm
  let shot(p, w, dx, dy, iw, ih) = box(width: w, height: H, clip: true, radius: 3pt, fill: navy, place(top + left, dx: dx, dy: dy, image(p, width: iw, height: ih)))
  grid(columns: 3, column-gutter: 1fr, shot("img/N4-3d.png", 50mm, -3mm, -7mm, 58mm, 56.6mm), shot("img/N7-behind.png", 50mm, -4mm, -6mm, 58mm, 56.6mm), shot("img/N4-flow.png", 72mm, -34.6mm, -9.9mm, 138mm, 86.7mm))
}) <figwalls>

The designs in @tab and @figwalls were made with Rocket Nozzle Designer, an application written by the author #cite(9), by setting its sliders (@figapp). #id[N1] to #id[N3] burn briefly near the ground, so they are matched at or close to it. The five boosters go to the launch limit. Each was exported as a STEP solid, an STL mesh and a table of its wall. Some things to notice:

*Pressure buys back the pad.* #id[N1] and #id[N4] share a propellant and, to within #f(calc.abs(N.N4.ispSl - N.N1.ispSl), d: 1) s, a sea-level impulse of #f(N.N4.ispSl) s. Yet #id[N4], with 30 bar more and a bell 2.6 times larger in ratio, collects #f(N.N4.ispVac - N.N1.ispVac) s more in vacuum. Going on to 250 bar in #id[N6] adds #f(N.N6.ispSl - N.N4.ispSl) s at sea level.

*Propellant sets the scale.* In @cstar $c^* prop sqrt(T_c \/ cal(M))$. Hydrogen burns cooler than kerosene here but its exhaust is 40% lighter, hence $c^* = #f(N.N8.cstar)$ against #f(N.N4.cstar) m/s. Peroxide, at 1,020 K, manages #f(N.N2.cstar) m/s.

*The cone is the same engine, longer.* #id[N5] has a diverging section of #f(A.rows.N5.divlen, d: 2) m against #f(A.rows.N4.divlen, d: 2) m. The tool gives both the same thrust because it leaves @lambda out. Applied by hand, it takes #f((1 - (1 + calc.cos(15deg)) / 2) * N.N5.mdot * N.N5.ve / 1000) kN off the cone.

#figure(image("img/fig-isp.svg"), caption: [Four boosters on the way up. The lines rise by $epsilon p_0 c^* \/ (p_c g_0)$ in all, two thirds of it in the first 8 or 9 km.]) <figisp>

= Throttling, and coming back
Differentiate $I_0 = c^* C_(F,0) \/ g_0$ at fixed $epsilon$. As $p_e \/ p_c$ depends on $epsilon$ alone, only the air term moves:
$ (partial ln I_0) / (partial ln p_c) = (epsilon p_0) / (p_c C_(F,0)), quad (partial ln F_0) / (partial ln p_c) = 1 + (epsilon p_0) / (p_c C_(F,0)). $ <sens>
For #id[N4] the fraction is #f(N.N4.eps * 101325 / N.N4.pc / N.N4.cfSl, d: 2), so 10% less chamber pressure costs about 1.4% of the impulse and 11.4% of the thrust.

The larger effect is on separation. Throttled to a fraction $theta.alt$ of full pressure, the exit pressure falls in proportion, and @summ becomes $theta.alt p_e >= phi p_a$. A nozzle that must still flow full at sea level at that setting is limited to
$ epsilon <= epsilon_"m" ((phi p_0) / (theta.alt p_c)). $ <throttle>
Set $theta.alt = phi = 0.4$ and the two cancel, leaving $epsilon_"m" (p_0 \/ p_c)$. *A booster that lands at 40% throttle is sent all the way back to the nozzle matched on the pad*, and the free doubling of Section 4 is gone (@figthrottle). #id[N4] would shrink from #f(N.N4.eps, d: 1) to #f(c.eps0, d: 1). It is built to leave, not to return: held at 70%, it should not run below the height at which $p_a = 0.7 p_e \/ 0.4 = #f(0.7 * N.N4.pe / 0.4 / 1000)$ kPa, about #f(A.h70 / 1000, d: 1) km.

#figure(image("img/fig-throttle.svg"), caption: [The largest bell that flows full at sea level, against the deepest throttle setting used there, @throttle.]) <figthrottle>

#figure(placement: top, scope: "parent", caption: [#id[N7] in Rocket Nozzle Designer: some of the sliders that define it on the left, the profile to scale, and the results on the right.], box(width: 100%, height: 86.5mm, clip: true, radius: 4pt, image("img/N7-app.png", width: 176mm, height: 110.6mm))) <figapp>

= How tall may a rocket stand?
Divide @cf by $epsilon$ and the thrust per unit of exit area is $F_0 \/ A_e = C_(F,0) p_c \/ epsilon$. Let exits fill a fraction $kappa$ of the base, under a column of propellant of mean density $macron(rho)$ and height $H$. Then @liftoff becomes a limit on height, with thrust and diameter both gone:
$ H <= kappa / (tau_0 macron(rho) g_0) (C_(F,0) p_c) / epsilon. $ <tall>
A ring of eight touching exits around a ninth has $kappa = 9 \/ (1 + csc 22.5°)^2 = 0.69$. With kerosene and oxygen at about 1,030 kg/m³ and $tau_0 = 1.4$, #id[N4] can lift a column #f(0.69 * A.rows.N4.FA / (1.4 * 1030 * 9.80665)) m tall and #id[N6] one of #f(0.69 * A.rows.N6.FA / (1.4 * 1030 * 9.80665)) m. A bigger bell is better in the sky and worse here, since $F_0 \/ A_e$ falls faster than $1\/epsilon$. Taller boosters need more pressure, smaller bells, or a flared base.

= Against engines that have flown
#figure(caption: [The tool at the published $p_c$ and $epsilon$ of real engines #cite(6, 7, 8). $eta$ is published over ideal impulse.], {
  set text(font: sans, size: 7.25pt)
  table(columns: (1.5fr,) + (auto,) * 8, stroke: none, inset: (x: 3pt, y: 3.2pt), align: (x, y) => if x == 0 { left } else { right },
    fill: (x, y) => if y > 1 and calc.odd(y) { pale },
    table.hline(stroke: .9pt + navy),
    [], [$p_c$], [$epsilon$], table.cell(colspan: 3, align: center)[Sea level $I_0$ (s)], table.cell(colspan: 3, align: center)[Vacuum $I_"v"$ (s)],
    text(fill: soft)[Engine], text(fill: soft)[bar], [], ..(text(fill: soft)[ideal], text(fill: soft)[real], $eta$) * 2,
    table.hline(stroke: .5pt + navy),
    ..A.real.map(r => ([*#r.at(0)*], f(r.at(1)), f(r.at(2), d: if r.at(2) == 36.87 { 1 } else { 0 }), f(r.at(3)), f(r.at(4)), [*#f(r.at(5), d: 2)*], f(r.at(6)), f(r.at(7)), [*#f(r.at(8), d: 2)*])).flatten(),
    table.hline(stroke: .9pt + navy))
}) <real>

The ideal model is an upper bound, and a close one: $eta$ is 0.93 for the F-1 and 0.95 for Merlin, whose turbine gas bypasses the main chamber, and 0.99 for the staged-combustion RD-180, which burns it there. RS-25 reaches #f(A.real.at(3).at(8), d: 2) in vacuum.

Hydrogen needs care. Its exhaust recombines as it cools and returns heat to the flow, so the chamber gas's own $gamma$ of 1.19 gives too little impulse, less than RS-25 delivers. The tool uses an effective $gamma = 1.16$, fitted to equilibrium expansion computed with Cantera #cite(10) at a mixture ratio of 6.

RS-25 fails @summ outright at $p_e \/ p_0 = #f(A.real.at(3).at(9), d: 2)$, and the tool duly reports separation. The real engine runs full on the ground largely because its contour holds the pressure at the lip above the one-dimensional value. The veto of Section 4 is a rule for first designs, not a law.

= What the model leaves out
There is no boundary layer, divergence, finite-rate chemistry or cooling. Throat heat flux grows roughly as $p_c^(0.8)$, which is the true price of #id[N6] and #id[N7]. The masses take the chamber's thickness everywhere, so they overstate a real bell and omit jackets and injectors. The climb is planar and windless. These are first sketches, not hardware to fire.

As a check, a separate program solved @stag to @cf, @epsopt and the atmosphere for all twelve cases, the eight designs and the four real engines. The largest relative disagreement with the tool was #box[$1.1 times 10^(-7)$].

= Conclusion
Three statements carry most of the design. Match the pressure for one altitude. Match its feedback-corrected mean, @thm2, for a whole climb. And on the ground, stop at about twice the matched area, where @summ intervenes, or sooner if the engine must throttle there. For the booster flown here, the 0.4 rule overrules the climb's optimum and Schmucker's just admits it. The cautious rule costs only #f(c.cost7) m/s.

#block(above: 1.1em)[
#set par(first-line-indent: 0pt, hanging-indent: 1.4em, leading: .45em, spacing: .42em, justify: false)
#set text(size: 7.7pt)
#text(font: sans, weight: "bold", size: 8.6pt, fill: navy)[References]

\[1\] G. P. Sutton, O. Biblarz, _Rocket Propulsion Elements_, 9th ed., Wiley (2017).

\[2\] G. V. R. Rao, "Exhaust nozzle contour for optimum thrust", _Jet Propulsion_ 28, 377–382 (1958). #link("https://doi.org/10.2514/8.7324")[doi:10.2514/8.7324]

\[3\] M. Summerfield, C. R. Foster, W. C. Swan, "Flow separation in overexpanded supersonic exhaust nozzles", _Jet Propulsion_ 24, 319–321 (1954). #link("https://doi.org/10.2514/8.6532")[doi:10.2514/8.6532]

\[4\] R. H. Schmucker, _Flow Processes in Overexpanded Chemical Rocket Nozzles, Part 1_, NASA TM-77396 (1984).

\[5\] _U.S. Standard Atmosphere, 1976_, NOAA/NASA/USAF.

\[6\] Pratt & Whitney, RD-180 fact sheet, via Spaceflight Now (2004).

\[7\] L3Harris, RS-25 specification sheet (2023).

\[8\] Wikipedia, "Rocketdyne F-1" and "SpaceX Merlin", read December 2026.

\[9\] D. Rai, _Rocket Nozzle Designer_ (2026), commit 1a7d2a7, #link("https://github.com/deveshrai/Rocket-Nozzle-Designer-v1/tree/1a7d2a7d748714e167408323611496450e2d36b7")[github.com/deveshrai/Rocket-Nozzle-Designer-v1]. Released as 1.0.1, #link("https://doi.org/10.5281/zenodo.25658603")[doi:10.5281/zenodo.25658603]

\[10\] D. G. Goodwin et al., _Cantera_ 3.2.0 (2025). #link("https://doi.org/10.5281/zenodo.17620923")[doi:10.5281/zenodo.17620923]
]

#block(above: 1.1em)[
#set par(first-line-indent: 0pt, leading: .45em, justify: false)
#set text(size: 7.7pt)
#text(font: sans, weight: "bold", size: 8.6pt, fill: navy)[Use of AI] #h(.3em) Claude (Anthropic) drafted the text, derivations, analysis code, simulation and figures at the author's direction, and chose the design cases. Gemini (Google) supplied the proof that the frozen-path optimum is a maximum. Details: #link("https://github.com/deveshrai/Rocket-Nozzle-Designer-v1/tree/main/paper")[the paper's folder].
]

#block(above: 1.1em, breakable: false, width: 100%, fill: pale, radius: 3pt, inset: 8pt)[
#set par(first-line-indent: 0pt, justify: false)
#set text(size: 8pt)
#text(font: sans, weight: "bold", size: 8.6pt, fill: navy)[Symbols]
#v(2pt)
#grid(columns: (auto, 1fr, auto, 1fr), column-gutter: 6pt, row-gutter: 5.2pt,
  $A$, [flow area], $p$, [pressure],
  $c^*$, [characteristic velocity], $macron(p)$, [climb-mean air pressure],
  $C_F$, [thrust coefficient], $pi$, [pressure ratio $p_a \/ p_c$],
  $F$, [thrust], $R$, [gas constant, $cal(R) \/ cal(M)$],
  $g_0$, [9.80665 m/s²], $t_b$, [burn time],
  $I_"sp"$, [specific impulse], $gamma$, [heat capacity ratio],
  $L^*$, [characteristic length], $Gamma$, [choking function of $gamma$],
  $dot(m)$, [propellant flow], $epsilon$, [area ratio $A_e \/ A_t$],
  $M$, [Mach number], $phi$, [separation ratio, 0.4],
  $psi$, [flight-path angle], $tau_0$, [lift-off thrust to weight],
  $theta.alt$, [throttle setting], $kappa$, [fraction of base filled])
#v(3pt)
Subscripts: $a$ ambient, $c$ chamber, $t$ throat, $e$ exit, 0 sea level or lift-off, v vacuum, m matched, $f$ burnout.
]
