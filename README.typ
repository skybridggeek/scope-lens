#set page(paper: "a4", margin: (x: 22mm, y: 20mm))
#set text(font: "Libertinus Serif", size: 10pt)
#set par(leading: 0.68em, justify: true)
#set heading(numbering: none)
#show heading.where(level: 1): set text(fill: rgb("#0F2942"), size: 22pt, weight: "bold")
#show heading.where(level: 2): set text(fill: rgb("#0D706B"), size: 15pt, weight: "bold")
#show heading.where(level: 3): set text(fill: rgb("#0F2942"), size: 11pt, weight: "bold")
#show link: set text(fill: rgb("#0D706B"))

= SCOPE Lens

*Subsidy and Cap Outcome Policy Evaluator* — a native Windows desktop app that simulates Algerian food-price policies (price ceilings, subsidies, strategic stock releases, enforcement) for staple commodities, and exports a bilingual-ready *Policy Brief PDF* (Arabic / French / English).

#block(
  fill: rgb("#F1F6F7"),
  stroke: (left: 2pt + rgb("#0D9488")),
  inset: 9pt,
)[
  *All numbers shipped with the app are illustrative demo data.* They are calibrated to look plausible (potatoes, bananas, table oil) and are clearly labelled as such in the UI and in every PDF. Replace them using the in-app Data Editor or by updating the starter dataset — see #link(<data>)[Updating the data].
]

== Contents

#table(
  columns: (1fr, 1fr),
  inset: 4pt,
  stroke: none,
  [#link(<what-the-app-does>)[1. What the app does]], [#link(<running-it>)[2. Running it]],
  [#link(<six-screens>)[3. The six screens]], [#link(<formulas>)[4. Formulas]],
  [#link(<economic-model>)[5. How the economic model works]], [#link(<architecture>)[6. How the app is built (architecture)]],
  [#link(<pdf-pipeline>)[7. The PDF export pipeline]], [#link(<data>)[8. Updating the data (products, wilayas, cases)]],
  [#link(<translations>)[9. Translations and branding]], [#link(<tests>)[10. Tests and verification]],
  [#link(<project-layout>)[11. Project layout]], [#link(<troubleshooting>)[12. Troubleshooting]],
  [#link(<source-code>)[13. Get source code]],
)

= 1. What the app does <what-the-app-does>

You pick a commodity, move policy sliders (ceiling price, subsidy, stock release, enforcement intensity), and the app instantly recomputes:

- how much food reaches the *official channel* vs. leaks to the *parallel market*,
- the *shortage* (queues) at the ceiling price,
- a *parallel-market price estimate* (a heuristic, not a fully solved market-clearing price),
- the *fiscal cost* to the state (subsidy + stock logistics + enforcement),
- the *change in household spending* vs. a free market,
- and a *deadweight-loss* estimate.

It then compares four policy regimes side by side, optimizes how a limited national stock should be split across wilayas, and replays two historical Algerian case studies. Everything can be exported as a formatted, right-to-left-correct Arabic (or FR/EN) PDF brief.

= 2. Running it <running-it>

== Option A — Install the Windows app (recommended)

1. Open `src-tauri\target\release\bundle\msi\SCOPE Lens_0.1.0_x64_en-US.msi` (rebuild it first if you changed code — see below).
2. Follow the installer. Launch *SCOPE Lens* from the Start menu.

No internet, no server, no database service needed: everything runs locally inside the app.

== Option B — Build the installer yourself

Requires: #link("https://nodejs.org")[Node.js] ≥ 20, #link("https://rustup.rs")[Rust] (stable, MSVC toolchain), and the Tauri Windows prerequisites (WebView2 is preinstalled on Windows 10/11).

```bash
npm install          # once, downloads frontend dependencies
npm run tauri build -- --bundles msi
```

The installer appears at `src-tauri/target/release/bundle/msi/`.

== Option C — Developer mode (live reload)

```bash
npm run dev          # terminal 1: frontend on http://localhost:1420
cd src-tauri
cargo run            # terminal 2: native window pointing at that server
```

If `cargo run` complains that *port 1420 is already in use* (because terminal 1 already owns it), start the native shell without letting Tauri spawn its own frontend server:

```bash
cd src-tauri
cargo run --no-default-features
```

== Option D — Plain browser preview (no Rust needed)

```bash
npm run dev
```

Open http://localhost:1420. The UI runs fully in the browser using a TypeScript mirror of the Rust engine; PDF export falls back to a normal browser download instead of a save dialog.

= 3. The six screens <six-screens>

#table(
  columns: (1.05fr, 3.95fr),
  inset: 6pt,
  stroke: 0.4pt + rgb("#D5E0E5"),
  fill: (x, y) => if y == 0 { rgb("#EAF1F3") } else { white },
  [*Screen*], [*What you do there*],
  [*Interactive Policy Simulator*], [Commodity selector, calibration read-outs, policy sliders/steppers, quick presets, live KPI cards, supply/demand/rationing diagram with shortage shading and deadweight-loss wedge, official-vs-parallel channel bars.],
  [*Four-Scenario Comparison*], [Same calibration, four regimes (no intervention / ceiling only / ceiling + stock release / direct subsidy) in one table + tornado-style sensitivity of the outcomes to demand and supply elasticity.],
  [*Wilaya Stock-Release Optimizer*], [Enter a national stock budget (tonnes); a linear program allocates it across wilayas to minimize priority-weighted shortage + transport cost. Per-wilaya allocated/unmet bars and efficiency score. Wilaya deficits, transport costs and priorities are editable in the table.],
  [*Algerian Case Studies*], [Two replayed episodes (banana ceiling spike, Apr 2025; potato autumn ceiling). "Load into simulator" copies the case's calibration + policy into the simulator so you can explore alternatives.],
  [*Methodology & Equations*], [The full model written out with KaTeX equations, parameter meanings, elasticity reference ranges, and honest limitations.],
  [*Data Editor*], [Edit product calibrations and details, wilaya optimizer inputs, and case-study data. Changes persist on this device; import/export JSON backups to move them.],
)

The top bar holds the *language switcher (AR / FR / EN)* and *Export Policy Brief (PDF)*. Arabic switches the whole app to right-to-left, including charts and tables.

= 4. Formulas <formulas>

== Baseline unregulated equilibrium

Constant-elasticity (log-linear) demand and supply calibrated around the observed reference price $P_0$ and quantity $Q_0$.

#align(center)[
  $ Q_d(P) = Q_0 (P / P_0)^(epsilon_d), quad Q_s(P) = Q_0 (P / P_0)^(epsilon_s) $
]

#align(center)[
  $ P_"eff" = min(P^*, P_(c,"ret")) + S, quad Q_"total" = Q_s(P_"eff") + Delta Q_"stock" $
]

== Regulated supply & rationing

When the ceiling sits below cost-plus-margin, suppliers withhold supply from the official channel; the diverted fraction $theta$ rises with the margin squeeze and decays exponentially with enforcement intensity $mu$.

#align(center)[
  $ theta = 1 - exp(-alpha dot (max(0, C_0 (1 + m_0) - P_(c,"ret")) / C_0) dot (1 - mu)^beta) $
]

#align(center)[
  $ Q_"reg" = (1 - theta) Q_"total", quad Delta Q_"shortage" = max(0, Q_d(P_(c,"ret")) - Q_"reg") $
]

== Parallel-market price estimate

The model estimates a parallel-market price from unmet demand, the estimated diverted quantity, and an enforcement risk premium. This is a heuristic estimate, not a market-clearing solution.

#align(center)[
  $ P_"par" = P_(c,"ret") dot (1 + Delta Q_"shortage" / (Q_"par" + delta))^(1 / abs(epsilon_d)) dot (1 + kappa mu) $
]

#align(center)[
  $ Q_"par" = theta Q_"total" $
]

*Important limitation:* the formula is still evaluated when the estimated diversion is zero (`Q_par = 0`). In that case the model can produce a very large price from the shortage and the small-quantity damper alone. The result is capped at *1,000,000 DZD/kg* as a numerical safeguard. That cap is not a forecast or a plausible market price; treat extreme results, especially the cap, as an indication that this heuristic is outside its useful range.

== Welfare, fiscal & household metrics

Government expenditure aggregates the subsidy, stock cost and quadratic enforcement cost; the average household price is volume-weighted across both channels; DWL combines the Harberger triangle with parallel rent dissipation.

#align(center)[
  $ G = S dot Q_"total" + c_"stock" dot Delta Q_"stock" + c_"enf" dot mu^2 $
]

#align(center)[
  $ P_"avg" = (Q_"reg" dot P_(c,"ret") + Q_"par" dot P_"par") / (Q_"reg" + Q_"par"), quad text("DWL") = 1/2 (P_"par" - P_c) Delta Q_"shortage" + (P_"par" - P_c) Q_"par" $
]

== Variable & Unit Table

#table(
  columns: (1fr, 3fr, 1.5fr),
  inset: 5pt,
  stroke: 0.4pt + rgb("#D5E0E5"),
  fill: (x, y) => if y == 0 { rgb("#EAF1F3") } else { white },
  [*Symbol*], [*Meaning*], [*Unit*],
  [$P_0$], [Observed reference price], [`DZD/kg`],
  [$Q_0$], [Observed reference quantity], [`t`],
  [$epsilon_d$], [Price elasticity of demand (negative)], [—],
  [$epsilon_s$], [Price elasticity of supply (positive)], [—],
  [$C_0$], [Unit production/import cost], [`DZD/kg`],
  [$m_0$], [Normal competitive margin], [—],
  [$mu$], [Monitoring & enforcement intensity], [`[0, 1]`],
  [$theta$], [Fraction diverted to the parallel market], [`[0, 1]`],
  [$Delta Q_"stock"$], [Strategic stock release], [`t`],
  [$S$], [Unit subsidy], [`DZD/kg`],
)

#block(
  fill: rgb("#F1F6F7"),
  inset: 8pt,
)[
  *Common reference ranges for staple foods:* demand elasticity between $-0.1$ and $-0.6$; short-run supply elasticity between $0.05$ and $0.8$.
]

= 5. How the economic model works <economic-model>

Partial-equilibrium, constant-elasticity curves calibrated at a reference point `(p0, q0)`:

```text
Demand:  Qd(p) = q0 · (p / p0)^eps_d        (eps_d < 0)
Supply:  Qs(p) = q0 · (p / p0)^eps_s        (eps_s > 0)
Free market: p* = p0, q* = q0
```

*With a binding retail ceiling `p_c < p*`:*

1. Effective producer price = `p_c + subsidy`; total available quantity `Q = Qs(p_c + subsidy) + stock_release`.
2. *Margin squeeze* = how far the ceiling sits below the competitive cost-plus-margin price `c0·(1+m0)`. The deeper the squeeze and the weaker the enforcement `mu`, the more suppliers divert to the parallel market: `theta = 1 − exp(−alpha · squeeze · (1−mu)^beta)` (0 when there is no squeeze).
3. Official quantity `q_reg = (1−theta)·Q`; parallel quantity `q_par = theta·Q`.
4. *Shortage* = `max(0, Qd(p_c) − q_reg)`.
5. *Parallel-price estimate* uses unmet demand, the diverted quantity, a small-quantity damper `delta`, and an enforcement risk premium `kappa·mu`: `p_par = p_c · (1 + shortage/(q_par + delta))^(1/|eps_d|) · (1 + kappa·mu)`.

This price is a heuristic, not a solved market-clearing equilibrium. It is calculated even when `q_par = 0`; a large result is capped at *1,000,000 DZD/kg* to prevent numerical runaway. The cap is only a software safety limit, not a real-world estimate. Do not interpret it as a plausible price forecast.

*Fiscal cost* (million DZD) = `subsidy·(q_reg+q_par)/1e6 + c_stock·stock_release + c_enf·mu²`. *Household spending change* compares `p_avg·Q` (volume-weighted official/parallel price) with baseline spending `p*·Qd(p*)`. *DWL* = Harberger triangle on the shortage plus rent dissipation on diverted quantity.

*Wilaya optimizer* — linear program (pure-Rust solver, no external DLLs):

```text
minimize  Σ_w [ priority_w · 0.5 · (deficit_w − alloc_w) + transport_w/1000 · alloc_w ]
subject to  Σ alloc_w ≤ total_stock,   0 ≤ alloc_w ≤ deficit_w
```

i.e. serve the wilayas where an unmet tonne hurts most (priority) and delivery is cheapest first.

The exact same math lives in two places that must stay identical:

- *Rust (authoritative inside the app):* `src-tauri/src/model/market.rs`, `scenarios.rs`, `optimizer.rs`
- *TypeScript mirror (browser fallback + instant slider feedback):* `src/engine.ts`

= 6. How the app is built (architecture) <architecture>

```text
┌────────────────────────── Tauri v2 native window ──────────────────────────┐
│  React 18 + TypeScript + Tailwind (src/)                                   │
│   • SimContext holds commodity / calibration / policy state                │
│   • sliders recompute outcomes locally via src/engine.ts (60 fps)          │
│   • comparison / sensitivity / optimizer / PDF call Rust commands          │
│                │ invoke() IPC (JSON serde structs)                         │
│  Rust backend (src-tauri/src/)                                             │
│   • model/  : market, scenarios, optimizer, presets  (the economics)       │
│   • pdf.rs  : printpdf-based Policy Brief generator (AR/FR/EN)             │
│   • main.rs : #[tauri::command] surface + dialog plugin                    │
└────────────────────────────────────────────────────────────────────────────┘
```

Rust commands exposed to the UI (`src-tauri/src/main.rs`):

#table(
  columns: (1.5fr, 3.5fr),
  inset: 5pt,
  stroke: 0.4pt + rgb("#D5E0E5"),
  fill: (x, y) => if y == 0 { rgb("#EAF1F3") } else { white },
  [*Command*], [*Purpose*],
  [`get_commodities`], [commodity presets (calibration + suggested policy anchors)],
  [`get_wilayas`], [default wilaya list (deficit / transport / priority)],
  [`run_simulation`], [one calibration + policy → outcomes],
  [`compare_scenarios`], [the four regimes],
  [`sensitivity`], [elasticity low/base/high rows for the tornado chart],
  [`optimize_wilayas`], [LP allocation for a stock budget],
  [`export_pdf`], [builds the PDF bytes from a fully localized report payload],
  [`write_pdf`], [writes bytes to the path chosen in the save dialog],
  [`get_logo_asset`], [finds the logo file for the PDF header],
  [`load_scope_data` / `save_scope_data`], [loads and saves the user's data override],
)

`src/api.ts` wraps every command with a browser fallback to `src/engine.ts`, so the identical UI works with or without the native shell.

= 7. The PDF export pipeline <pdf-pipeline>

1. *Frontend assembles the report* (`src/useExportPdf.ts` + `src/pdfReport.ts`): all labels are already translated, numbers formatted with `Intl` for the active locale, and the supply/demand diagram is converted to normalized vector polylines/rectangles/labels. A sanitizer strips characters the embedded font lacks (Unicode minus, subscript digits, zero-width bidi marks).
2. *Rust renders it* (`src-tauri/src/pdf.rs`) with `printpdf`: A4, embedded *IBM Plex Sans Arabic* (regular + bold), navy/teal/amber brand palette, logo header, parameter and outcome tables, vector chart, four-regime grid, methodology section, page numbers and footer. Page breaks keep headings with their content.
3. *Arabic text is shaped manually* because printpdf draws glyphs verbatim: `arabic_reshaper` (letter joining) → `unicode-bidi` (visual reordering) → *glyph mirroring* of paired punctuation inside RTL runs (so `(طن)` prints with correctly curved brackets, not inverted ones) → painted left-to-right. RTL pages mirror margins, table columns and the logo position.
4. *Save dialog* (`tauri-plugin-dialog`) → `write_pdf` writes the file to the chosen location. In a plain browser the PDF downloads directly instead.

= 8. Updating the data (products, wilayas, cases) <data>

Use the *Data Editor* in the sidebar to edit products, wilaya optimizer inputs, and case studies. Changes are saved in the app's writable data directory and used across the simulator, optimizer, comparison, and case-study views. Use *Export backup* or *Import JSON* to move data between devices. The source file `data/scope-data.json` remains the starter dataset and can still be edited manually; manually changed source data must be rebuilt into the app. Its `_README` block documents every field.

The file has three lists:

- `products` — the commodities in the simulator selector, comparison and PDF.
- `wilayas` — the rows of the stock-release optimizer.
- `cases` — the study-case cards; "Load into simulator" works automatically.

The editor validates changes before saving and provides a restore-starter-data action. Browser preview stores edits in local storage; the native app stores them in its app data directory.

== 8.1 Adding a product

Copy an existing product block, paste it at the end of the `products` list, and edit:

```json
{
  "id": "tomatoes",
  "name": { "en": "Tomatoes", "fr": "Tomates", "ar": "طماطم" },
  "price": 90,
  "quantity": 30000,
  "cost": 55,
  "ceiling": 70,
  "subsidy": 15,
  "stock_release": 2000
}
```

Only `id`, `name`, `price` (DZD/kg), `quantity` (tonnes) and `cost` (DZD/kg) are required. Everything else is optional and has a documented default: `demand_sensitivity` (−0.4), `supply_sensitivity` (0.6), `markup` (0.2), `ceiling` (⅔ of price), `producer_ceiling` (0), `subsidy` (0), `stock_release` (0), and `advanced` (`alpha` 3, `beta` 2, `delta` 100, `kappa` 0.1 — the parallel-market tuning parameters). Names may be given in one language only; the app falls back to the others.

*Replacing demo figures with official data:* edit `price`/`quantity` from observed market prices/volumes (e.g. ONILEV / ministry bulletins), the sensitivities from published estimates or your own regression, `cost`/`markup` from import/production cost accounts. Keep the units: *DZD/kg, tonnes, million DZD*. The UI badge ("Illustrative data…") lives in `app.badge` in the three dictionaries — change it once your data is official.

== 8.2 Adding a wilaya

```json
{ "id": "tlemcen", "name": { "en": "Tlemcen", "fr": "Tlemcen", "ar": "تلمسان" }, "deficit": 2000, "transport": 20, "priority": 0.8 }
```

`id`, `name`, `deficit` (tonnes) are required; `transport` (DZD/kg, default 10) and `priority` (0–1, higher = served first, default 0.8) are optional. All 58 wilayas can be listed this way — the optimizer scales trivially.

== 8.3 Adding a study case

```json
{
  "id": "tomatoes-summer-2026",
  "product": "tomatoes",
  "date": { "en": "July 2026" },
  "title": { "en": "Summer 2026 tomato ceiling" },
  "body": { "en": "What happened, in one or two sentences." },
  "facts": [ { "text": { "en": "Ceiling of 70 DZD/kg" }, "status": "verified" } ],
  "calibration": { "demand_sensitivity": -0.5 },
  "policy": { "ceiling": 70, "monitoring": 0.3 }
}
```

`product` must be the `id` of a product in the same file. `calibration` overrides any product field for this case only (including `advanced.delta` etc.); `policy` sets the loaded sliders (`ceiling`, `producer_ceiling`, `subsidy`, `stock_release`, `monitoring` 0–1; omit `ceiling` for no ceiling). `facts` statuses are `verified` (official decree) or `press` (press-reported).

== 8.4 Policy defaults, costs and slider ranges

- Suggested policy anchors: the `ceiling` / `producer_ceiling` / `subsidy` / `stock_release` fields of each product in the data file.
- Stock logistics cost `c_stock` (million DZD/tonne) and enforcement cost scale `c_enf` (million DZD): defaults in `src/state/SimContext.tsx` (`DEFAULT_POLICY`) and `src/data.ts` (cases); slider bounds live in `src/views/SimulatorView.tsx`.
- Shortage penalty used by the optimizer: `SHORTAGE_PENALTY_PER_T` in *both* `src-tauri/src/model/optimizer.rs` and `src/engine.ts` (keep them equal).

== 8.5 After any data edit

The file must stay valid JSON (quotes, commas, braces). If it is broken, the app says so explicitly at startup. To check and ship:

```bash
npx tsc --noEmit                 # frontend type check
cd src-tauri && cargo test       # engine + data + PDF contract tests
```

then rebuild the installer or restart dev mode. If you changed anything that feeds the PDF (payload shape or translations), refresh the contract fixtures first — see Section 9.

= 9. Translations and branding <translations>

- *Languages:* `src/i18n/en.json`, `fr.json`, `ar.json`. Same key tree in all three; the app falls back to the key path if a translation is missing. Arabic automatically flips layout direction (`dir="rtl"`), chart anchors and PDF mirroring.
- *Adding a language:* copy a dictionary, translate, register it in `src/i18n/index.tsx`.
- *Logo:* drop `logo.png` (or `.svg`/`.jpg`) into `src-tauri/assets/logo/` — used by the PDF header; the in-app logo component is `src/components/AppLogo.tsx` and the window/installer icons live in `src-tauri/icons/` (regenerate with `npm run tauri icon <png>`).
- *PDF fonts:* `src-tauri/assets/fonts/` (IBM Plex Sans Arabic regular/bold, embedded at compile time). If you swap fonts, re-check glyph coverage for Arabic, digits and punctuation.
- *Colors:* brand palette constants at the top of `src-tauri/src/pdf.rs` and in `src/index.css` / Tailwind config (navy `#0F2942`, teal `#0D9488`, amber `#D97706`).

= 10. Tests and verification <tests>

```bash
cd src-tauri
cargo test          # 13 tests: market behaviour, optimizer, scenarios, PDF generation
```

The PDF tests include a *frontend contract test*: real report payloads produced by the actual TypeScript code (`src/pdfReport.ts` + the locale dictionaries) are stored as `src-tauri/tests/fixtures/report-ar.json` and `report-fr.json` and fed through the Rust serializer/renderer, so frontend and backend can never drift apart silently.

Regenerate the fixtures after changing `src/pdfReport.ts`, `src/useExportPdf.ts` or translations:

```bash
npx esbuild scripts/gen-pdf-fixture.mts --bundle --format=esm --platform=node --outfile=scripts/gen-pdf-fixture.bundle.mjs
node scripts/gen-pdf-fixture.bundle.mjs
del scripts\gen-pdf-fixture.bundle.mjs
```

The tests also write sample PDFs to your temp folder (`scope-lens-fixture-ar.pdf`, `scope-lens-fixture-fr.pdf`, …) for visual inspection.

Frontend checks: `npx tsc --noEmit` (types) and `npm run build` (production bundle).

= 11. Project layout <project-layout>

```text
├── SPEC.md                     authoritative product/spec document
├── README.md                   this file
├── data/scope-data.json        starter data: products, wilayas, study cases
├── package.json                frontend scripts (dev / build / tauri)
├── scripts/
│   └── gen-pdf-fixture.mts     regenerates Rust PDF contract fixtures from TS code
├── src/                        React + TypeScript frontend
│   ├── App.tsx                 shell: top bar + sidebar + view switch
│   ├── api.ts                  IPC wrappers with browser fallbacks
│   ├── engine.ts               TS mirror of the Rust economics
│   ├── data.ts                 data schema, validation, and normalization
│   ├── pdfReport.ts            builds the PDF payload (tables + vector chart)
│   ├── useExportPdf.ts         export flow: sanitize → invoke → save dialog
│   ├── types.ts                shared serde-mirroring types
│   ├── i18n/                   en / fr / ar dictionaries + provider
│   ├── state/SimContext.tsx    global simulator state
│   ├── state/ScopeDataContext.tsx persisted editable data
│   ├── components/             TopBar, Sidebar, charts, controls, logo
│   └── views/                  simulator, optimizer, cases, editor, and analysis screens
└── src-tauri/                  Rust backend + native packaging
    ├── tauri.conf.json         window, bundle (MSI), dev/build commands
    ├── capabilities/           IPC permissions (dialog save)
    ├── assets/                 logo/ + fonts/ (embedded into the binary)
    ├── icons/                  app/installer icons
    ├── tests/fixtures/         PDF contract payloads (ar, fr)
    └── src/
        ├── main.rs             Tauri commands + plugin registration
        ├── pdf.rs              Policy Brief renderer (shaping, bidi, mirroring, layout)
        └── model/
            ├── market.rs       calibration/policy/outcome structs + simulation
            ├── scenarios.rs    four regimes + elasticity sensitivity
            ├── data.rs         reads the embedded starter dataset
            ├── optimizer.rs    wilaya LP + default wilayas from the data file
            └── presets.rs      product presets from the data file
```

= 12. Troubleshooting <troubleshooting>

#table(
  columns: (2fr, 3.5fr),
  inset: 5pt,
  stroke: 0.4pt + rgb("#D5E0E5"),
  fill: (x, y) => if y == 0 { rgb("#EAF1F3") } else { white },
  [*Symptom*], [*Fix*],
  [`cargo run` / `tauri dev`: "Port 1420 already in use"], [Another dev server owns the port. Use `cargo run --no-default-features` in `src-tauri`, or stop the other server first.],
  [Browser preview: PDF button downloads instead of showing a save dialog], [Expected outside the native app; the save dialog exists only in the Tauri window.],
  [Edited `data/scope-data.json` but the running app shows old numbers], [The native binary embeds the starter data at build time — rebuild the app. Changes saved through the Data Editor are stored separately in the app data directory and load on startup.],
  [Parallel-market price reaches 1,000,000 DZD/kg], [This is the model's numerical safety cap, not a forecast. The heuristic can still return a high value when diversion is zero; see Section 5.],
  [Arabic PDF shows empty boxes], [A character missing from the embedded font slipped through. The sanitizer in `src/useExportPdf.ts` strips the known offenders; extend `PDF_CHAR_FIXES` if you introduce new symbols.],
  [Arabic brackets look inverted in a PDF], [Should not happen anymore: `shape_text` in `src-tauri/src/pdf.rs` mirrors paired punctuation in RTL runs. If you add new bracket-like characters, extend `mirror_char`.],
  [Installer build fails on Windows], [Ensure Rust MSVC toolchain + Visual Studio Build Tools (C++ workload) and WebView2 runtime are installed.],
  [Window is blank in dev mode], [The frontend server isn't running: start `npm run dev` first, then the Rust shell.],
)

= 13. Get source code <source-code>

Invite your friend on github:

On the repo page: Settings → Collaborators → Add people  
Enter her GitHub username or email, send the invite — she accepts from her email or her GitHub notifications.

What to do on their side:

```bash
git clone https://github.com/USERNAME/scope-lens.git
cd scope-lens
npm install
npm run dev
```

That gives them the full app in their browser at http://localhost:1420. To run it as a native Windows window or build the installer, they'll also need the Rust toolchain + Visual Studio Build Tools (README section 2 covers it).

Later, whenever we change something: `git add .` → `git commit -m "what changed"` → `git push`

#align(center)[
  #text(fill: rgb("#687782"), style: "italic")[SCOPE Lens v0.1.0 — illustrative simulation for policy discussion, not an official forecast.]
]
