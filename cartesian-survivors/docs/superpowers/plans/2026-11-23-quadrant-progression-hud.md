# Quadrant Progression and HUD Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Clarify station-to-boss progression in the HUD and stop collision recovery from moving actors into locked quadrants.

**Architecture:** `QuarterManager` owns progression state, objective text, and shared movement constraints. Stations unlock boss spawning, bosses unlock quadrants, and player/enemy physics call the same constraint before and after movement. The HUD and barrier consume that central state.

**Tech Stack:** Godot 4.7, GDScript, `.tscn` scenes

**Spec:** `docs/superpowers/specs/2026-11-23-quadrant-progression-hud-design.md`

## Global Constraints

- Bosses are the only event that unlocks the next quadrant.
- A quadrant station must be solved before its boss can spawn.
- Use Portuguese UI copy and preserve the current palette.
- Both player and enemies must stay out of locked quadrants.

## Review Focus

- A collision recovery step crossing an axis must return the actor to its last legal position.
- A miniboss death must not unlock a quadrant.
- A solved station must release only the current quadrant boss.
- Restarting a run must reset equation and boss state.
- The final quadrant must show completion without attempting another unlock.

---

### Task 1: Central progression and boundary rules

**Files:**
- Modify: `scripts/QuarterManager.gd`
- Create: `tests/test_quarter_manager.gd`

**Interfaces:**
- Produces: `mark_equation_solved(index: int)`, `can_spawn_boss() -> bool`, `mark_boss_spawned()`, `register_boss_defeat()`, `constrain_position(previous: Vector2, desired: Vector2) -> Vector2`, and HUD objective getters.

- [ ] Write failing headless tests for station gating, boss-only unlocking, run reset, and crossing both axes.
- [ ] Run the tests and confirm failure because the interfaces do not exist.
- [ ] Implement the minimal progression state and shared boundary rule.
- [ ] Run the tests and confirm they pass.

### Task 2: Station and boss lifecycle

**Files:**
- Modify: `scripts/MapChests.gd`
- Modify: `scripts/EnemySpawner.gd`
- Modify: `scripts/Enemy.gd`
- Modify: `scripts/MimicChallenge.gd`

**Interfaces:**
- Consumes: Task 1 progression methods.
- Produces: station success releases the current boss; boss death unlocks the next quadrant; miniboss death only grants its existing chest/token rewards.

- [ ] Add an integration test for the progression state transition around station success and boss defeat.
- [ ] Confirm the test fails before wiring callbacks.
- [ ] Pass station quadrant metadata through the challenge reward and gate boss spawning on `can_spawn_boss()`.
- [ ] Run the integration and manager tests.

### Task 3: Shared actor boundary enforcement

**Files:**
- Modify: `scripts/Player.gd`
- Modify: `scripts/Enemy.gd`
- Modify: `scripts/EnemySpawner.gd`

**Interfaces:**
- Consumes: `QuarterManager.constrain_position(previous, desired)`.
- Produces: player and enemies remain in unlocked space before and after physics movement; new enemies spawn in unlocked space.

- [ ] Extend the boundary test with diagonal and post-collision movement cases and confirm failure.
- [ ] Apply the shared constraint to player/enemy physics and legalize spawn positions.
- [ ] Run the headless tests.

### Task 4: Objective HUD and barrier presentation

**Files:**
- Modify: `scenes/UI.tscn`
- Modify: `scripts/GameUI.gd`
- Modify: `scripts/QuarterBarrier.gd`

**Interfaces:**
- Consumes: progression objective text/state from Task 1.
- Produces: a visible objective card and a layered barrier labeled `QUADRANTE BLOQUEADO`.

- [ ] Add the objective card nodes and update them from `GameUI`.
- [ ] Draw the barrier with glow, core line, repeated warning marks, and labels facing each locked boundary.
- [ ] Run Godot headless import and launch checks, then visually inspect the running scene.

### Task 5: Keyboard camera zoom

**Files:**
- Modify: `scripts/Player.gd`

**Interfaces:**
- Produces: `-` zooms in and `=` zooms out through the same clamped target zoom used by the mouse wheel.

- [ ] Add keyboard input handling for physical minus and equal keys.
- [ ] Verify both directions respect the existing `1.0..2.5` zoom range.
- [ ] Run the Godot headless launch check.

