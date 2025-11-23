# PayRep

An on-chain reputation scoring protocol for payment processing addresses on the Stacks blockchain. PayRep leverages oracle data to assess and mint reputation scores that reflect the reliability and trustworthiness of payment processors.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

PayRep creates a transparent, immutable reputation system for payment processors operating on the Stacks blockchain. The protocol collects transaction data from authorized oracles, calculates reputation scores based on success rates and dispute history, and mints SIP-009 compliant NFT badges for qualified processors.

### How It Works

1. Payment processors register with the protocol
2. Authorized oracles submit transaction performance data
3. The contract calculates reputation scores based on success rates and disputes
4. Processors meeting minimum thresholds can mint NFT reputation badges
5. Badges are tiered (Bronze, Silver, Gold, Platinum) based on score

## Features

### Core Functionality

- **Processor Registration**: Payment processors can register their addresses to begin building reputation
- **Oracle Data Submission**: Authorized oracles submit transaction data including successes, failures, and disputes
- **Dynamic Score Calculation**: Reputation scores calculated from success rates with dispute penalties
- **NFT Badge Minting**: SIP-009 compliant NFT badges for processors meeting score thresholds
- **Tiered Reputation System**: Five tiers from Unranked to Platinum based on performance

### Reputation Tiers

| Tier | Minimum Score |
|------|---------------|
| Platinum | 95+ |
| Gold | 85-94 |
| Silver | 70-84 |
| Bronze | 50-69 |
| Unranked | 0-49 |

### Score Calculation

The reputation score is calculated using the following formula:

```
Base Score = (Successful Transactions / Total Transactions) * 100
Dispute Penalty = min(Disputes * 2, 20)
Final Score = max(Base Score - Dispute Penalty, 0)
```

## Technical Specifications

| Property | Value |
|----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Contract Version | 1.0.0 |
| NFT Standard | SIP-009 |
| Score Range | 0-100 |
| Max Dispute Penalty | 20 points |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not the contract owner |
| u101 | ERR-NOT-ORACLE | Caller is not an authorized oracle |
| u102 | ERR-ALREADY-REGISTERED | Processor already registered or has badge |
| u103 | ERR-NOT-REGISTERED | Processor not found in registry |
| u104 | ERR-INVALID-SCORE | Invalid score or data submitted |
| u105 | ERR-BADGE-NOT-FOUND | Badge ID does not exist |
| u106 | ERR-SCORE-TOO-LOW | Score below minimum for badge minting |

### Data Structures

**Processor Data**
- `registered-at`: Block height at registration
- `total-transactions`: Cumulative transaction count
- `successful-transactions`: Number of successful transactions
- `failed-transactions`: Number of failed transactions
- `dispute-count`: Number of disputes filed
- `current-score`: Calculated reputation score
- `last-updated`: Block height of last update
- `badge-id`: Optional NFT badge identifier

**Badge Metadata**
- `processor`: Principal of badge owner
- `tier`: Reputation tier at mint time
- `minted-at`: Block height when minted
- `score-at-mint`: Score when badge was minted

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- Node.js v16 or higher (for testing)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-username/PayRep.git
cd PayRep
```

2. Install dependencies:

```bash
cd PayRep_contract
npm install
```

3. Verify the installation:

```bash
clarinet check
```

### Running Tests

```bash
clarinet test
```

Or using Vitest:

```bash
npm test
```

## Usage

### Registering as a Payment Processor

```clarity
(contract-call? .PayRep register-processor)
```

### Oracle Setup (Contract Owner Only)

Add an authorized oracle:

```clarity
(contract-call? .PayRep add-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Remove an oracle:

```clarity
(contract-call? .PayRep remove-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Submitting Processor Data (Oracle Only)

```clarity
(contract-call? .PayRep submit-processor-data
    'SP3FGQ8Z7JY9BWYZ5WM53E0M9NK7WHJF0691NZ159  ;; processor address
    u100    ;; total transactions
    u95     ;; successful transactions
    u5      ;; failed transactions
    u1      ;; disputes
)
```

### Minting a Reputation Badge

Processors with scores meeting the minimum threshold (default: 50) can mint:

```clarity
(contract-call? .PayRep mint-reputation-badge)
```

### Upgrading Badge Tier

When a processor's score improves, they can upgrade their badge tier:

```clarity
(contract-call? .PayRep upgrade-badge-tier)
```

### Querying Processor Data

Get full processor data:

```clarity
(contract-call? .PayRep get-processor-data 'SP3FGQ8Z7JY9BWYZ5WM53E0M9NK7WHJF0691NZ159)
```

Get processor score:

```clarity
(contract-call? .PayRep get-processor-score 'SP3FGQ8Z7JY9BWYZ5WM53E0M9NK7WHJF0691NZ159)
```

Get processor tier:

```clarity
(contract-call? .PayRep get-processor-tier 'SP3FGQ8Z7JY9BWYZ5WM53E0M9NK7WHJF0691NZ159)
```

Check if registered:

```clarity
(contract-call? .PayRep is-processor-registered 'SP3FGQ8Z7JY9BWYZ5WM53E0M9NK7WHJF0691NZ159)
```

## Contract Functions

### Public Functions

#### Owner Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `add-oracle` | `(oracle principal)` | Authorize a new oracle to submit data |
| `remove-oracle` | `(oracle principal)` | Remove oracle authorization |
| `set-min-badge-score` | `(new-min uint)` | Set minimum score for badge minting (max 100) |

#### Processor Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-processor` | None | Register calling address as payment processor |
| `mint-reputation-badge` | None | Mint NFT badge if score meets threshold |
| `upgrade-badge-tier` | None | Update badge tier based on current score |

#### Oracle Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `submit-processor-data` | `(processor principal, transactions uint, successes uint, failures uint, disputes uint)` | Submit transaction performance data |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-processor-data` | `(processor principal)` | `(optional {...})` | Full processor data record |
| `get-processor-score` | `(processor principal)` | `(optional uint)` | Current reputation score |
| `get-processor-tier` | `(processor principal)` | `(optional string)` | Current tier name |
| `get-badge-metadata` | `(badge-id uint)` | `(optional {...})` | Badge details |
| `get-badge-owner` | `(badge-id uint)` | `(optional principal)` | NFT owner address |
| `is-oracle` | `(account principal)` | `bool` | Check oracle authorization |
| `is-processor-registered` | `(processor principal)` | `bool` | Check registration status |
| `get-total-badges` | None | `uint` | Total badges minted |
| `get-min-badge-score` | None | `uint` | Current minimum score for badges |

## Deployment

### Local Development

1. Start a local Clarinet console:

```bash
cd PayRep_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your testnet settings in `settings/Devnet.toml`

2. Generate deployment plan:

```bash
clarinet deployments generate --testnet
```

3. Apply deployment:

```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Generate and review deployment plan:

```bash
clarinet deployments generate --mainnet
```

4. Apply deployment (requires signing):

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Add initial authorized oracles:

```clarity
(contract-call? .PayRep add-oracle 'SP...)
```

2. Optionally adjust minimum badge score:

```clarity
(contract-call? .PayRep set-min-badge-score u60)
```

## Security Notes

### Access Control

- **Contract Owner**: Only the deploying address can add/remove oracles and adjust parameters
- **Oracle Authorization**: Only authorized oracles can submit processor data
- **Self-Registration**: Processors can only register their own addresses

### Data Integrity

- Transaction data must be consistent: `transactions = successes + failures`
- Score validation ensures values stay within 0-100 range
- Oracle submissions are recorded with block height for auditability

### Considerations

1. **Oracle Trust**: The system relies on honest oracle data. Implement multi-oracle consensus for production use.

2. **Score Manipulation**: Monitor for patterns that might indicate gaming of the reputation system.

3. **Badge Uniqueness**: Each processor can only mint one badge. The badge remains even if score drops below threshold.

4. **Immutable History**: All oracle submissions are permanently recorded with block height timestamps.

5. **No Badge Burns**: The current implementation does not include badge burning functionality. Once minted, badges persist.

### Best Practices

- Use multiple oracles with consensus mechanisms for critical deployments
- Regularly audit oracle submissions for anomalies
- Consider implementing time-weighted scoring for long-term reliability assessment
- Monitor for Sybil attacks where entities create multiple processor addresses

### Audit Status

This contract should undergo a professional security audit before mainnet deployment with significant value at stake.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

---

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Support

For questions and support, please open an issue in the GitHub repository.
