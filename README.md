A decentralized autonomous organization (DAO) governance system for managing community funding pools transparently on the Stacks blockchain.

## Overview

The Public Aid Treasury is a blockchain-based solution for transparent fund distribution where community members collectively decide how aid resources are allocated. Every transaction, proposal, and vote is recorded immutably on-chain, ensuring complete transparency and accountability.

## Core Features

### Treasury Management
- Secure fund deposits from donors and community members
- Transparent tracking of all incoming and outgoing funds
- Emergency withdrawal mechanisms for authorized administrators
- Real-time balance visibility

### Proposal System
- Community members can submit funding proposals
- Each proposal includes beneficiary details, requested amount, and justification
- Proposals have distinct lifecycle stages: pending, active, approved, rejected, executed
- Time-bound voting periods to ensure timely decision-making

### Democratic Voting
- Token-weighted voting system where voting power reflects stake
- Vote delegation capabilities for engaged governance
- Protection against double-voting
- Quorum requirements to validate decisions
- Support and opposition vote tracking

### Accountability Mechanisms
- Proposal execution tracking
- Disbursement history for auditing
- Member reputation scoring based on proposal success rates
- Transparent record of all governance activities

## Technical Architecture

### Data Structures
- **Treasury State**: Tracks total balance, active proposals, and member count
- **Proposals**: Stores proposal details, voting results, and execution status
- **Member Records**: Maintains voting power, participation history, and reputation
- **Vote Records**: Links voters to proposals with their voting choices
- **Disbursement Logs**: Complete audit trail of fund distributions

### Security Features
- Role-based access control (admin, members, beneficiaries)
- Reentrancy protection
- Input validation on all public functions
- State consistency checks
- Overflow protection on arithmetic operations

## Use Cases

1. **Community Relief Funds**: Local communities can pool resources and democratically decide emergency aid distribution
2. **Grant Programs**: Organizations can manage grant allocation with stakeholder voting
3. **Charitable Organizations**: Nonprofits can demonstrate transparency to donors through on-chain records
4. **Public Works Funding**: Municipal projects can be voted on by community token holders

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testing

### Installation

```bash
git clone <repository-url>
cd public-aid-treasury
clarinet check
```

### Running Tests

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Contract Functions

### Public Functions
- `deposit-funds`: Add funds to the treasury
- `submit-proposal`: Create a new funding proposal
- `cast-vote`: Vote on active proposals
- `execute-proposal`: Disburse funds for approved proposals
- `delegate-votes`: Assign voting power to another member

### Read-Only Functions
- `get-treasury-balance`: View current treasury balance
- `get-proposal-details`: Retrieve proposal information
- `get-member-info`: Check member voting power and stats
- `get-vote-record`: View how a member voted on a proposal
- `calculate-proposal-result`: Check if proposal meets approval threshold

## Governance Parameters

- **Voting Period**: 1440 blocks (approximately 10 days)
- **Quorum Requirement**: 30% of total voting power must participate
- **Approval Threshold**: 60% of votes must be in favor
- **Minimum Proposal Amount**: 100 microSTX
- **Maximum Proposal Amount**: Limited by treasury balance

## Contributing

This project follows standard contribution guidelines for blockchain projects. Please submit proposals for major changes.

## License

MIT License

## Support

For questions and support, please open an issue in the repository.
