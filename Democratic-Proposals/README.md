# Democratic Policy Governance Platform

A decentralized smart contract system for creating, voting on, and simulating the impact of policy proposals on the Stacks blockchain.

## Overview

This smart contract provides a comprehensive framework for democratic policy governance, featuring stake-based voting, reputation tracking, and multi-dimensional impact analysis. The platform enables transparent and accountable decision-making through blockchain technology.

## Key Features

- **Stake-Based Voting**: Participants must stake tokens to create proposals and cast votes
- **Reputation System**: Track voting accuracy and reward consistent contributors
- **Multi-Dimensional Impact Analysis**: Evaluate policies across economic, social, and environmental dimensions
- **Policy Categories**: Organize proposals by category with customizable voting weights
- **Proposal Lifecycle Management**: Complete workflow from submission to implementation
- **Impact Simulations**: Create and store detailed policy impact projections

## Core Components

### Proposal Management

Proposals follow a structured lifecycle:

1. **Active**: Open for voting during the designated period
2. **Approved**: Passed by majority vote
3. **Declined**: Rejected by majority vote
4. **Implemented**: Successfully executed on-chain

### Voting Mechanism

- Voting power is calculated based on stake amount plus reputation multiplier
- One vote per participant per proposal
- Votes must be cast during the active voting period
- Stakes are held in the contract during the voting process

### Reputation System

Participant reputation is calculated based on:

- Total votes cast
- Prediction accuracy
- Historical participation

Reputation scores influence voting power, incentivizing quality participation.

## Default Policy Categories

The contract includes five pre-configured categories:

- **Economic**: Weight multiplier 100
- **Social**: Weight multiplier 80
- **Environmental**: Weight multiplier 90
- **Governance**: Weight multiplier 110
- **Infrastructure**: Weight multiplier 95

## Constants and Configuration

### Stake Requirements

- Minimum proposal stake: 1,000,000 microSTX

### Impact Score Bounds

- Minimum impact score: -1000
- Maximum impact score: 1000

### Status Codes

- Active: 1
- Approved: 2
- Declined: 3
- Implemented: 4

## Public Functions

### Initialization

**initialize-default-categories**

Sets up the default policy categories and their weight multipliers. Must be called by contract owner.

### Category Management

**register-new-category**

```clarity
(register-new-category (category-name (string-ascii 50)) (weight-multiplier uint))
```

Adds a new policy category with custom voting weight. Owner only.

### Proposal Operations

**submit-proposal**

```clarity
(submit-proposal 
  (proposal-title (string-ascii 100))
  (proposal-description (string-ascii 500))
  (category-name (string-ascii 50))
  (voting-duration-blocks uint)
  (stake-amount uint))
```

Creates a new policy proposal. Requires minimum stake.

**cast-vote**

```clarity
(cast-vote 
  (proposal-id uint) 
  (vote-decision bool) 
  (stake-amount uint))
```

Casts a vote on an active proposal. Requires stake.

**conclude-voting**

```clarity
(conclude-voting (proposal-id uint))
```

Closes voting and determines the outcome. Can be called after voting period ends.

**implement-proposal**

```clarity
(implement-proposal (proposal-id uint))
```

Executes an approved proposal, marking it as implemented.

### Impact Analysis

**create-impact-simulation**

```clarity
(create-impact-simulation
  (proposal-id uint)
  (simulation-parameters (string-ascii 200))
  (simulation-results (string-ascii 300))
  (economic-impact int)
  (social-impact int)
  (environmental-impact int))
```

Creates a simulation analyzing the multi-dimensional impact of a proposal.

### Reputation Management

**adjust-reputation**

```clarity
(adjust-reputation 
  (participant-address principal) 
  (was-prediction-accurate bool))
```

Updates participant reputation based on prediction accuracy.

### Emergency Controls

**toggle-contract-operations**

Pauses or resumes contract operations. Owner only.

## Read-Only Functions

### Data Retrieval

- `get-proposal-details`: Fetch complete proposal information
- `get-vote-record`: Retrieve specific vote details
- `get-simulation-details`: Access simulation data
- `get-participant-profile`: View participant statistics
- `get-total-proposals`: Get current proposal count
- `get-total-simulations`: Get current simulation count

### Validation and Status

- `is-voting-period-active`: Check if proposal is accepting votes
- `compute-voting-power`: Calculate voting power for a given stake
- `is-category-approved`: Verify category exists
- `is-impact-score-valid`: Validate impact score bounds
- `get-contract-status`: Check if contract is active

### Analytics

**get-proposal-statistics**

```clarity
(get-proposal-statistics (proposal-id uint))
```

Returns comprehensive voting statistics including total votes, approval percentage, status, and category.

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS (u100)`: Caller lacks required permissions
- `ERR-PROPOSAL-NOT-FOUND (u101)`: Invalid proposal ID
- `ERR-DUPLICATE-VOTE (u102)`: User has already voted
- `ERR-VOTING-PERIOD-ENDED (u103)`: Voting window closed
- `ERR-INSUFFICIENT-STAKE (u104)`: Stake below minimum requirement
- `ERR-SIMULATION-NOT-FOUND (u105)`: Invalid simulation ID
- `ERR-INVALID-INPUT (u106)`: Invalid parameter value
- `ERR-INVALID-CATEGORY (u107)`: Category not approved
- `ERR-IMPACT-SCORE-OUT-OF-BOUNDS (u108)`: Impact score outside valid range

## Usage Examples

### Creating a Proposal

```clarity
(contract-call? .governance-contract submit-proposal 
  "Universal Basic Income Pilot"
  "Implement a 6-month UBI pilot program for 1000 participants"
  "social"
  u1000
  u1000000)
```

### Voting on a Proposal

```clarity
(contract-call? .governance-contract cast-vote 
  u1 
  true 
  u500000)
```

### Creating an Impact Simulation

```clarity
(contract-call? .governance-contract create-impact-simulation
  u1
  "Monte Carlo simulation with 10000 iterations"
  "Projected GDP increase of 2.3% over 5 years"
  750
  600
  -200)
```

## Security Considerations

- All stake transfers are handled securely through the contract
- Duplicate voting is prevented through ledger checks
- Time-based voting windows prevent manipulation
- Owner-only functions protect critical operations
- Input validation on all public functions
- Emergency pause mechanism for incident response