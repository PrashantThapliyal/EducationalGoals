---
name: game-test-regression
description: Smoke, unit, functional, save and regression tests for the Godot game. Use after any change to code, data, models or shaders, before a commit or release, or when asked to test the game or check that nothing broke.
---

# Regression testing

Run every check that needs no window (under a minute on a recent Mac):

    waterworks_island/tests/all.sh /path/to/godot

| Check | What it proves |
| --- | --- |
| import | the project opens and every script and shader parses (smoke) |
| rules | the maths, that every stored solution works, that every place can be reached (unit) |
| footing | nowhere to stand is sunk into a model (collision) |
| saves | progress survives, saves from older versions load, broken saves start afresh |
| story, story2, easy, normal, hard, extreme | the whole game played by mouse events (functional) |

## Rules

1. Run it before changing anything, so old failures are not mistaken for new ones.
2. For a bug, first add a check that fails because of it. Then fix it and see the check pass.
3. Read the first failure in a log. Later ones in a playthrough often follow from it.
4. If a check fails once and then passes, run it at least five more times and report how often it failed. Do not call it fixed.
5. New save fields need a default in `GameState._load` and a case in `tests/saves.gd`. Never test on the real save: set `GameState.path`.
6. Never loosen a check to make it pass without saying so.

Report which checks ran, what failed with its first message, and what was not run. These checks draw nothing:
for looks use `game-test-visual`, for speed `game-test-performance`, for browsers and phones `game-test-compatibility`.
