# LÖVE Gin Rummy Poker

## What is this

An experimental combination of gin rummy and poker, with the mechanics of gin rummy, but scored by forming poker hands, not melds. It uses a poker card deck, where aces are high, rather than gin rummy, where aces are low. 

## How to play

This is a two-player game, where the computer ('bot') plays against you, a human ('ape'). Ape and bot take turns to play.

Each game is divided into a number of rounds played with a regular pack of 52 cards, each round continuing until the pack is exhausted or one player 'knocks', after which the winner of that round is declared. You can only knock when the sum of the ordinals on the deadwood cards is less than or equal to 10.

Play consists of first choosing a stock or discard card to add to your hand, after which your hand is auto-sorted into the best poker hands. Then you discard a card from your hand. Then, the other player takes a turn. Players take turns to play first.

## This is a work-in progress

Currently, I'm just trying to make a vaguely amusing core game. When that's done, there is a lot of scope for going full-Balatro, with an inter-round shop selling jokers, vouchers, wildcards, &c.
