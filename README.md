# LÖVE Gin Rummy Poker

*(aka nobody wants the twos)*

## What is this

An experimental combination of [gin rummy](https://en.wikipedia.org/wiki/Gin_rummy) and [poker](https://en.wikipedia.org/wiki/Poker), with the mechanics of gin rummy, but scored by forming poker hands, not melds.

## How to play

This is a two-player game, where the computer ('Roboto') plays against you, a human. Roboto and human take turns to play.

Each game is divided into a number of rounds played with a regular pack of 52 cards, each round continuing until the pack is exhausted or one player 'knocks', after which the winner of that round is declared. You can only knock when the sum of the ordinals on the 'deadwood' cards is less than or equal to 10.

Play consists of first choosing a stock or discard card to add to your hand, after which your hand is auto-sorted into the best poker hands. Then you discard a card from your hand. Then, the other player takes a turn. The bot and human take turns to play first.

After a while, you get the chance to take back a card that has previously been discarded, at the cost of not getting a discard bonus for that card.

Is it a game of skill? Yes, you can play badly/randomly and the bot will beat you, by a lot.

## Scoring

The game uses a poker card deck, where aces are high, rather than gin rummy, where aces are low. 

In gin rummy the melds that are formed from your cards are not scored; instead, scoring is based on the deadwood cards the player has left after the melds are formed. By contrast, this game scores the poker hands that are formed in your cards, and only uses the deadwood cards as a signal for stopping each round.

The poker hands are scoring by adding up the score of each card (2 to 10 score their pip value, face cards score 10, and ace scores 11) and then multiplying that sum by a number based on the odds of having formed that hand:

|Hand|Multiplier|
|---|---|
|Royal Flush|100|
|Straight Flush|75|
|Four of a Kind|50|
|Full House|25|
|Flush|20|
|Straight|15|
|Three of a Kind|10|
|Two Pair|5|
|One Pair|2|

The multipliers are taken from the American point system for the game of [Poker Squares](https://en.wikipedia.org/wiki/Poker_squares).

A single 'High Card' is not scored, because the deadwood is made of single cards. 

This system generates scores much larger than those in gin rummy, diminishing the effect of deadwood cards, which is partly why this game currently disregards them. I don't see that tactical play would be affected by subtracting deadwood from the hand scores.

On it's own, the game has a dominant-strategy bug: because rank-ordering is monotonic (high always beats low) and the win/scoring condition rewards high cards without a matching cost, players collapse into a single "hoard high, dump low" tactic. To thwart this, score of each discarded card is added up, and multiplied with the poker hand score. This rewards discarding higher ranked cards.

Playing tips - in general, don't knock if your hand's score is below 1000, and knock if it's above 2000. You would normally discard deadwood cards, but you can do better by discarding a low-ranking card from the formed poker hands. You don't *have* to knock if you get a gin hand (*i.e.* a hand with no deadwood). Watch the way the bot draws and discards cards to get a feel for it's hand.

## How to run

On Linux, Windows and Mac, [download the latest version of LÖVE from the LÖVE website, and install it.](http://love2d.org/#download). Follow the getting started instructions.

Then, download the `lgrp.love` file from this repo, save it to a suitable folder and run `love lgrp.love` from your shell.

On Android, sideload the LOVE runtime from [here](https://l-ve-for-android.en.uptodown.com/android). Then, download the `lgrp.love` file from this repo, save it to a suitable folder and tap it from your launcher.

## Deliberate minimalism

A lot a features have been tried and discarded, in order to keep the game (and player) focused. Weniger aber besser, as [Dieter Rams](https://en.wikipedia.org/wiki/Dieter_Rams) taught us. Design is all about saying "no", as Steve Jobs preached. Just because a feature *can* be implemented, does not mean it *should* be.

## Acknowledgements

Sounds by [kenney.nl](https://www.kenney.nl/assets) and Victor Vashenko.


## This is a work-in progress

I'm just trying to make a simple and vaguely amusing core game. When that's done, there is a lot of scope for going full-Balatro, with an inter- and intra-round shops selling discarded cards, jokers, vouchers, wildcards, &c.

A significant flaw at the moment is that the poker-scorer uses a greedy algorithm, in that it repeatedly finds the highest scoring poker hand in the whole hand, then finds the highest scoring poker hand in the leftover cards, and so on until there are no more poker hands.

This is a classic greedy failure; for example the first poker hand found might steal cards from subsequent poker hands that, when added up, score higher.

I need to do some bitmask dynamic programming to find the mathematically optimal partition into disjoint poker hands without greedy traps, as the grown-ups might say.

