# Victory Screen Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show a one-shot victory modal after the fourth boss with continue and menu actions.

**Architecture:** `QuarterManager` remains the source of progression truth and emits completion once. `GameUI` listens for completion, pauses the game, renders final statistics, and handles both actions.

**Tech Stack:** Godot 4.7, GDScript, `.tscn`

**Spec:** `docs/superpowers/specs/2026-11-23-victory-screen-design.md`

## Global Constraints

- Victory occurs only after all four progression bosses.
- The victory screen appears once per run.
- Continuing preserves the current run.
- Menu returns to `res://scenes/MainMenu.tscn`.

## Review Focus

- Boss defeats one through three must not trigger victory.
- The fourth defeat must emit one completion event.
- Additional calls after completion must not emit again.
- Continue must hide the modal and unpause.
- Menu must unpause before changing scenes.

---

### Task 1: One-shot completion state

**Files:**
- Modify: `scripts/QuarterManager.gd`
- Modify: `tests/test_quarter_manager.gd`

**Interfaces:**
- Produces: `signal game_completed` and one-shot completion state reset by `reset_run()`.

- [ ] Extend the manager test to defeat four bosses and assert one completion event.
- [ ] Run it and confirm failure.
- [ ] Emit completion exactly once after the fourth registered boss defeat.
- [ ] Run the test and confirm it passes.

### Task 2: Victory modal and actions

**Files:**
- Modify: `scenes/UI.tscn`
- Modify: `scripts/GameUI.gd`
- Create: `tests/TestVictoryScreen.tscn`
- Create: `tests/test_victory_screen.gd`

**Interfaces:**
- Consumes: `QuarterManager.game_completed`.
- Produces: paused victory modal, continue action, menu action, and run statistics.

- [ ] Write a scene test for show, continue, and one-shot behavior.
- [ ] Run it and confirm failure.
- [ ] Add and connect the victory panel.
- [ ] Run the scene test, full regression suite, and main scene smoke test.
