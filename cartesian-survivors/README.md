# Cartesian Survivors

Cartesian Survivors is a 2D survival game built with Godot 4.7. Fight geometric enemies, collect experience, upgrade math-themed weapons, and explore a world organized around the Cartesian plane. The game interface is primarily in Portuguese.

## Run the game

1. Open Godot 4.7 or later and import [`project.godot`](project.godot).
2. Open the project and press **F5** to run the configured main scene (the menu).
3. Choose Euler or Descartes and start a run.

No external dependencies are declared by the project.

## How to play

- Move around and survive enemies that pursue you. The pencil attacks automatically, so focus on movement and positioning.
- Defeat enemies and collect XP gems. Level-ups pause the game and offer weapon or passive upgrades, and each card previews the stats it improves.
- Use the **Enable auto-upgrade** button on the level-up screen (or the matching button in the pause menu) to let the game pick upgrades automatically. Auto mode prioritizes healing at low HP and can be turned off from the pause menu at any time.
- Press **Esc** during a run to pause and see your stats (health, speed, pickup radius, level, weapons and passives) on the left side.
- Regular minibosses appear every **30–45 seconds** and drop extra XP; they do **not** unlock quarters. Sector bosses appear at **3:00, 6:00, 9:00 and 12:00**, unlock the next quadrant, and drop a chest plus a token needed to open one.
- Defeat the final boss at **15:00** to win the run; a victory screen pauses the game.
- Boss spawn and defeat banners explain the mechanic, and the sector-boss banner teaches new players what to do next.
- Approach a chest or math station and press **E** to interact. Several math stations are spread across the map.
- Some chests are mimics and start a math challenge. Every wrong answer costs **15 HP** (`BalanceConfig.math_error_hp_cost`). The number of attempts comes from your current HP — the more HP you have, the more attempts. Missing them all leaves you with **1 HP**. Correct answers grant a temporary power boost or a skill point.
- Math stations present challenges involving coordinates, the Pythagorean theorem, arithmetic progressions, and systems of equations.

## Characters

| Character | Starting weapon | HP | Speed | XP pickup radius |
|---|---|---:|---:|---:|
| Euler (P1) | Pencil | 100 | 320 | 140 |
| Descartes (P2) | Compass | 85 | 360 | 180 |

These are base character values; permanent upgrades may affect a run.

Descartes (P2) starts with the Compass, which orbits and damages enemies around him. The old **Origin Pulse** has been removed from the game.

## Combat and progression

Enemy waves grow over time and include several polygon types, minibosses, and bosses. Current defaults:

- Regular miniboss interval: **30–45 seconds (random)**
- Sector bosses: **3:00, 6:00, 9:00 and 12:00** (they unlock quadrants)
- Final boss: **900 seconds (15:00)** — defeating it ends the run with a victory
- Maximum active enemies: **45**
- XP gems: **1** per regular enemy, **4** per miniboss, **8** per sector boss, **9** per final boss

The world is divided into four math-themed quadrants. Q1 (upper right) is initially unlocked. Each **sector boss** kill advances the unlocked-quarter count when the survival time reaches `180 × unlocked_quarters` seconds, so late kills are not wasted. Barrier lines mark locked quadrants.

## Chests and math stations

- Sector bosses spawn a chest when defeated; opening it consumes a sector-boss token. Regular minibosses only drop XP.
- A chest has a **1 in 5** chance to be a mimic. A regular chest opens a skill-upgrade choice; a mimic starts a math challenge.
- Four stations around the map cover coordinates, Pythagorean theorem, arithmetic progressions, and systems of equations.
- Interact within **72 world units** by pressing **E**.

## Weapons and upgrades

Weapons: pencil, compass, set square, protractor, and ruler. Passives: Pi, Euler's number, and Pythagoras. Weapons can reach level 10 and passives level 5. Permanent meta upgrades are purchased from the menu using Knowledge earned by solving challenges.

## Controls

| Action | Control |
|---|---|
| Move | **WASD** or **arrow keys** |
| Interact with nearby chest/station | **E** |
| Pause/resume during a run | **Esc** |
| Toggle fullscreen | **F11** |
| Zoom camera | **Mouse wheel** |
| Attack | Automatic |

## Tests

The project includes a headless test scene that exercises the shared meta shop, the skill-tree layout, math generators and answer matching, the damage pipeline, quarter unlocking, and the main scene:

```sh
godot --headless --path cartesian-survivors res://tests/test_runner.tscn
```

The scene exits with code `0` when every check passes and `1` otherwise.

### Infinite knowledge for testing

When run from the editor, the meta shop starts in test mode with infinite knowledge (the HUD shows the infinity icon and purchases cost nothing). To control it manually:

- **F9** inside the skill tree toggles the mode;
- `--infinite-knowledge` (or `--test-knowledge`) enables it;
- `--no-infinite-knowledge` disables it even when launched from the editor;
- `CARTESIAN_INFINITE_KNOWLEDGE=1` enables it through the environment;
- **Esc** closes the tree.

The mode never changes the saved knowledge value; it only skips the cost, and prerequisites still apply.

### Icons and math references

- Icons come from the [Lucide](https://lucide.dev) font (`assets/Fonts/lucide.ttf`), merged with JetBrains Mono as a global font by [`scripts/Lucide.gd`](scripts/Lucide.gd). The font is registered in the default ThemeDB theme for text controls (`Label`, `Button`, etc.), so static scene labels and `CanvasLayer` contents also get the fallback. Build labels with `Icons.with("brain", "text")`.
- The skill tree flows **top to bottom**, in five progression rows, and its background panel is opaque.
- Each node shows a math reference: Fibonacci, Newton, Leibniz, Riemann, Cauchy, Weierstrass, Noether, Mandelbrot, Pythagoras, Cayley, Euclid, Descartes, Archimedes, Pascal, Fermat, and Euler.

## Project layout

| Path | Purpose |
|---|---|
| [`project.godot`](project.godot) | Project settings, main scene, and autoloads |
| [`scenes/`](scenes/) | Game, menu, UI, enemies, pickups, and weapon scenes |
| [`scripts/`](scripts/) | Player, enemy, combat, challenge, UI, and progression logic |
| [`tests/`](tests/) | Headless test runner and its scene |
| [`assets/`](assets/) | Artwork, fonts, and game resources |
| [`shaders/`](shaders/) | Cartesian-grid rendering |

The configured start scene is [`scenes/MainMenu.tscn`](scenes/MainMenu.tscn); gameplay runs in [`scenes/Main.tscn`](scenes/Main.tscn).

## Configuration notes

Gameplay tuning values live in [`scripts/BalanceConfig.gd`](scripts/BalanceConfig.gd): the regular miniboss interval range (30–45 s), sector-boss schedule, final boss and victory time (900 s), mimic chance, spawn pacing, weapon damage, and the reduced per-level meta upgrade scaling. Permanent meta upgrades are configured there as well.

---

## CDI Final Project — AP2 (UNICATÓLICA RN | Software Engineering | 2026.2)

- **Problem & Goal:** Gamify Differential and Integral Calculus (Modules 1–4: Functions, Limits, Derivatives, Integrals) inside a 2D Cartesian-plane survival game with real-time curve/area plotting ([`scripts/FunctionGraph.gd`](scripts/FunctionGraph.gd)) and LaTeX equation rendering ([`scripts/MathLatexView.gd`](scripts/MathLatexView.gd)).
- **Team:** Enzo Victório Rodrigues, Victor Gabriel Medeiros Caetano e Gyordan Dantas Freire**.
- **Implemented Math Modules** (in [`scripts/MimicChallenge.gd`](scripts/MimicChallenge.gd)):
  - **Module 1 — Functions (Q1):** Constant, affine, quadratic, absolute-value (modular), exponential, logarithmic, trigonometric, rational/sqrt domains, image, and function composition `f(g(x))`, displaying type, domain, image, and sample values/graph.
  - **Module 2 — Limits (Q2):** Finite-point limits (`(x²-a²)/(x-a)`, `(x³-a³)/(x-a)`, `(√(x+a)-√a)/x`, `sin(ax)/x`), limits at infinity, `0/0` indeterminations, and non-existence cases (`"não existe (infinito)"`).
  - **Module 3 — Derivatives (Q3):** 6 rules — Constant, Power, Sum/Difference, Product, Quotient, and Chain.
  - **Module 4 — Integrals (Q4):** 6 rules — Constant, Power, Sum/Difference, Exponential, Trigonometric, and Substitution (`u = x + k`), covering both indefinite and definite integrals (FTC + shaded area).
- **AI Prompt Log & Human Validation:** See the detailed Portuguese table in [`README-PT.md`](README-PT.md#3-registro-de-prompts-de-ia-e-validação-humana) documenting the AI prompts used, adjustments made, and manual algebraic/test verification.
- **Math Question Bank:** See [`README-PT.md`](README-PT.md#4-banco-de-questões-matemáticas-estações-baús-e-modo-demonstração) for the full list of all generated question types and accepted answer formats across Q1–Q4, Mimic Chests, and **Modo Demonstração**.
