
A blockchain-based system for tracking and verifying fair labor payments using Clarity smart contracts on the Stacks blockchain.

## Overview

The Fair Wage Token system provides a transparent mechanism for employers to demonstrate fair wage practices and for workers to receive verifiable proof of fair compensation. The system consists of two main smart contracts that work together to ensure wage fairness and transparency.

## System Architecture

### Core Components

1. **Fair Pay Token Contract** (`fair-pay-token.clar`)
   - Manages the FairPay tokens (FPT) used to reward fair wage practices
   - Tracks wage payments and validates fair payment criteria
   - Issues certificates of fair wage compliance
   - Maintains employer reputation scores

2. **Wage Registry Contract** (`wage-registry.clar`)
   - Maintains minimum wage standards for different job categories
   - Manages employer registration and verification
   - Tracks industry wage benchmarks
   - Provides wage standard lookup functionality

## Key Features

### 🏆 Fair Wage Verification
- Automated verification of wage payments against industry standards
- Real-time validation of fair wage criteria
- Transparent wage payment tracking

### 🎖️ Compliance Certificates
- Digital certificates proving fair wage compliance
- Time-stamped wage payment records
- Verifiable proof of ethical employment practices

### 📊 Employer Reputation System
- Dynamic reputation scoring based on wage fairness
- Public transparency of employer wage practices
- Incentive system for maintaining fair wages

### 🔐 Secure Token Distribution
- Merit-based FairPay token distribution
- Anti-fraud mechanisms and payment validation
- Secure reward system for compliant employers

## Smart Contract Functions

### Fair Pay Token Contract

#### Public Functions
- `register-employer(name, category)` - Register as an employer
- `record-wage-payment(employee, amount, hours-worked)` - Record a wage payment
- `claim-fair-wage-certificate(payment-id)` - Claim compliance certificate
- `get-employer-reputation(employer)` - View employer reputation score

#### Read-Only Functions
- `get-token-balance(owner)` - Check FairPay token balance
- `get-payment-details(payment-id)` - View payment information
- `is-fair-wage(amount, hours, category)` - Verify if wage meets standards
- `get-total-supply()` - View total token supply

### Wage Registry Contract

#### Public Functions
- `set-minimum-wage(category, amount)` - Set wage standards (admin only)
- `update-employer-category(employer, new-category)` - Update employer category
- `register-wage-standard(category, hourly-rate, description)` - Add wage standards

#### Read-Only Functions
- `get-minimum-wage(category)` - Get minimum wage for category
- `get-employer-info(employer)` - View employer details
- `is-registered-employer(employer)` - Check employer registration
- `get-wage-standard(category)` - Get detailed wage standard info

## Usage Examples

### For Employers

1. **Register as an Employer**
   ```clarity
   (contract-call? .fair-pay-token register-employer "TechCorp Inc" "technology")
   ```

2. **Record a Fair Wage Payment**
   ```clarity
   (contract-call? .fair-pay-token record-wage-payment 'SP1234... u2500 u40)
   ```

3. **Claim Fair Wage Certificate**
   ```clarity
   (contract-call? .fair-pay-token claim-fair-wage-certificate u1)
   ```

### For Workers

1. **Verify Payment Fairness**
   ```clarity
   (contract-call? .fair-pay-token is-fair-wage u2500 u40 "technology")
   ```

2. **Check Employer Reputation**
   ```clarity
   (contract-call? .fair-pay-token get-employer-reputation 'SP-EMPLOYER...)
   ```

## Token Economics

- **Token Symbol**: FPT (FairPay Token)
- **Total Supply**: Dynamic (minted based on fair wage compliance)
- **Token Rewards**: Issued to employers demonstrating consistent fair wage practices
- **Reputation Scoring**: Based on payment history, wage fairness, and compliance

## Security Features

- **Payment Validation**: All wage payments are validated against industry standards
- **Anti-Fraud**: Multiple verification layers prevent false wage reporting
- **Transparency**: All wage data is publicly verifiable on the blockchain
- **Access Control**: Administrative functions protected by proper authorization

## Installation & Development

### Prerequisites
- Clarinet CLI installed
- Node.js and npm/yarn

### Setup
```bash
# Clone and setup
git clone <repository-url>
cd fair-pay
npm install

# Check contracts
clarinet check

# Run tests
clarinet test
```

### Deployment
```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet/mainnet
clarinet publish
```

## Contract Standards

- **No cross-contract calls**: Each contract is self-contained
- **No trait usage**: Simple function-based architecture
- **Clean Clarity syntax**: Following best practices for readability
- **Comprehensive error handling**: Proper error codes and messages

## Future Enhancements

- Integration with payroll systems
- Mobile app for wage verification
- Industry-specific wage categories
- International wage standard support
- Advanced analytics dashboard

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License - See LICENSE file for details

---

**Built with ❤️ for fair labor practices on the Stacks blockchain**
