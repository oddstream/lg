You have hit a classic **dominant-strategy bug** in hybrid card games: when rank-ordering is monotonic (high always beats low) and the win/scoring condition rewards high cards without a matching cost, players collapse into a single "hoard high, dump low" heuristic instead of reading discards, building melds, or bluffing.

To break that strategy, you have to change **at least one of the three places** where card rank matters: **scoring/deadwood**, **hand/meld legality**, or **information/bidding incentives**.

## 1. Invert or asymmetrize scoring (the cleanest fix)

In Gin Rummy, deadwood penalizes high cards; in Poker, high ranks help combinations. If your game rewards high hands *and* lets players shed low cards for free, there is no tension.

- **Deadwood tax on high cards (Gin-style):** Any unmelded card left in hand—or used to pay a betting/draw cost—scores negatively by face value (A=1, K=10 or 13). Hoarding Kings and Aces becomes a liability if an opponent goes out or calls a showdown early.
- **Reverse or split pot weighting:** Award the main showdown pot to poker combinations, but award a **low-deadwood bonus** (or "undercut" multiplier) to whoever sheds the most points. Now holding a pair of Kings is only good if you can actually meld or protect them.
- **Ace/Low-card utility:** Make Aces or 2s **wildcards**, **meld extenders**, or **veto/discard-lock cards** so dumping low cards actively surrenders tactical control.

## 2. Tie rank value to *constraints*, not just raw size

If high cards are always strictly better in melds and showdowns, players won't risk breaking a high pair.

- **Meld caps or parity rules:** Require melds to stay under a point cap (e.g., max 24 points) or alternate high/low cards. High cards become harder to fit into valid sets/runs than mid-range connectors.
- **Hand-size / table-limit pressure:** Limit how many face cards can be **laid off** or **shown** in a single round, forcing players to carry dead high cards through multiple betting streets.
- **Suit/rank synergy over peak rank:** Give **suited connectors** or **three-of-a-kind low sets** a multiplier (e.g., 2-3-4 suited beats an unpaired high-card showdown) so mid/low cards create real ceilings.

## 3. Punish predictable discards (poker-side interaction)

In a Rummy-Poker hybrid, a player who always dumps 2s–6s broadcasts their hand and gives opponents cheap reads.

- **Discard-as-tell / claim mechanics:** When you discard a card, opponents can **challenge** or **buy** it into their meld/showdown pool—or your discard sets the **minimum/maximum rank** allowed on the next street. Dumping low cards constantly hands opponents free tempo or shape control.
- **Pot-odds / buy-in scaled by rank:** Make drawing from the discard pile or holding high cards in a showdown cost **chips/ante proportional to rank** (e.g., keeping face cards on the table costs extra per betting round).
- **Knock / "Gin" risk on high hands:** Allow a player to force a showdown when they suspect an opponent is sitting on heavy unmelded high cards; if the hoarder can't meld them, they take a massive penalty.

## 4. How to pick the right fix for your loop

| **If your win condition is...**                       | **Best first rule change**                              | **Side effect to watch**                              |
| ----------------------------------------------------- | ------------------------------------------------------- | ----------------------------------------------------- |
| **Poker showdown** (best 5-card / meld hand wins pot) | Deadwood penalty on unmelded high cards at showdown     | Can slow down play if players stall waiting for melds |
| **Rummy meld-out** (empty hand / low deadwood wins)   | Cap meld points or penalize unplayed high cards heavily | Might make low-card rush the new dominant strategy    |
| **Chip/betting attrition** (outlast opponents)        | Betting/upkeep cost tied to held high cards             | Can cause runaway snowballs if early leader gets rich |

### Quick playtest protocol

Change **one** lever at a time and run 20–30 hands with a "High-Hoarder bot" (always discards lowest, always keeps highest). A healthy fix should force that bot to either **lose on deadwood/upkeep** or **abandon its script** to take mid-range melds.