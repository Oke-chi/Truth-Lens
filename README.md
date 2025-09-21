# Truth Lens Smart Contract

An AI-powered, decentralized fact-checking platform built on the Stacks blockchain using Clarity smart contracts. Truth Lens combines artificial intelligence confidence scoring with community consensus mechanisms and reputation-based voting to create a trustworthy fact-checking ecosystem.

## Overview

Truth Lens enables users to submit claims for fact-checking, vote on the veracity of claims, and build reputation scores based on their accuracy and participation. The system uses weighted voting where users with higher reputation scores have more influence on the final consensus.

## Features

### 🔍 **AI-Powered Fact-Checking**
- Submit claims with AI confidence scores (0-100)
- Content hash storage for immutable claim tracking
- Integration-ready for external AI fact-checking services

### 🏆 **Reputation System**
- Dynamic reputation scoring based on accuracy and participation
- Starting reputation of 50 points for new users
- Reputation increases for verified claims and accurate voting
- Minimum reputation requirements for participation

### 🗳️ **Consensus Mechanisms**
- Weighted voting based on user reputation
- Dual threshold system: minimum votes AND reputation weight
- Automatic claim resolution when consensus is reached
- Prevention of duplicate voting

### 📊 **Comprehensive Analytics**
- User statistics tracking (votes cast, accuracy rate, claims submitted)
- Claim status monitoring (pending, verified, false, disputed)
- Reputation weight calculations for transparent consensus

## Contract Architecture

### Data Structures

#### User Reputation
```clarity
user-reputation: principal → uint
```
Stores reputation scores for each user (minimum 10 required to participate).

#### Claims
```clarity
claims: uint → {
    content-hash: (buff 32),
    submitter: principal,
    ai-confidence: uint,
    status: (string-ascii 20),
    total-votes: uint,
    true-votes: uint,
    false-votes: uint,
    total-reputation-weight: uint,
    true-reputation-weight: uint,
    false-reputation-weight: uint,
    created-at: uint,
    resolved-at: (optional uint)
}
```

#### Votes
```clarity
votes: {claim-id: uint, voter: principal} → {
    vote: bool,
    reputation-weight: uint,
    timestamp: uint
}
```

#### User Statistics
```clarity
user-stats: principal → {
    total-votes: uint,
    correct-votes: uint,
    claims-submitted: uint,
    verified-claims: uint
}
```

## Key Functions

### Public Functions

#### `initialize-reputation()`
- **Purpose**: Initialize a new user with starting reputation (50 points)
- **Requirements**: Can only be called once per user
- **Returns**: `(ok uint)` with starting reputation

#### `submit-claim(content-hash, ai-confidence)`
- **Purpose**: Submit a new claim for fact-checking
- **Parameters**:
  - `content-hash`: 32-byte hash of the claim content
  - `ai-confidence`: AI confidence score (0-100)
- **Requirements**: Minimum 10 reputation points
- **Returns**: `(ok uint)` with new claim ID

#### `vote-on-claim(claim-id, vote)`
- **Purpose**: Cast a weighted vote on a pending claim
- **Parameters**:
  - `claim-id`: ID of the claim to vote on
  - `vote`: `true` if claim is accurate, `false` if inaccurate
- **Requirements**: 
  - Minimum 10 reputation points
  - Claim must be in "pending" status
  - User cannot vote twice on same claim
- **Returns**: `(ok bool)`

### Read-Only Functions

#### `get-user-reputation(user)`
Returns the reputation score for a given user.

#### `get-claim(claim-id)`
Returns complete claim data including voting statistics.

#### `get-user-vote(claim-id, user)`
Returns a user's vote on a specific claim.

#### `get-user-stats(user)`
Returns comprehensive statistics for a user.

#### `check-consensus-requirements(claim-id)`
Checks if a claim meets consensus thresholds.

## Consensus Mechanism

### Thresholds
- **Minimum Votes**: 5 votes required
- **Minimum Reputation Weight**: 100 total reputation points
- **Both thresholds must be met** for automatic resolution

### Resolution Process
1. Check if consensus thresholds are met
2. Compare reputation-weighted votes (true vs false)
3. Set claim status to "verified" or "false" based on majority
4. Update voter reputations based on accuracy
5. Reward claim submitter if verified

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) for local development
- Stacks wallet for mainnet/testnet deployment
- Node.js and npm for testing

### Installation

1. **Clone the repository**
```bash
git clone <repository-url>
cd truth-lens
```

2. **Initialize Clarinet project** (if not already done)
```bash
clarinet new truth-lens
cd truth-lens
```

3. **Add the contract**
```bash
# Copy the Truth-Lens.clar file to contracts/
cp Truth-Lens.clar contracts/
```

4. **Check contract syntax**
```bash
clarinet check
```

5. **Run tests**
```bash
npm install
npm test
```

### Local Development

1. **Start Clarinet console**
```bash
clarinet console
```

2. **Deploy contract**
```clarity
::deploy_contract contracts/Truth-Lens.clar
```

3. **Initialize your reputation**
```clarity
(contract-call? .Truth-Lens initialize-reputation)
```

4. **Submit a test claim**
```clarity
(contract-call? .Truth-Lens submit-claim 0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef u75)
```

## Usage Examples

### Initialize User
```clarity
;; Initialize reputation for new user
(contract-call? .Truth-Lens initialize-reputation)
```

### Submit Claim
```clarity
;; Submit a fact-checking claim with 85% AI confidence
(contract-call? .Truth-Lens submit-claim 
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890 
  u85)
```

### Vote on Claim
```clarity
;; Vote TRUE on claim ID 1
(contract-call? .Truth-Lens vote-on-claim u1 true)

;; Vote FALSE on claim ID 1
(contract-call? .Truth-Lens vote-on-claim u1 false)
```

### Check User Reputation
```clarity
;; Get reputation for specific user
(contract-call? .Truth-Lens get-user-reputation 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-OWNER-ONLY` | Function restricted to contract owner |
| u101 | `ERR-NOT-FOUND` | Claim or user not found |
| u102 | `ERR-ALREADY-VERIFIED` | Claim already resolved |
| u103 | `ERR-INSUFFICIENT-REPUTATION` | User lacks minimum reputation |
| u104 | `ERR-INVALID-VOTE` | Invalid vote value |
| u105 | `ERR-ALREADY-VOTED` | User already voted on this claim |
| u106 | `ERR-CLAIM-NOT-ACTIVE` | Claim not in pending status |
| u107 | | User already initialized |
| u108 | | AI confidence score exceeds 100 |

## Security Features

- **Reputation Gating**: Minimum reputation requirements prevent spam
- **Single Vote Policy**: Users cannot vote multiple times on same claim
- **Owner Controls**: Emergency reputation adjustment capabilities
- **Immutable Claims**: Content hashes ensure claim integrity
- **Weighted Consensus**: Higher reputation users have more influence

## Roadmap

### Phase 1 (Current)
- ✅ Basic reputation system
- ✅ Claim submission and voting
- ✅ Consensus mechanisms
- ✅ Core security features

### Phase 2 (Planned)
- 🔄 Voter reputation updates based on accuracy
- 🔄 Batch processing for large voter sets
- 🔄 Advanced consensus algorithms
- 🔄 Dispute resolution mechanisms

### Phase 3 (Future)
- 📋 Cross-chain integration
- 📋 Advanced AI model integration
- 📋 Governance token implementation
- 📋 Incentive mechanisms and rewards

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure `clarinet check` passes
5. Submit a pull request

## Testing

```bash
# Run all tests
npm test

# Run specific test file
npm test -- --grep "reputation"

# Check contract syntax
clarinet check
```

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or contributions:
- Create an issue in the repository
- Join our community Discord
- Check the documentation at [docs link]

## Acknowledgments

- Built on Stacks blockchain using Clarity
- Inspired by decentralized fact-checking initiatives
- Community-driven consensus mechanisms
- AI integration for enhanced accuracy
