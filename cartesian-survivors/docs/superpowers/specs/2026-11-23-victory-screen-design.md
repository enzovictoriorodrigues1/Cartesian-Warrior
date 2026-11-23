# Victory Screen Design

## Intent

Celebrate completion after the fourth progression boss while letting the player either end the run or keep playing.

## Goals

- Trigger victory exactly once when all four bosses have been defeated.
- Pause the game and show `PARABÉNS!` and `Você zerou o jogo` with run statistics.
- Offer `Continuar jogando` and `Voltar ao menu`.
- Continuing resumes the same run with all quadrants open and never shows the victory screen again in that run.

## Approach

`QuarterManager` emits a one-shot `game_completed` signal when the fourth boss is registered. `GameUI` owns a modal victory panel styled consistently with the existing game-over panel. The modal pauses the tree; continuing hides it and resumes, while returning to the menu reuses the existing menu transition.

