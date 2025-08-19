# Stacks Delegation Hub & Node Protection System

A comprehensive smart contract for the Stacks blockchain that combines optimized delegation pool management with node slashing protection insurance.

## Overview

This contract provides two core services:
1. **Delegation Hub**: Automated delegation pool optimization across multiple Stacks validators
2. **Node Protection**: Insurance coverage against validator slashing and downtime events

## Key Features

### 🎯 Delegation Management
- **Auto-Rebalancing**: Automatically distributes funds across validators based on yield rates and risk scores
- **Batch Operations**: Process multiple delegation claims in a single transaction for gas efficiency
- **Real-time Yield Tracking**: Monitor estimated returns across all validator pools
- **Optimal Allocation**: Dynamic rebalancing based on performance metrics

### 🛡️ Protection Insurance
- **Slashing Coverage**: Protect delegated funds against validator slashing events
- **Risk-Based Pricing**: Insurance premiums calculated based on validator risk scores
- **Claim Processing**: Streamlined claim submission and approval workflow
- **Coverage Verification**: Ensure sufficient insurance pool funds before accepting claims

### ⚡ Technical Features
- **Gas Optimization**: Batch processing reduces transaction costs by up to 70%
- **Security Ratings**: Each validator has a dynamic risk score (18%-40% range)
- **Emergency Controls**: Admin functions for contract pause and parameter updates
- **Comprehensive Logging**: Full audit trail for all operations

## Supported Validators

The contract currently supports 10 major Stacks validators:
- Friedger Hub (20% risk score)
- PlanBetter Hub (25% risk score)
- Xverse Hub (18% risk score)
- Boom Hub (30% risk score)
- Pool Together Hub (22% risk score)
- Kiln Hub (35% risk score)
- RockX Hub (28% risk score)
- Figment Hub (30% risk score)
- Chorus Hub (32% risk score)
- Everstake Hub (40% risk score)

## Core Functions

### Delegation Operations
```clarity
;; Deposit STX for delegation
(deposit-for-delegation amount)

;; Withdraw delegated STX
(withdraw-delegation amount)

;; Claim yields from multiple validators
(claim-delegation-yields target-nodes)

;; Trigger automatic rebalancing
(auto-rebalance-nodes)
```

### Protection Operations
```clarity
;; Stake STX for insurance coverage
(stake-for-protection amount)

;; Withdraw insurance stake
(unstake-protection amount)

;; Submit protection claim
(submit-protection-request amount category node proof-data)

;; Process claim (admin only)
(process-protection-request request-id approved)
```

### Read-Only Functions
```clarity
;; Get total funds under management
(get-total-funds-locked)

;; Check user's delegation shares
(get-participant-delegation-shares user)

;; Get estimated yield for user
(get-participant-estimated-yield user)

;; View validator performance data
(get-node-distribution node-id)
```

## How It Works

### 1. Delegation Flow
1. Users deposit STX via `deposit-for-delegation`
2. Contract automatically distributes funds across validators based on:
   - Historical yield rates
   - Risk scores
   - Current allocations
3. Users can claim yields in batches for gas efficiency
4. Withdrawals are processed instantly

### 2. Protection Flow
1. Users stake STX in the insurance pool via `stake-for-protection`
2. Premium costs are calculated based on validator risk scores
3. Users submit claims with evidence of slashing/downtime events
4. Admin reviews and processes claims within 24-hour window
5. Approved claims are paid from the insurance pool

### 3. Risk Management
- **Dynamic Risk Scoring**: Validator risk scores updated based on historical performance
- **Allocation Limits**: Maximum exposure limits per validator
- **Insurance Pool Monitoring**: Ensures adequate coverage before accepting new stakes
- **Timeout Protection**: Claims must be processed within 144 blocks (~24 hours)

## Fee Structure

- **Service Fee**: 0.25% on delegation operations
- **Insurance Premium**: Variable based on validator risk score (1.8% - 4.0%)
- **Gas Optimization**: Batch operations reduce individual transaction costs

## Security Features

- **Admin Controls**: Multi-signature admin functions for parameter updates
- **Emergency Halt**: Circuit breaker for emergency situations
- **Input Validation**: Comprehensive checks on all user inputs
- **Reentrancy Protection**: Safe transfer patterns throughout

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Access Denied |
| u101 | Insufficient Balance |
| u102 | Invalid Input |
| u103 | Hub Not Found |
| u104 | Request Not Found |
| u105 | Request Already Processed |
| u106 | Insufficient Coverage |
| u107 | Node Not Supported |
| u108 | Batch Size Exceeded |
| u109 | Request Timeout |
| u110 | Invalid Node |

## Usage Examples

### Basic Delegation
```clarity
;; Deposit 1000 STX for delegation
(contract-call? .delegation-hub deposit-for-delegation u1000000)

;; Check estimated yields
(contract-call? .delegation-hub get-participant-estimated-yield 'SP123...)

;; Claim yields from top 3 validators
(contract-call? .delegation-hub claim-delegation-yields 
  (list "friedger-hub" "xverse-hub" "planbetter-hub"))
```

### Insurance Protection
```clarity
;; Stake 500 STX for insurance
(contract-call? .delegation-hub stake-for-protection u500000)

;; Submit slashing claim
(contract-call? .delegation-hub submit-protection-request 
  u100000 "slashing" "boom-hub" 0x1234...)
```

