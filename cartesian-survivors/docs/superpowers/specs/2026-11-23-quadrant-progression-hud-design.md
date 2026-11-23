# Quadrant Progression and HUD Design

## Intent

Make quadrant progression immediately understandable and prevent combat collisions from moving the player across a locked boundary.

## Goals

- Show the current progression objective in Portuguese: solve the quadrant station, then defeat its boss, then cross the unlocked boundary.
- Keep bosses as the only event that unlocks the next quadrant.
- Make solving the current quadrant's station enable the boss for that quadrant.
- Apply the same locked-quadrant movement rule to the player and enemies.
- Draw a stronger barrier with the message `QUADRANTE BLOQUEADO`.
- Support `-` to zoom in/reduce the visible field and `=` to zoom out/increase viewing distance, using the existing camera limits.

## Non-goals

- Equations do not unlock quadrants directly.
- Minibosses do not unlock quadrants.
- Combat balance and equation content remain unchanged.

## Constraints

- Preserve the existing Godot 4.7 project structure and visual palette.
- Keep the four existing stations and their positions.
- Progression resets when a new run starts.

## Approach

The selected approach centralizes progression and boundary decisions in `QuarterManager`. Stations report a solved equation for their own quadrant. `EnemySpawner` only creates the quadrant boss after that state is reached, and `Enemy` reports the boss defeat to unlock the next quadrant. Both `Player` and `Enemy` pass their intended movement through the same boundary rule, with a post-movement correction to handle physics recovery.

The HUD presents a compact objective card with three states: equation pending, boss released, and all quadrants cleared. The world barrier gains layered lines and a readable locked-quadrant label.

