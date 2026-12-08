# LÖVE Gin Rummy Poker

## What is this

An experimental combination of gin rummy and poker, with the mechanics of gin rummy, but scored by forming poker hands, not melds. It uses a poker card deck, where aces are high, rather than gin rummy, where aces are low. 

## How to play

This is a two-player game, where the computer ('bot') plays against you, a human ('ape'). Ape and bot take turns to play.

Each game is divided into a number of hands played with a regular pack of 52 cards, the hands continuing until the pack is exhausted, after which the winner of that round is declared. Currently, a game consists of seven rounds.

Each hand is played by either (a) selecting one or more of the cards in your hand, trying to form the best poker hand you can from these cards, and pressing 'Play', or (b) tapping the stock or discard pile to draw a card into you hand, and then tapping one card in your hand to send it to the discard pile. You cannot 'Play' and draw/discard at the same time.

Pressing 'Play' ends the hand, and the best selected poker hand from each player is presented and scored. The scored cards are discarded and replaced from the stock, and the next hand starts (unless the stock is emptied).

The 'Select' button is just a convenience, to select the best possible poker hand from your cards.

## This is a work-in progress

Currently, I'm just trying to make a vaguely amusing core game. When that's done, there is a lot of scope for going full-Balatro, with an inter-round shop selling jokers, vouchers, wildcards, &c.
