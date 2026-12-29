---
name: game-test-playtest
description: Playtests of the game as a new player and as a learner - tutorial, direction, story, difficulty, fairness, accessibility and whether the maths is really learned. Use after changing levels, puzzles, story, tutorial or guidance, or when players are lost, stuck or bored.
---

# Playtesting

Play from a new save as someone aged 11 to 14 who has never seen the game. Do not use what you know from the code.

## Go through

1. **First five minutes.** Is it clear who I am, what is wrong, what to do and how? Is each control taught by using it?
2. **Direction.** At every moment, is the next step visible on screen? Turn away and wander off: does something lead back?
3. **Being stuck.** Try wrong answers on purpose. Does the result show why it is wrong? Does the first hint nudge and a later one show more?
4. **Difficulty.** Does each puzzle add one idea to the last? Note tries and time for each stage. Look for sudden jumps and for repeats.
5. **Learning.** Could it be solved by trying everything, without the idea? If so, change the numbers or the choices.
6. **Correctness.** Check every number, picture and word against the maths. `tests/run_tests.gd` checks solutions, not wording.
7. **Exploit and break.** Jump at edges, click fast, leave midway, open the map during everything, close and reopen the game.
8. **Accessibility.** Is anything told by colour or sound alone? Can text be read at arm's length? Can talk be skipped and taken at one's own pace?

## Report

List what was found from worst to least: where, what happened, what a player would think, and the smallest fix.
Say plainly that this was a review by Claude, not by children. For real sessions, suggest three to five players, watch
without helping, and note where they pause, what they try first and what they say.
