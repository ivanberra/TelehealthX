# TelehealthX

A decentralized telemedicine platform built on the Stacks blockchain, enabling secure healthcare provider verification, appointment management, medical record access control, and transparent consultation payments.

## Overview

TelehealthX provides a trustless infrastructure for digital health services, leveraging blockchain technology to ensure transparency, security, and patient data sovereignty. The platform facilitates direct connections between patients and verified healthcare providers while maintaining privacy through cryptographic hashing and decentralized access control.

## Features

### Patient Management
- Patient registration with cryptographic email verification
- Secure medical record access control with granular permissions
- Appointment booking and management
- Provider rating and feedback system
- View and manage consultation history

### Healthcare Provider Functions
- Provider registration with credential verification
- Specialty and license verification workflow
- Customizable consultation fee management
- Appointment completion and notes recording
- Performance tracking with ratings and consultation counts

### Appointment System
- Decentralized appointment scheduling
- Multiple appointment statuses: scheduled, completed, cancelled
- Conflict prevention mechanisms
- Timestamped consultation records
- Flexible duration settings

### Medical Records Access Control
- Granular permission levels: read, write, full access
- Time-based access expiration
- Patient-controlled access grants and revocations
- Provider verification requirements for access

### Payment Infrastructure
- Direct STX token payments for consultations
- Platform fee system (default 5%, max 20%)
- Transparent fee distribution between providers and platform
- Automated payment processing on consultation completion

### Administrative Controls
- Provider verification and approval system
- Platform fee adjustment capabilities
- Comprehensive platform statistics tracking
- Multi-level authorization system

## Technical Specifications

### Blockchain
- **Network**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Architecture
- **Contract Name**: TelehealthX
- **Version**: 1.0.0
- **Framework**: Clarinet

### Key Data Structures

#### Patients Map
- Principal-based identification
- Registration timestamp
- Hashed email for privacy
- Active status flag

#### Providers Map
- Specialty designation (up to 50 characters)
- Hashed license number
- Consultation fee in microSTX
- Verification status
- Rating system (sum and count)
- Total consultation counter

#### Appointments Map
- Unique appointment ID system
- Patient and provider principals
- Scheduled time and duration
- Fee amount snapshot
- Status tracking
- Optional completion notes (hashed)

#### Medical Record Access Map
- Composite key: patient + provider
- Granular access levels
- Optional expiration timestamps
- Grant timestamp tracking

### Error Codes
- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Unauthorized access
- `u103`: Resource already exists
- `u104`: Invalid status or parameter
- `u105`: Insufficient payment
- `u106`: Provider not verified
- `u107`: Appointment conflict

## Installation

### Prerequisites
- Node.js (v18 or higher)
- Clarinet CLI
- Git

### Setup Instructions

1. Clone the repository:
```bash
git clone https://github.com/yourusername/TelehealthX.git
cd TelehealthX
```

2. Navigate to the contract directory:
```bash
cd TelehealthX_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

6. Run tests with coverage:
```bash
npm run test:report
```

## Usage Examples

### Patient Registration

```clarity
;; Register as a patient with hashed email
(contract-call? .TelehealthX register-patient 0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### Provider Registration

```clarity
;; Register as a healthcare provider
(contract-call? .TelehealthX register-provider
  "Cardiology"
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890
  u1000000) ;; 1 STX consultation fee
```

### Provider Verification (Admin)

```clarity
;; Verify a provider (contract owner only)
(contract-call? .TelehealthX verify-provider 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Book Appointment

```clarity
;; Book an appointment with a verified provider
(contract-call? .TelehealthX book-appointment
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; provider address
  u1645123456  ;; scheduled time (unix timestamp or block height)
  u30)  ;; duration in minutes
```

### Pay for Consultation

```clarity
;; Pay consultation fee for appointment ID 1
(contract-call? .TelehealthX pay-consultation u1)
```

### Complete Appointment (Provider)

```clarity
;; Mark appointment as completed with notes hash
(contract-call? .TelehealthX complete-appointment
  u1
  0x9876543210fedcba9876543210fedcba9876543210fedcba9876543210fedcba)
```

### Grant Medical Record Access

```clarity
;; Grant read access to a provider for 1000 blocks
(contract-call? .TelehealthX grant-medical-access
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  "read"
  (some u1000))
```

### Rate Provider

```clarity
;; Rate a provider (1-5 stars)
(contract-call? .TelehealthX rate-provider
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u5)
```

### Query Platform Statistics

```clarity
;; Get platform statistics
(contract-call? .TelehealthX get-platform-stats)
;; Returns: { total-appointments: uint, total-providers: uint,
;;           total-patients: uint, platform-fee-percentage: uint }
```

## Contract Functions Documentation

### Public Functions

#### Patient Functions
- `register-patient (email-hash)` - Register a new patient with hashed email
- `book-appointment (provider, scheduled-time, duration-minutes)` - Book an appointment with a verified provider
- `pay-consultation (appointment-id)` - Pay consultation fee and distribute to provider and platform
- `cancel-appointment (appointment-id)` - Cancel a scheduled appointment
- `grant-medical-access (provider, access-level, expires-at)` - Grant medical record access to a provider
- `revoke-medical-access (provider)` - Revoke previously granted medical access
- `rate-provider (provider, rating)` - Rate a provider (1-5 scale)

#### Provider Functions
- `register-provider (specialty, license-hash, consultation-fee)` - Register as a healthcare provider
- `complete-appointment (appointment-id, notes-hash)` - Mark appointment as completed with consultation notes
- `cancel-appointment (appointment-id)` - Cancel a scheduled appointment
- `update-consultation-fee (new-fee)` - Update consultation fee

#### Administrative Functions
- `verify-provider (provider)` - Verify a provider's credentials (owner only)
- `update-platform-fee (new-fee-percentage)` - Update platform fee percentage (owner only, max 20%)

### Read-Only Functions

- `get-patient (patient)` - Retrieve patient profile information
- `get-provider (provider)` - Retrieve provider profile information
- `get-appointment (appointment-id)` - Retrieve appointment details
- `get-medical-access (patient, provider)` - Retrieve medical access permissions
- `has-medical-access (patient, provider)` - Check if provider has active access to patient records
- `get-provider-rating (provider)` - Calculate and return provider's average rating
- `get-platform-stats ()` - Retrieve platform-wide statistics
- `get-verification-request (provider)` - Retrieve provider verification request status

## Deployment Guide

### Local Development Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
(contract-call? .TelehealthX get-platform-stats)
```

### Testnet Deployment

1. Configure your testnet account in `settings/Devnet.toml`

2. Check deployment plan:
```bash
clarinet deployments generate --devnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --devnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Steps

1. Verify contract deployment on Stacks Explorer
2. Test all critical functions with small amounts
3. Set up provider verification workflow
4. Configure platform fee if different from default
5. Document contract address for frontend integration

## Security Considerations

### Data Privacy
- Patient emails are stored as cryptographic hashes, not plaintext
- Provider license numbers are hashed for privacy
- Medical consultation notes are stored as hashes off-chain
- No personally identifiable information (PII) is stored on-chain

### Access Control
- Multi-level authorization system with role-based access
- Patients control medical record access permissions
- Time-based access expiration prevents indefinite access
- Provider verification required before accessing patient data

### Payment Security
- Atomic STX transfers prevent partial payment scenarios
- Fee calculations use safe integer arithmetic
- Platform fee capped at 20% to prevent excessive charges
- Payment authorization limited to appointment participants

### Authorization Checks
- Owner-only functions for administrative operations
- Patient verification required for booking and access grants
- Provider verification required for appointment completion
- Status validation prevents invalid state transitions

### Best Practices
- Always verify provider status before booking appointments
- Use off-chain storage for sensitive medical data
- Implement secure hash generation for emails and credentials
- Monitor appointment conflicts and prevent double-booking
- Regular audits of access permissions
- Implement rate limiting at the application layer

### Known Limitations
- No built-in encryption for on-chain data (use hashing)
- Appointment conflict detection requires application-layer checks
- No automated refund mechanism for cancelled appointments
- Platform fee changes don't affect existing appointments
- Rating system allows multiple ratings from same patient (consider implementing single-rating-per-consultation in future versions)

## Development

### Running Tests

Run all tests:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

### Project Structure

```
TelehealthX/
├── TelehealthX_contract/
│   ├── contracts/
│   │   └── TelehealthX.clar      # Main smart contract
│   ├── tests/                     # Contract tests
│   ├── settings/                  # Deployment configurations
│   ├── Clarinet.toml             # Clarinet configuration
│   ├── package.json              # Node.js dependencies
│   └── vitest.config.js          # Test configuration
└── README.md                      # This file
```

### Testing Guidelines

- Write unit tests for all public functions
- Test error conditions and edge cases
- Verify authorization checks
- Test payment flows with various amounts
- Validate state transitions
- Check access control permissions

## License

ISC

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## Support

For issues, questions, or contributions, please open an issue on the GitHub repository.

## Roadmap

Future enhancements under consideration:

- Multi-signature provider verification
- Appointment conflict detection at contract level
- Automated refund mechanism for cancellations
- Support for multiple payment tokens
- Integration with decentralized identity systems
- Telemedicine session recording hash storage
- Prescription management system
- Insurance claim integration
- Provider availability calendar
- Patient-provider messaging system

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
