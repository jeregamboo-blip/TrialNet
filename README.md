## Overview

TrialNet is a decentralized clinical trials registry that ensures transparency, immutability, and accessibility of clinical trial data. Built on the Stacks blockchain, it provides researchers, institutions, and the public with a trustworthy platform for clinical trial registration, data submission, and result verification.

## Features

### Core Functionality
- **Trial Registration**: Register new clinical trials with comprehensive metadata
- **Result Recording**: Submit trial results with cryptographic integrity
- **Status Management**: Track trial progress through different phases
- **Transparent Access**: Public read access to all trial data
- **Institutional Verification**: Role-based access for verified institutions

### Key Components
- Trial metadata storage (protocol, phases, participant counts)
- Result recording with timestamps and data integrity
- Status tracking (registered, ongoing, completed, terminated)
- Institution management and verification
- Public querying capabilities

## Smart Contract Architecture

### Main Contract: `trial-registry.clar`
The core contract handles:
- Trial registration and management
- Result submission and validation
- Status updates and lifecycle management
- Access control for institutional users
- Public data querying

### Data Structures
- **Trial Records**: Complete trial metadata and status
- **Results**: Trial outcomes with timestamps
- **Institutions**: Verified research organizations
- **Status Tracking**: Phase and completion states

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for mainnet deployment

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd TrialNet
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage

### Registering a Clinical Trial

Institutions can register new clinical trials by calling the `register-trial` function with:
- Trial title and description
- Principal investigator information
- Expected participant count
- Study phases and duration
- Primary and secondary endpoints

### Recording Trial Results

Once trials are completed, institutions can submit results using `record-results`:
- Trial identifier
- Result data and outcomes
- Statistical significance
- Safety data
- Publication references

### Querying Trial Data

Public functions allow anyone to:
- Search trials by ID or institution
- View trial status and metadata
- Access completed results
- Track trial progress over time

## Security Features

- **Immutable Records**: All trial data is permanently recorded
- **Access Control**: Only verified institutions can submit data
- **Data Integrity**: Cryptographic hashing ensures data authenticity
- **Transparency**: All operations are publicly auditable
- **Decentralization**: No single point of failure or control

## Development

### Project Structure
```
TrialNet/
├── contracts/
│   └── trial-registry.clar     # Main contract
├── tests/
│   └── trial-registry_test.ts  # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
└── docs/                       # Documentation
```

### Testing
Run the test suite to verify contract functionality:
```bash
clarinet test
```

### Deployment
Deploy to different networks using Clarinet:
```bash
# Devnet
clarinet deploy --devnet

# Testnet
clarinet deploy --testnet

# Mainnet (requires wallet)
clarinet deploy --mainnet
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Run `clarinet check` to validate syntax
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- Built on the Stacks blockchain
- Powered by Clarity smart contracts
- Inspired by the need for transparent clinical research

## Contact

For questions, issues, or contributions, please open an issue on GitHub or contact the development team.

---

**TrialNet**: Bringing transparency and trust to clinical research through blockchain technology.