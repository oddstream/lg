Let’s break down the math of your scoring formula:

$$\text{Total Score} = H \times D$$

Where $H$ is the sum of your formed poker hands (each hand's card sum $\times$ Poker Squares multiplier) and $D$ is the cumulative sum of your discarded card values.

### 1. The Core Trade-off: $H$ vs. $D$

Because the total score is a product of two independent pools ($H$ and $D$), every card you draw acts as either an **additive boost to your base hand value** ($H$) or an **additive boost to your global multiplier** ($D$).

By taking partial derivatives (or just looking at the percentage change), adding a card of value $v$ to your discards increases your total score by:

$$\frac{\Delta \text{Score}}{\text{Score}} = \frac{v}{D}$$

Adding that same card into a poker hand with multiplier $M$ increases your total score by:

$$\frac{\Delta \text{Score}}{\text{Score}} = \frac{v \times M}{H}$$

**The Golden Equilibrium:** A card is worth more in your *discard pile* than in your *hand* whenever:

$$\frac{1}{D} > \frac{M}{H} \iff \frac{H}{D} > M$$

That is a remarkably clean rule of thumb. Notice that the card's own value $v$ cancels out when comparing putting it in a *single* existing hand versus discarding it—what matters is your current **Hand-to-Discard ratio** ($H/D$) relative to the hand's multiplier ($M$).

### 2. Why Your Design Actually *Kills* the "Hoard High, Dump Low" Bug (And Creates a New One)

In a **mid-to-late game state** where you already have a strong hand:

- Suppose you have a **Straight** ($10+J+Q+K+A = 51$ points $\times 15 = 765$) and a **One Pair** of $2$s ($4 \times 2 = 8$).
  - Total $H = 773$.
- Suppose you've discarded 5 low cards totaling $D = 20$.
  - Your current ratio is $\frac{H}{D} = \frac{773}{20} = 38.65$.

Now compare what happens if you draw an **Ace** ($v = 11$):

- **Keep it in a Pair** ($M = 2$): You add $11 \times 2 = 22$ to $H$ (new $H = 795$). Total score: $795 \times 20 = \mathbf{15,900}$.
- **Discard it** ($D$ increases by $11$): New $D = 31$. Total score: $773 \times 31 = \mathbf{23,963}$.

Burning the Ace beats keeping it in a pair by **+8,063 points** (+50% score!). Because $38.65$ is vastly higher than $M=2$ (or even $M=15$ for a Straight), **the game flips into a "Build One Monster Hand, Burn Everything High" meta** once your base hand is established.

#### Where the "Nobody Wants the Twos" Paradox Shows Up

Even though discarding high cards is mathematically optimal late in the round, you still **can't knock** until your deadwood sum is $\le 10$. This creates a brilliant three-way tension:

1. **High cards in a big hand** ($M \ge 20$): Keep them.
2. **High cards in a small hand or deadwood** ($M \le 15$): Burn them for $D$ (to pump the multiplier).
3. **Low cards (2s, 3s)**: You only want them in your deadwood so you can legally knock when $H \times D$ peaks.

### 3. Two Balance Pressure Points to Watch

- **Early-Game Snowball vs. Stall:**

  When $D$ is small (say, turns 1–3, $D \approx 5\text{–}10$), the marginal value of discarding a single face card ($10$) is massive—it can literally double or triple your total score. This makes **drawing from the discard pile** very punishing early on unless the card directly completes a high-tier hand ($M \ge 20$), because taking a discard costs you a free turn to raise $D$.

- **The AM-GM Peak (Optimal Round Length):**

  If a player has a fixed pool of card values in a round, $H \times D$ is maximized when the *relative* gains equalize ($\frac{H}{D} \approx M$). Because Poker Squares multipliers go up to $100$ (Royal Flush) and $75$ (Straight Flush), a player who hits a massive hand early is heavily incentivized **not to knock**—they want to drag the round out as long as possible to keep feeding high cards into $D$, while holding 2s/3s in deadwood as an "eject button" if Roboto starts threatening to knock.

If you ever want to test whether your multiplier curve is slightly too steep, one simple tweak is switching $D$ from a **pure multiplier** ($H \times D$) to a **dampened/additive-bonus multiplier** like $H \times (1 + \frac{D}{10})$, which preserves the incentive to burn high cards while keeping single-turn scores from exploding from 1,500 to 25,000 off one lucky face-card discard.