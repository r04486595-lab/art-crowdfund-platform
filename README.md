A decentralized platform enabling communities to transparently fund public art projects including murals, sculptures, and creative installations through cryptocurrency contributions.

## Overview

This smart contract system allows artists to propose public art projects, receive funding from community members, and execute creative works with full transparency. The platform tracks funding progress, manages contributor records, and ensures funds are released only when milestones are achieved.

## Core Features

### Project Creation
- Artists submit detailed proposals with funding goals and timelines
- Each project includes descriptions, estimated budgets, and completion dates
- Proposals can be in draft, active, funded, completed, or cancelled states

### Community Funding
- Anyone can contribute cryptocurrency to active projects
- Real-time tracking of funding progress and contributor lists
- Refunds available if projects fail to reach their goals by deadline

### Milestone Management
- Projects break down into verifiable milestones
- Funds release incrementally as artists complete each phase
- Community validation ensures accountability

### Transparent Operations
- All contributions and withdrawals are permanently recorded
- Public visibility into project status and funding levels
- Artist reputation tracking based on completed projects

## Contract Functions

### For Artists
- `create-project`: Submit a new art project proposal
- `update-project-status`: Modify project details or cancel if needed
- `add-milestone`: Define project phases and deliverables
- `complete-milestone`: Mark milestones as finished and withdraw funds
- `withdraw-funds`: Access released funds after milestone completion

### For Contributors
- `fund-project`: Contribute STX tokens to active projects
- `request-refund`: Get contributions back if project fails or is cancelled
- `get-contribution-amount`: Check personal contribution to any project

### For Everyone
- `get-project-details`: View complete project information
- `get-project-funding-status`: Check current funding progress
- `get-artist-projects`: List all projects by specific artist
- `get-milestone-info`: Review milestone details and completion status

## Project Lifecycle

1. **Proposal**: Artist creates project with funding goal
2. **Active**: Community members contribute cryptocurrency
3. **Funded**: Project reaches goal before deadline
4. **In Progress**: Artist completes milestones and withdraws funds
5. **Completed**: All milestones finished, project delivered
6. **Cancelled/Failed**: Project doesn't reach goal or artist cancels

## Security Features

- Only project creators can modify their proposals
- Milestone completion requires proper authorization
- Refunds only available for cancelled or failed projects
- Prevents double-spending and duplicate contributions
- Immutable record of all transactions

## Use Cases

- Community murals in public spaces
- Sculpture installations in parks
- Interactive art pieces in urban areas
- Street art beautification projects
- Cultural heritage restoration works
- Educational art workshops and programs

## Technical Specifications

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Utilizes STX for all transactions
- Supports multiple concurrent projects
- Scalable for growing community adoption

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for transactions
- Basic understanding of blockchain interactions

### Installation
```bash
clarinet new art-crowdfund-platform
cd art-crowdfund-platform
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Project Structure
```
art-crowdfund-platform/
├── contracts/
│   └── art-funding.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

This platform welcomes community input and collaboration. Review the contracts, suggest improvements, and help build a transparent ecosystem for public art funding.

## License

Open source under MIT License.
