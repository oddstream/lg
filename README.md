# LÖVE Gin Rummy Poker

## What is this

An experimental combination of gin rummy and poker, with the mechanics of gin rummy, but scored by forming poker hands, not melds. It uses a poker card deck, where aces are high, rather than gin rummy, where aces are low. 

## How to play

This is a two-player game, where the computer ('bot') plays against you, a human ('ape'). Ape and bot take turns to play.

Each game is divided into a number of rounds played with a regular pack of 52 cards, each round continuing until the pack is exhausted or one player 'knocks', after which the winner of that round is declared. You can only knock when the sum of the ordinals on the deadwood cards is less than or equal to 10.

Play consists of first choosing a stock or discard card to add to your hand, after which your hand is auto-sorted into the best poker hands. Then you discard a card from your hand. Then, the other player takes a turn. Players take turns to play first.

## Scoring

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

A single 'High Card' is not scored, because the deadwood is made of single cards. 

The multipliers are taken from the American point system for the game of [Poker Squares](https://en.wikipedia.org/wiki/Poker_squares).

This system generates scores much larger than those in gin rummy, diminishing the scores of deadwood cards, which is partly why this game currently disregards them.


## This is a work-in progress

I'm just trying to make a vaguely amusing core game. When that's done, there is a lot of scope for going full-Balatro, with an inter-round shop selling jokers, vouchers, wildcards, &c.
