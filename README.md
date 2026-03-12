## Overview

This smart contract system enables households to participate in energy-saving challenges, earn tokens for reducing consumption, and compete on leaderboards. Users track their energy usage, set conservation goals, and receive cryptocurrency rewards based on their performance.

## Core Features

### Challenge Management
- Create time-bound energy conservation challenges with specific targets
- Set baseline consumption levels and reduction goals
- Define reward pools for successful participants
- Track active and completed challenges

### Energy Tracking
- Log daily energy consumption readings
- Calculate reduction percentages against baselines
- Verify user-submitted energy data
- Maintain historical consumption records

### Token Rewards System
- Distribute tokens based on energy saved
- Scale rewards by achievement percentage
- Accumulate points for leaderboard rankings
- Claim earned tokens after challenge completion

### Competitive Leaderboards
- Rank participants by total energy saved
- Display top performers in each challenge
- Award bonus tokens for top positions
- Reset rankings per challenge period

## Data Structures

- **Challenges**: Duration, targets, reward pools, participant counts
- **User Profiles**: Baseline usage, current readings, total savings, token balance
- **Submissions**: Timestamp, consumption amount, verification status
- **Leaderboard**: Rankings, scores, achievement levels

## Key Functions

- `create-challenge`: Launch new conservation challenges
- `join-challenge`: Enroll in active challenges
- `submit-reading`: Report energy consumption data
- `calculate-savings`: Compute reduction percentages
- `distribute-rewards`: Allocate tokens to achievers
- `claim-tokens`: Withdraw earned rewards
- `get-rankings`: View leaderboard positions

## Use Cases

1. **Residential Communities**: Neighborhoods compete to reduce overall consumption
2. **Corporate Sustainability**: Companies track office energy efficiency
3. **Educational Institutions**: Schools teach conservation through gamification
4. **Utility Programs**: Energy providers incentivize off-peak usage

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy to testnet
clarinet deploy
```

## Technical Details

- Written in Clarity smart contract language
- Deployed on Stacks blockchain
- No external contract dependencies
- Pure on-chain logic and storage

## Security Considerations

- Admins verified before challenge creation
- Reading submissions include timestamp validation
- Token claims restricted to earned amounts
- Challenge parameters locked after creation
