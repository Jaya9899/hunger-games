# 🎮 Level 2 Mini-Games — Hunger Games Project (5 Roles)

## Overview

This folder contains **5 fully interactive Level 2 mini-games**, one per in-game role. Inspired by **Squid Game** and **Among Us**. All rendering uses Godot's `_draw()` canvas API — no external textures needed.

| Signal | Description |
|---|---|
| `task_complete(score: int)` | Player succeeded; `score` = time_left × multiplier |
| `task_failed()` | Timer ran out or critical failure |

---

## How to Test Each Game

### Setup (same for all 5 games)
1. Open Godot Editor
2. **Scene → New Scene** (or Cmd+N)
3. Click **User Interface** to create a `Control` root node
4. Select the `Control` node → In the **Inspector**, scroll to **Script**
5. Click the Script dropdown → **Load** → navigate to `res://scripts/level2_minigames/`
6. Pick the `.gd` file for the game you want to test
7. **Cmd+S** → save as `test_level2.tscn`
8. Press **Fn + F6** to run the current scene

### What to Look For
- **Success**: The game shows a green banner and prints to the Output panel
- **Failure**: The game shows a red banner when the timer runs out or you lose all lives
- **Visual effects**: Sparks, glows, flashes, animations should all be visible

---

## Game 1: ⚡ Electrician — Wire Circuit Puzzle

**File:** `electrician_fusebox.gd`  
**Inspiration:** Among Us Electrical Task  
**Timer:** 45 seconds | **Score:** ×8 per second remaining

### How It Works
- 7 colour-coded wires at the bottom, 7 hex terminal nodes at the top
- **Click a wire tip** to pick it up → **click a terminal** to connect
- Wire colour must match terminal colour
- ✅ Correct match → wire snaps in place, glows green
- ❌ Wrong match → red spark particles fly out
- Connect all 7 wires to win

### Testing Checklist
- [ ] All 7 wires are visible with different colours (red, blue, green, yellow, purple, salmon, teal)
- [ ] Clicking a wire tip picks it up — it follows the mouse
- [ ] Dropping on matching terminal → green glow, wire stays
- [ ] Dropping on wrong terminal → red sparks, wire resets
- [ ] All 7 connected → green "CIRCUIT COMPLETE" banner
- [ ] Timer reaching 0 → red "TIME'S UP" banner

---

## Game 2: 🧪 Alchemist — Red Light, Green Light Pour

**File:** `alchemist_lab.gd`  
**Inspiration:** Squid Game — Red Light, Green Light  
**Timer:** 50 seconds | **Score:** ×6 per second remaining | **Lives:** 3

### How It Works
- A traffic light alternates between **GREEN** (POUR) and **RED** (STOP)
- **Hold left mouse button** during GREEN to pour liquid into the burette
- **Release the mouse** during RED — if you're still holding when it turns red, the burette **cracks** and you lose a life
- Fill the burette exactly to the yellow TARGET line (±4% tolerance)
- Overfilling also cracks the burette
- Pour speed increases across 6 phases as the burette fills
- Green/red intervals get shorter and more unpredictable

### Testing Checklist
- [ ] Traffic light shows GREEN with "POUR" text — clicking and holding fills the burette
- [ ] Traffic light switches to RED with "STOP" text — releasing stops the pour
- [ ] Pouring during RED → "💥 CRACK!" flash, life lost, burette drops a bit
- [ ] Losing all 3 lives → "BURETTE SHATTERED" fail screen
- [ ] Filling to the target line → green glow, "PERFECT MIXTURE" success banner
- [ ] Overfilling past target → crack
- [ ] Lives display shows hearts (♥♥♥)
- [ ] Phase counter increases as you fill higher
- [ ] Countdown bar under traffic light shows remaining phase time

---

## Game 3: 📡 Jammer — Simon Says Reactor

**File:** `jammer_signal.gd`  
**Inspiration:** Among Us — Reactor Meltdown  
**Timer:** 60 seconds | **Score:** ×5 per second remaining | **Rounds:** 7

### How It Works
- A 3×3 grid of colourful panels is displayed
- **WATCH phase**: panels flash in a sequence (you watch and memorize)
- **YOUR TURN**: click the panels in the same order
- Round 1: sequence of 2 → Round 7: sequence of 8
- ✅ Correct sequence → moves to next round
- ❌ Wrong click → the current round restarts (not the whole game)
- Complete all 7 rounds to jam the signal

### Testing Checklist
- [ ] 3×3 grid of 9 coloured panels is visible
- [ ] "WATCH THE SEQUENCE" label appears, panels flash one by one
- [ ] After flashing ends, label changes to "YOUR TURN"
- [ ] Clicking correct panels in order → ripple effect, progress updates
- [ ] Completing a round → "ROUND COMPLETE" flash, next round starts
- [ ] Clicking wrong panel → red flash overlay, "WRONG! Restarting round..."
- [ ] Round indicators (circles 1–7) on the right show progress
- [ ] Completing round 7 → cyan "SIGNAL JAMMED" banner with screen flash
- [ ] Timer reaching 0 → "TIME'S UP" fail banner

---

## Game 4: 🔧 Mechanic — Whack-a-Bolt

**File:** `mechanic_gate.gd`  
**Inspiration:** Whac-A-Mole meets Among Us Tasks  
**Timer:** 45 seconds | **Score:** ×5 per second remaining | **Fixes needed:** 15

### How It Works
- A 4×3 grid of bolt holes on a gate
- Bolts randomly pop up from holes — 3 types:
  - **Loose bolts** (amber hexagons) → click **🔧 WRENCH** button, then click the bolt
  - **Bent brackets** (red jagged shapes) → click **🔨 HAMMER** button, then click the bolt
  - **Chain locks** (blue rings) → click **⛓ CHAIN** button, then **drag** to the lock point
- Each bolt type shows a tool hint emoji below it
- Bolts disappear if not fixed in time (yellow timer bar per bolt)
- ❌ Wrong tool → red spark flash
- Fix 15 bolts total to lock the gate
- Bolt spawn rate increases as you progress

### Testing Checklist
- [ ] 4×3 grid of holes is visible
- [ ] Bolts pop up randomly in empty holes
- [ ] Three tool buttons on the right (Wrench, Hammer, Chain) — clicking one selects it (highlighted)
- [ ] Clicking a loose bolt with wrench selected → green flash, sparks, bolt disappears
- [ ] Clicking a bent bracket with hammer selected → green flash, sparks, bolt disappears
- [ ] Dragging chain to a chain lock → green flash, sparks, bolt disappears
- [ ] Using wrong tool → red flash, sparks
- [ ] Each bolt has a yellow countdown bar — bolt disappears when bar empties
- [ ] Tension meter fills as you fix bolts: "X / 15"
- [ ] Fixing 15 bolts → "GATE SECURED" success banner
- [ ] Timer reaching 0 → "TIME'S UP" fail banner

---

## Game 5: 🏹 Hunter — Red Light, Green Light Shoot

**File:** `hunter_calibrate.gd`  
**Inspiration:** Squid Game — Red Light, Green Light + Arcade Shooter  
**Timer:** 45 seconds | **Score:** ×6 per second remaining | **Lives:** 3 | **Hits needed:** 5

### How It Works
- A deer moves left ↔ right across a forest scene
- Game alternates between **HUNT** (green) and **FREEZE** (red):
  - 🟢 **HUNT** — move crosshair freely, **click to shoot** arrows at the deer
  - 🔴 **FREEZE** — do NOT move the mouse at all! Any movement = **"SPOTTED!"** and you lose a life
- Crosshair shows green during HUNT, red during FREEZE
- Hit the deer 5 times to complete the hunt
- Deer gets faster after each hit
- Phase timer bar shows how long until the next switch

### Testing Checklist
- [ ] Forest background with trees and floating leaves is visible
- [ ] Deer moves left and right with animated legs
- [ ] "🟢 HUNT!" label — crosshair is green, moving mouse is safe
- [ ] Clicking near the deer → arrow trail flies, "🎯 HIT!" text appears
- [ ] "🔴 FREEZE!" label — crosshair turns red
- [ ] Moving mouse during FREEZE → red flash, "👁 SPOTTED!" text, life lost
- [ ] During FREEZE the deer's eyes glow red
- [ ] Hit counter shows filled circles (5 needed)
- [ ] Life counter shows hearts (♥♥♥)
- [ ] Hitting deer 5 times → "TARGET DOWN" success banner
- [ ] Losing all 3 lives → "YOU WERE SPOTTED" fail banner
- [ ] Timer reaching 0 → "TIME'S UP" fail banner

---

## Integration Guide

```gdscript
# Attach any script to a Control node, then connect signals:
$GameUI.task_complete.connect(_on_task_complete)
$GameUI.task_failed.connect(_on_task_failed)
$GameUI.show()

func _on_task_complete(score: int):
    print("Won! Score: ", score)

func _on_task_failed():
    print("Failed!")
```

## Visual Design System

| Element | Color |
|---|---|
| Background | Dark: `rgba(10, 8, 15, 0.97)` |
| Electrician accent | Gold `#FFD700` |
| Alchemist accent | Purple `#B333FF` |
| Jammer accent | Cyan `#33BFFF` |
| Mechanic accent | Amber `#D97718` |
| Hunter accent | Forest green `#339933` |
| Success | Green `#33FF66` |
| Failure | Red `#FF3333` |

---

*Hunger Games — Level 2 Mini-Games • Squid Game / Among Us Edition*  
*March 2026*
