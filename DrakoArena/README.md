#  DrakoArena
*A mystical realm where brave adventurers battle dragons and earn legendary STX treasures*

##  Overview

DrakoArena is a gamified smart contract built on the Stacks blockchain that creates an engaging dragon-battling experience. Players can create quests, battle dragons with strategic approaches, and earn STX rewards based on their performance. The contract combines elements of strategy games, prediction markets, and treasure hunting in a fantasy-themed environment.

##  How It Works

### Core Gameplay Loop

1. **Quest Creation**: Quest givers forge new dragon quests with challenges and winning strategies
2. **Battle Participation**: Adventurers attempt to solve dragon challenges by submitting battle strategies
3. **Quest Resolution**: After the quest period expires, battles are judged and winners determined
4. **Treasure Claiming**: Victorious heroes claim their share of the treasure pool

### Game Mechanics

- **Tribute System**: Both quest creators and participants pay tribute in STX
- **Strategy Matching**: Victory is determined by matching the quest creator's predefined winning strategy
- **Treasure Distribution**: Winners split the accumulated treasure pool
- **Legend Tracking**: Player statistics and achievements are permanently recorded

##  Contract Features

###  Quest Management
- **forge-dragon-quest**: Create new dragon challenges with custom descriptions and solutions
- **complete-dragon-quest**: Mark quests as complete after the time period expires
- **resolve-dragon-quest**: Finalize quest resolution and enable treasure claiming

###  Battle System
- **attempt-dragon-battle**: Submit your strategy to battle a dragon
- **judge-battle-strategy**: Evaluate if a submitted strategy matches the winning solution
- **claim-treasure**: Collect rewards for victorious battles

### Player Statistics
- **Quests Attempted**: Total number of dragon battles participated in
- **Quests Conquered**: Number of successful victories
- **Total Treasures**: Cumulative STX rewards earned
- **Victory Streak**: Current consecutive wins
- **Legendary Streak**: Highest consecutive win streak achieved

###  Guild Master Controls
- **set-guild-tribute**: Adjust the tribute amount required for participation
- **emergency-complete-quest**: Administrative function to resolve stuck quests
- **withdraw-guild-treasury**: Extract accumulated fees from the contract

## 🔧 Technical Specifications

### Data Structures

#### Dragon Quests
```clarity
{
  dragon-challenge: (string-ascii 200),    // Quest description
  winning-strategy: (string-ascii 100),    // Correct solution
  quest-giver: principal,                  // Quest creator
  dawn-block: uint,                        // Quest start block
  dusk-block: uint,                        // Quest end block
  treasure-pool: uint,                     // Total STX rewards
  brave-adventurers: uint,                 // Number of participants
  victorious-heroes: uint,                 // Number of winners
  is-complete: bool,                       // Quest completion status
  is-resolved: bool                        // Final resolution status
}
```

#### Adventurer Strategies
```clarity
{
  battle-strategy: (string-ascii 100),     // Submitted solution
  attempted-at: uint,                      // Block height of attempt
  is-victorious: (optional bool),          // Victory status (judged later)
  treasure-claimed: bool                   // Reward claim status
}
```

#### Adventurer Legends
```clarity
{
  quests-attempted: uint,                  // Total quests participated
  quests-conquered: uint,                  // Total victories
  total-treasures: uint,                   // Total STX earned
  victory-streak: uint,                    // Current win streak
  legendary-streak: uint                   // Best win streak ever
}
```

### Constants and Error Codes

| Error Code | Description |
|------------|-------------|
| u100 | Master-only function called by non-master |
| u101 | Quest not found |
| u102 | Adventurer already battled this quest |
| u103 | Quest has expired |
| u104 | Insufficient gold/STX |
| u105 | Quest not complete |
| u106 | Invalid quest parameters |
| u107 | No treasure available to claim |
| u400 | Invalid dragon challenge |
| u401 | Invalid strategy |
| u402 | Invalid duration |
| u403 | Empty strategy submitted |
| u404 | Quest already resolved |
| u405 | Battle already judged |
| u406 | Invalid tribute amount |
| u407 | Insufficient guild treasury |

## 🚀 Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for tribute payments
- Access to Stacks blockchain (mainnet or testnet)

### Deployment
1. Deploy the contract to Stacks blockchain
2. The deployer becomes the Guild Master
3. Set initial tribute amount (default: 1 STX)

### Creating Your First Quest
```clarity
(contract-call? .drakoarena forge-dragon-quest 
  "A fierce red dragon guards the ancient treasure. What element defeats fire?"
  "water"
  u144) ;; 1 day duration (assuming 10min blocks)
```

### Battling a Dragon
```clarity
(contract-call? .drakoarena attempt-dragon-battle 
  u1        ;; quest-id
  "water")  ;; your strategy
```

### Claiming Victory
```clarity
;; After quest completion and judging
(contract-call? .drakoarena claim-treasure u1)
```

## 📖 Read-Only Functions

### Quest Information
- `get-dragon-quest(quest-id)`: Get complete quest details
- `get-quest-details(quest-id)`: Get public quest information
- `is-quest-active(quest-id)`: Check if quest is currently accepting battles

### Player Information
- `get-adventurer-strategy(quest-id, adventurer)`: Get player's strategy for a quest
- `get-adventurer-legend(adventurer)`: Get player's complete statistics
- `can-claim-treasure(quest-id, adventurer)`: Check if player can claim rewards

### Contract Status
- `get-current-quest-id()`: Get the most recent quest ID
- `get-guild-tribute()`: Get current tribute amount
- `get-guild-treasury()`: Get contract's STX balance

## 💡 Strategy Tips

### For Quest Creators
- Choose challenging but fair dragon scenarios
- Set reasonable quest durations (consider block times)
- Create diverse challenges to attract more participants
- Consider the tribute cost vs. potential participant interest

### For Adventurers
- Study quest descriptions carefully
- Consider multiple interpretations of challenges
- Track your performance to build legendary status
- Participate early in quests for better odds

### Economic Considerations
- Tribute acts as both entry fee and prize pool contribution
- Winners typically split 50% of the total treasure pool
- Building a win streak increases your legendary status
- Guild Master can adjust tribute amounts based on participation

## 🔐 Security Features

- **Immutable Quest Data**: Once created, quest parameters cannot be changed
- **Time-locked Battles**: Strategies can only be submitted during active quest periods
- **Single Participation**: Each adventurer can only submit one strategy per quest
- **Deterministic Judging**: Victory is based on exact string matching
- **Controlled Treasury**: Only Guild Master can withdraw accumulated fees
