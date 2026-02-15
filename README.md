# ResourceProtocol

A decentralized natural resource governance smart contract built on the Stacks blockchain. ResourceProtocol enables participatory decision-making for habitat preservation initiatives through oracle-fed sustainability metrics and democratic voting allocation of preservation capital.

## Overview

ResourceProtocol provides a transparent framework for managing natural resource conservation projects. The system combines data-driven sustainability assessments from authorized oracles with community-driven voting to determine which habitat initiatives receive funding. This approach ensures both scientific rigor and democratic participation in environmental preservation decisions.

## Features

### Habitat Initiative Management
- Propose habitat conservation initiatives with detailed descriptions and funding requests
- Track initiative lifecycle from proposal through completion
- Support for multiple concurrent initiatives with unique identifiers

### Oracle-Based Sustainability Metrics
- Integration with authorized oracle services for objective environmental data
- Comprehensive metric tracking including:
  - Biodiversity scores
  - Water quality assessments
  - Soil health measurements
  - Carbon sequestration capacity
  - Habitat coverage analysis
- Automated sustainability score calculation from multiple environmental factors

### Participatory Voting System
- Democratic voting mechanism with weighted vote allocation
- Reputation-based vote weighting to reward engaged participants
- Protection against double-voting
- Time-bounded voting periods for each initiative
- Transparent vote tallying and results

### Capital Allocation Framework
- Automated capital allocation for approved initiatives
- Milestone-based disbursement system
- Real-time tracking of allocated, disbursed, and remaining funds
- Complete audit trail for all financial transactions

### Voter Reputation System
- Track participation history for all voters
- Reputation scoring based on voting activity
- Influence vote weight based on proven engagement
- Encourage consistent community participation

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Epoch**: Latest

### Contract Architecture

#### Constants
- **Error Codes**: Comprehensive error handling (100-108)
- **Status Types**: Six initiative states (proposed, voting, approved, rejected, active, completed)
- **Thresholds**:
  - Minimum sustainability score: 60/100
  - Minimum voting participation: 20%

#### Data Structures

**Initiatives Map**
- Initiative identification and metadata
- Proposer and funding information
- Current status and timestamps
- Sustainability metrics summary
- Voting results aggregation

**Sustainability Metrics Map**
- Detailed environmental measurements
- Oracle verification status
- Last update timestamps
- Multi-dimensional scoring

**Capital Allocations Map**
- Allocated amounts per initiative
- Disbursement tracking
- Remaining balance calculations
- Allocation timestamps

**Initiative Votes Map**
- Individual vote records
- Vote direction (for/against)
- Weighted vote values
- Voting timestamps

**Voter Reputation Map**
- Total participation count
- Successful vote tracking
- Dynamic reputation scores

## Installation

### Prerequisites

1. **Clarinet CLI**: Install Clarinet for Clarity smart contract development
```bash
# macOS
brew install clarinet

# Windows/Linux
curl -L https://github.com/hirosystems/clarinet/releases/latest/download/clarinet-linux-x64.tar.gz | tar xz
```

2. **Stacks Wallet**: Set up a Stacks wallet for contract deployment
- Install [Hiro Wallet](https://wallet.hiro.so/) browser extension
- Or use [Stacks CLI](https://docs.stacks.co/docs/nodes-and-miners/stacks-node-configuration)

### Project Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ResourceProtocol
```

2. Navigate to the contract directory:
```bash
cd ResourceProtocol_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Proposing a Habitat Initiative

```clarity
;; Propose a wetland restoration project
(contract-call? .ResourceProtocol propose-initiative
    "Wetland Restoration Project"
    "Restore 500 acres of critical wetland habitat for migratory bird species"
    u100000000  ;; Requested capital in microSTX
    u1440       ;; Voting duration in blocks (~10 days)
)
```

### 2. Oracle Submitting Sustainability Metrics

```clarity
;; Oracle submits environmental assessment data
(contract-call? .ResourceProtocol submit-sustainability-metrics
    u1              ;; initiative-id
    u75             ;; biodiversity-score (0-100)
    u82             ;; water-quality (0-100)
    u68             ;; soil-health (0-100)
    u85             ;; carbon-sequestration (0-100)
    u70             ;; habitat-coverage (0-100)
)
;; Returns average sustainability score: 76
```

### 3. Opening Initiative for Voting

```clarity
;; Proposer or owner opens voting after metrics are submitted
(contract-call? .ResourceProtocol open-voting u1)
```

### 4. Casting Votes

```clarity
;; Vote in favor of the initiative
(contract-call? .ResourceProtocol cast-vote
    u1      ;; initiative-id
    true    ;; vote-for (true = yes, false = no)
    u100    ;; vote-weight
)
```

### 5. Finalizing Voting Results

```clarity
;; After voting period ends, finalize the results
(contract-call? .ResourceProtocol finalize-voting u1)
;; Automatically allocates capital if approved
```

### 6. Disbursing Capital

```clarity
;; Owner disburses funds to approved initiative
(contract-call? .ResourceProtocol disburse-capital
    u1          ;; initiative-id
    u25000000   ;; amount to disburse
)
```

### 7. Querying Initiative Information

```clarity
;; Get full initiative details
(contract-call? .ResourceProtocol get-initiative u1)

;; Get sustainability metrics
(contract-call? .ResourceProtocol get-metrics u1)

;; Get capital allocation status
(contract-call? .ResourceProtocol get-allocation u1)

;; Get voting results
(contract-call? .ResourceProtocol get-voting-results u1)

;; Check if voting is active
(contract-call? .ResourceProtocol is-voting-active u1)
```

### 8. Managing Oracle Access

```clarity
;; Set authorized oracle address (owner only)
(contract-call? .ResourceProtocol set-oracle 'SP2ORACLE123...)
```

## Contract Functions Documentation

### Public Functions

#### propose-initiative
**Parameters:**
- `name` (string-ascii 100): Initiative name
- `description` (string-ascii 500): Detailed description
- `requested-capital` (uint): Amount of funding requested
- `voting-duration` (uint): Duration of voting period in blocks

**Returns:** Initiative ID (uint)

**Description:** Creates a new habitat initiative proposal. Initializes the initiative in "proposed" status awaiting sustainability metrics.

---

#### submit-sustainability-metrics
**Parameters:**
- `initiative-id` (uint): Target initiative
- `biodiversity-score` (uint): Score 0-100
- `water-quality` (uint): Score 0-100
- `soil-health` (uint): Score 0-100
- `carbon-sequestration` (uint): Score 0-100
- `habitat-coverage` (uint): Score 0-100

**Returns:** Average sustainability score (uint)

**Authorization:** Oracle only

**Description:** Oracle submits comprehensive environmental metrics for an initiative. Calculates and stores overall sustainability score as average of all metrics.

---

#### open-voting
**Parameters:**
- `initiative-id` (uint): Initiative to open for voting

**Returns:** Boolean success

**Authorization:** Proposer or contract owner

**Description:** Transitions initiative from "proposed" to "voting" status. Requires sustainability metrics to be submitted first.

---

#### cast-vote
**Parameters:**
- `initiative-id` (uint): Target initiative
- `vote-for` (bool): True for yes, false for no
- `vote-weight` (uint): Base vote weight

**Returns:** Boolean success

**Description:** Records a vote on an active initiative. Vote weight is adjusted based on voter reputation. Prevents double voting and enforces voting period constraints.

---

#### finalize-voting
**Parameters:**
- `initiative-id` (uint): Initiative to finalize

**Returns:** Object with approval status and allocated amount

**Description:** Concludes voting period and determines outcome. Requires >50% approval rate and sustainability score >=60. Automatically allocates capital to approved initiatives.

---

#### allocate-capital
**Parameters:**
- `initiative-id` (uint): Target initiative
- `amount` (uint): Capital amount to allocate

**Returns:** Boolean success

**Authorization:** Contract owner only

**Description:** Allocates preservation capital to an approved initiative. Updates initiative status to "active" and creates allocation record.

---

#### disburse-capital
**Parameters:**
- `initiative-id` (uint): Target initiative
- `amount` (uint): Amount to disburse

**Returns:** Boolean success

**Authorization:** Contract owner only

**Description:** Releases allocated funds to initiative. Tracks disbursed and remaining amounts. Cannot exceed allocated capital.

---

#### set-oracle
**Parameters:**
- `new-oracle` (principal): Oracle principal address

**Returns:** Boolean success

**Authorization:** Contract owner only

**Description:** Designates an authorized oracle for submitting sustainability metrics.

---

### Read-Only Functions

#### get-initiative
**Parameters:** `initiative-id` (uint)
**Returns:** Complete initiative data structure

#### get-metrics
**Parameters:** `initiative-id` (uint)
**Returns:** Sustainability metrics for initiative

#### get-allocation
**Parameters:** `initiative-id` (uint)
**Returns:** Capital allocation details

#### get-vote
**Parameters:** `initiative-id` (uint), `voter` (principal)
**Returns:** Specific voter's vote record

#### get-voter-reputation
**Parameters:** `voter` (principal)
**Returns:** Voter reputation data

#### get-total-capital
**Returns:** Total preservation capital allocated across all initiatives

#### get-oracle
**Returns:** Current authorized oracle address

#### get-initiative-count
**Returns:** Total number of initiatives created

#### is-voting-active
**Parameters:** `initiative-id` (uint)
**Returns:** Boolean indicating if voting is currently open

#### get-voting-results
**Parameters:** `initiative-id` (uint)
**Returns:** Vote tallies and approval rate

## Deployment Guide

### Devnet Deployment

1. Start local devnet:
```bash
clarinet integrate
```

2. Deploy contract in Clarinet console:
```clarity
::deploy
```

3. Test contract functions interactively

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Get testnet STX from faucet:
```bash
# Visit https://explorer.stacks.co/sandbox/faucet
```

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

4. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure wallet has sufficient STX for deployment fees

3. Run security audit on contract code

4. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

5. Verify contract on [Stacks Explorer](https://explorer.stacks.co/)

6. Document deployed contract address

### Post-Deployment Configuration

1. Set oracle address:
```clarity
(contract-call? .ResourceProtocol set-oracle '<oracle-principal>')
```

2. Test with small initiative proposal

3. Monitor initial transactions

4. Establish operational procedures for capital management

## Security Considerations

### Access Controls

**Contract Owner Privileges:**
- Set oracle address
- Allocate capital to approved initiatives
- Disburse funds

**Oracle Privileges:**
- Submit sustainability metrics only
- Cannot influence voting or capital allocation

**Public Access:**
- Propose initiatives
- Cast votes
- Query all public data

### Security Best Practices

1. **Oracle Trust**: Only designate trusted, verified oracles for metric submission. Oracle data directly influences initiative approval.

2. **Capital Management**: Implement multi-signature control for the contract owner key in production environments.

3. **Vote Integrity**: The contract prevents double-voting and enforces voting periods automatically. Ensure block height is trusted source of time.

4. **Metric Validation**: While the contract accepts oracle metrics, implement off-chain validation procedures for data quality.

5. **Gradual Rollout**: Test with small capital amounts initially. Increase allocation limits gradually as system proves reliable.

6. **Audit Trail**: All actions are permanently recorded on-chain. Regularly review initiative histories and capital flows.

### Known Limitations

- **No Refund Mechanism**: Allocated capital cannot be returned to pool once disbursed
- **Single Oracle**: Current design supports one oracle at a time. Consider multi-oracle consensus for production.
- **Fixed Thresholds**: Sustainability score minimum (60) and approval threshold (50%) are hardcoded constants
- **No Withdrawal Protection**: No timelock or gradual release mechanism for disbursements
- **Reputation Gaming**: Voter reputation increases with participation but doesn't decrease for poor decisions

### Recommended Enhancements for Production

1. Implement multi-signature oracle consensus
2. Add emergency pause functionality
3. Create capital withdrawal timelocks
4. Implement milestone-based automatic disbursement
5. Add initiative update/amendment capabilities
6. Create dispute resolution mechanism
7. Implement slashing for malicious oracle behavior

## Initiative Lifecycle

```
1. PROPOSED
   └─> Proposer submits initiative
   └─> Oracle submits sustainability metrics

2. VOTING
   └─> Initiative opened for voting
   └─> Community members cast votes
   └─> Voting period expires

3. FINALIZATION
   ├─> APPROVED (>50% approval + sustainability score >=60)
   │   └─> Capital allocated
   │   └─> Status: ACTIVE
   │   └─> Capital disbursed over time
   │   └─> Status: COMPLETED
   │
   └─> REJECTED (failed voting or sustainability threshold)
```

## Governance Model

ResourceProtocol implements a hybrid governance approach:

1. **Proposal Stage**: Open participation - any principal can propose initiatives
2. **Validation Stage**: Oracle-based objective assessment using environmental science
3. **Decision Stage**: Community voting with reputation-weighted influence
4. **Execution Stage**: Owner-controlled disbursement with on-chain accountability

This model balances expertise (oracle metrics), democracy (voting), and operational efficiency (owner execution).

## Contributing

Contributions to improve ResourceProtocol are welcome. Please consider:

- Security implications of any changes
- Backward compatibility with existing initiatives
- Gas optimization for transaction costs
- Documentation updates for new features

## License

This project's license terms should be defined by the project maintainers.

## Support and Contact

For questions, issues, or collaboration opportunities related to ResourceProtocol, please refer to the project repository or contact the development team.

---

**Version**: 1.0.0
**Last Updated**: 2026-02-15
**Clarity Version**: 3
**Stacks Blockchain Compatibility**: Latest epoch
