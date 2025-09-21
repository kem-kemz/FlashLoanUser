# FlashLoanUser

A comprehensive address reputation system smart contract for flash loan usage pattern tracking and legitimacy scoring on the Stacks blockchain.

## Description

FlashLoanUser is a Clarity smart contract that provides a robust reputation system for tracking flash loan activities. It maintains detailed profiles for borrowers, calculates reputation scores based on loan history, and provides legitimacy assessments to help flash loan providers make informed lending decisions.

## Features

- **User Registration**: Automatic registration system for new flash loan users
- **Reputation Scoring**: Dynamic reputation system (0-1000 scale) that adjusts based on loan performance
- **Loan Tracking**: Comprehensive tracking of flash loan history, amounts, and repayment status
- **Legitimacy Assessment**: Calculated legitimacy scores combining reputation and success rates
- **Authorization Management**: Role-based access control for authorized flash loan contracts
- **User Flagging**: Administrative capability to flag suspicious users
- **Contract Governance**: Pausable contract functionality with owner controls
- **Performance Analytics**: Statistical tracking of user behavior and loan patterns

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Contract Type**: Public utility smart contract

### Key Parameters

- **Reputation Score Range**: 0-1000
- **Initial Score**: 500 (neutral starting point)
- **Suspicious Threshold**: <300 (flagged as suspicious)
- **Trusted Threshold**: >=750 (considered trustworthy)
- **Maximum Loans per User**: 100 tracked loans

### Score Adjustments

- **Successful Loan Bonus**: +10 points
- **Failed Loan Penalty**: -15 points
- **Large Loan Bonus**: +5 points (loans >1,000,000 units)
- **Frequent User Bonus**: +20 points (users with >10 loans)

## Installation

### Prerequisites

- Stacks CLI installed
- Clarinet development environment
- Access to a Stacks testnet or mainnet

### Deployment Steps

1. Clone the repository:
```bash
git clone <repository-url>
cd FlashLoanUser
```

2. Install dependencies:
```bash
clarinet install
```

3. Test the contract:
```bash
clarinet test
```

4. Deploy to testnet:
```bash
clarinet deploy --testnet
```

5. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Usage Examples

### For Flash Loan Contract Integration

```clarity
;; Authorize your flash loan contract
(contract-call? .FlashLoanUser authorize-contract .your-flashloan-contract)

;; Record a new flash loan
(contract-call? .FlashLoanUser record-flash-loan 'SP1ABC...USER u1000000)

;; Record successful repayment
(contract-call? .FlashLoanUser record-loan-repayment u1)

;; Record loan default
(contract-call? .FlashLoanUser record-loan-default u2)
```

### For Reputation Checking

```clarity
;; Check user reputation score
(contract-call? .FlashLoanUser get-reputation-score 'SP1ABC...USER)

;; Check if user is trustworthy
(contract-call? .FlashLoanUser is-user-trustworthy 'SP1ABC...USER)

;; Get legitimacy score (0-100%)
(contract-call? .FlashLoanUser calculate-legitimacy-score 'SP1ABC...USER)

;; Get complete user profile
(contract-call? .FlashLoanUser get-user-profile 'SP1ABC...USER)
```

## Contract Functions Documentation

### Public Functions

#### User Management
- `register-user()` - Register a new user in the reputation system
- `set-user-flag(user, flagged)` - Flag/unflag a user (owner only)

#### Loan Recording
- `record-flash-loan(borrower, amount)` - Record a new flash loan (authorized contracts only)
- `record-loan-repayment(loan-id)` - Mark a loan as successfully repaid
- `record-loan-default(loan-id)` - Mark a loan as defaulted

#### Contract Administration
- `authorize-contract(contract-address)` - Authorize a flash loan contract (owner only)
- `revoke-contract-authorization(contract-address)` - Revoke contract authorization (owner only)
- `set-contract-pause(paused)` - Pause/unpause the contract (owner only)

### Read-Only Functions

#### User Information
- `get-user-profile(user)` - Retrieve complete user profile
- `get-reputation-score(user)` - Get user's current reputation score
- `is-user-trustworthy(user)` - Check if user meets trustworthy threshold
- `is-user-suspicious(user)` - Check if user is below suspicious threshold
- `calculate-legitimacy-score(user)` - Calculate legitimacy percentage (0-100%)

#### Loan Information
- `get-loan-details(loan-id)` - Retrieve specific loan information
- `get-user-loan-ids(user)` - Get list of loan IDs for a user

#### System Information
- `is-contract-authorized(contract-address)` - Check contract authorization status
- `get-contract-stats()` - Get overall system statistics

### Data Structures

#### User Profile
```clarity
{
  reputation-score: uint,      ;; Current reputation (0-1000)
  total-loans: uint,          ;; Total number of loans taken
  successful-loans: uint,     ;; Number of successfully repaid loans
  failed-loans: uint,         ;; Number of defaulted loans
  total-borrowed: uint,       ;; Cumulative amount borrowed
  last-loan-block: uint,      ;; Block height of last loan
  is-flagged: bool,          ;; Administrative flag status
  registration-block: uint    ;; Block height when registered
}
```

#### Loan Record
```clarity
{
  borrower: principal,           ;; Address of the borrower
  amount: uint,                 ;; Loan amount
  block-height: uint,           ;; Block when loan was taken
  is-repaid: bool,              ;; Repayment status
  repayment-block: (optional uint) ;; Block when repaid (if applicable)
}
```

## Deployment Guide

### Contract Owner Responsibilities

1. **Initial Setup**:
   - Deploy the contract to the desired Stacks network
   - Authorize legitimate flash loan contracts
   - Configure any additional security parameters

2. **Ongoing Management**:
   - Monitor user activity for suspicious patterns
   - Flag problematic users when necessary
   - Authorize new flash loan contracts as needed
   - Respond to security incidents by pausing if required

### Integration with Flash Loan Contracts

Flash loan providers should integrate with this contract by:

1. **Authorization**: Get authorized by the contract owner
2. **Loan Recording**: Call `record-flash-loan` when issuing loans
3. **Status Updates**: Call `record-loan-repayment` or `record-loan-default` based on outcomes
4. **Reputation Checks**: Query user reputation before approving loans

## Security Notes

### Access Control
- Only authorized contracts can record loan activities
- Only the contract owner can authorize contracts and flag users
- The contract can be paused by the owner in emergency situations

### Reputation System Security
- Initial reputation score prevents immediate abuse by new users
- Penalties for defaults are higher than bonuses for success to discourage gaming
- Administrative flagging provides manual override for detected abuse
- Maximum loan tracking per user prevents memory overflow

### Best Practices for Integration
- Always check user legitimacy scores before approving large loans
- Consider implementing additional checks for users below the suspicious threshold
- Monitor for patterns that might indicate coordinated abuse
- Regularly review and update authorized contract list

### Known Limitations
- Maximum 100 loans tracked per user (older loans may be lost)
- Reputation scores are cumulative and don't account for time decay
- Manual flagging requires active contract owner monitoring
- No built-in mechanism for reputation score recovery after flagging

## Contract Statistics

The contract maintains several key metrics:
- Total registered addresses
- Total loans processed
- Current pause status

These can be accessed via the `get-contract-stats()` function for monitoring and analytics purposes.

## License

This project is provided as-is for educational and development purposes. Please ensure compliance with applicable regulations when deploying to production networks.