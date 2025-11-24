# KeyRecover

A decentralized recovery mechanism for lost wallet keys associated with tokenized BTC assets on the Stacks blockchain. This smart contract provides a secure, guardian-based system for recovering access to locked Bitcoin holdings through on-chain recovery logic.

## Overview

KeyRecover is a specialized pool contract that enables wallet owners to designate trusted guardians who can collectively authorize the recovery of tokenized BTC assets to a new wallet address in case of key loss. The system requires multiple guardian approvals and operates within defined time constraints to ensure security and prevent unauthorized access.

## Features

- **Guardian-Based Recovery**: Wallet owners can register multiple trusted guardians (minimum 3, maximum 10) to oversee recovery processes
- **Multi-Signature Approval**: Recovery requests require at least 3 guardian approvals before execution
- **Time-Bound Recovery**: Recovery requests expire after 1,440 blocks (approximately 10 days) to prevent indefinite pending requests
- **Pool Management**: Users can deposit and withdraw tokenized BTC assets to/from the contract
- **Administrative Controls**: Contract owner can pause/unpause operations and manage admin roles
- **Transparent Tracking**: All recovery requests, approvals, and balances are stored on-chain
- **Security Safeguards**: Prevents duplicate approvals, expired recoveries, and unauthorized access

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Clarity Version**: 3
- **Contract Name**: KeyRecover
- **Version**: 1.0.0

### Constants

- `MIN-GUARDIAN-APPROVALS`: 3 (minimum guardians required to approve recovery)
- `RECOVERY-PERIOD`: 1,440 blocks (~10 days at 10 minutes per block)

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized to perform action |
| u101 | ERR-ALREADY-EXISTS | Resource already exists |
| u102 | ERR-NOT-FOUND | Resource not found |
| u103 | ERR-INVALID-GUARDIAN | Invalid guardian configuration |
| u104 | ERR-ALREADY-APPROVED | Guardian has already approved this recovery |
| u105 | ERR-INSUFFICIENT-APPROVALS | Not enough guardian approvals |
| u106 | ERR-RECOVERY-EXPIRED | Recovery request has expired |
| u107 | ERR-RECOVERY-ALREADY-EXECUTED | Recovery has already been executed |
| u108 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u109 | ERR-POOL-INSUFFICIENT-BALANCE | Insufficient pool balance |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.7.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher) - optional, for testing

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd KeyRecover
```

2. Navigate to the contract directory:
```bash
cd KeyRecover_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Register Guardians

Before using the recovery system, wallet owners must register their trusted guardians:

```clarity
(contract-call? .KeyRecover register-guardians
    (list
        'ST1GUARDIAN1ADDR
        'ST1GUARDIAN2ADDR
        'ST1GUARDIAN3ADDR
        'ST1GUARDIAN4ADDR
        'ST1GUARDIAN5ADDR
    )
)
```

### 2. Deposit BTC to Pool

Deposit tokenized BTC assets to the recovery pool:

```clarity
(contract-call? .KeyRecover deposit-to-pool u1000000)
```

### 3. Initiate Recovery Request

A guardian can initiate a recovery request on behalf of a wallet owner:

```clarity
(contract-call? .KeyRecover initiate-recovery
    'ST1ORIGINALOWNER
    'ST1NEWOWNER
    u1000000
)
```

### 4. Approve Recovery

Other guardians approve the recovery request:

```clarity
(contract-call? .KeyRecover approve-recovery u1)
```

### 5. Execute Recovery

Once minimum approvals are reached, anyone can execute the recovery:

```clarity
(contract-call? .KeyRecover execute-recovery u1)
```

### 6. Query Wallet Balance

Check the tokenized BTC balance in the pool:

```clarity
(contract-call? .KeyRecover get-wallet-balance 'ST1WALLETADDR)
```

### 7. Check Recovery Status

View details of a recovery request:

```clarity
(contract-call? .KeyRecover get-recovery-request u1)
```

## Contract Functions Documentation

### Public Functions

#### register-guardians
Registers guardians for the calling wallet.
- **Parameters**: `guardians (list 10 principal)` - List of guardian addresses
- **Requirements**:
  - Guardians not previously registered
  - Minimum 3 guardians
  - Contract not paused
- **Returns**: `(response bool uint)`

#### update-guardians
Updates the guardian list for the calling wallet.
- **Parameters**: `guardians (list 10 principal)` - New list of guardian addresses
- **Requirements**:
  - Guardians previously registered
  - Minimum 3 guardians
  - Contract not paused
- **Returns**: `(response bool uint)`

#### deposit-to-pool
Deposits tokenized BTC to the pool.
- **Parameters**: `amount uint` - Amount to deposit
- **Requirements**:
  - Amount greater than 0
  - Contract not paused
- **Returns**: `(response bool uint)`

#### withdraw-from-pool
Withdraws tokenized BTC from the pool.
- **Parameters**: `amount uint` - Amount to withdraw
- **Requirements**:
  - Amount greater than 0
  - Sufficient balance
  - Contract not paused
- **Returns**: `(response bool uint)`

#### initiate-recovery
Initiates a recovery request for a lost wallet.
- **Parameters**:
  - `original-owner principal` - Original wallet address
  - `new-owner principal` - New wallet address
  - `btc-amount uint` - Amount to recover
- **Requirements**:
  - Caller must be a registered guardian
  - Sufficient balance in original wallet
  - Contract not paused
- **Returns**: `(response uint uint)` - Returns recovery ID

#### approve-recovery
Guardian approves a pending recovery request.
- **Parameters**: `recovery-id uint` - ID of the recovery request
- **Requirements**:
  - Caller must be a registered guardian
  - Guardian has not already approved
  - Recovery not expired or executed
  - Contract not paused
- **Returns**: `(response bool uint)`

#### execute-recovery
Executes a recovery request with sufficient approvals.
- **Parameters**: `recovery-id uint` - ID of the recovery request
- **Requirements**:
  - Minimum 3 guardian approvals
  - Recovery not expired or executed
  - Sufficient balance
  - Contract not paused
- **Returns**: `(response bool uint)`

#### expire-recovery
Marks a recovery request as expired.
- **Parameters**: `recovery-id uint` - ID of the recovery request
- **Requirements**:
  - Recovery period has elapsed
  - Recovery not executed
- **Returns**: `(response bool uint)`

### Administrative Functions

#### pause-contract
Pauses all contract operations (admin only).
- **Returns**: `(response bool uint)`

#### unpause-contract
Resumes contract operations (admin only).
- **Returns**: `(response bool uint)`

#### add-admin
Adds a new administrator (owner only).
- **Parameters**: `new-admin principal` - Address of new admin
- **Returns**: `(response bool uint)`

#### remove-admin
Removes an administrator (owner only).
- **Parameters**: `admin principal` - Address of admin to remove
- **Returns**: `(response bool uint)`

### Read-Only Functions

#### get-guardians
Returns the list of guardians for a wallet.
- **Parameters**: `wallet principal`
- **Returns**: `(response (optional (list 10 principal)) uint)`

#### get-recovery-request
Returns details of a recovery request.
- **Parameters**: `recovery-id uint`
- **Returns**: Recovery request object with status

#### has-approved
Checks if a guardian has approved a recovery.
- **Parameters**: `recovery-id uint`, `guardian principal`
- **Returns**: `(response bool uint)`

#### get-wallet-balance
Returns the pool balance for a wallet.
- **Parameters**: `wallet principal`
- **Returns**: `(response uint uint)`

#### is-admin
Checks if an address is an administrator.
- **Parameters**: `address principal`
- **Returns**: `bool`

#### is-paused
Returns whether the contract is paused.
- **Returns**: `(response bool uint)`

#### get-next-recovery-id
Returns the next recovery ID to be assigned.
- **Returns**: `(response uint uint)`

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .KeyRecover is-paused)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on a Stacks explorer

## Security Notes

### Security Considerations

1. **Guardian Selection**: Choose guardians carefully. They have significant control over recovery processes. Consider selecting guardians who:
   - Are trusted individuals or entities
   - Have independent security practices
   - Cannot easily collude

2. **Guardian Count**: While the minimum is 3, registering more guardians (up to 10) provides:
   - Better security against compromised guardians
   - Redundancy if guardians become unavailable
   - More distributed trust

3. **Recovery Period**: The 1,440 block (~10 day) expiration provides:
   - Time for legitimate recoveries to be completed
   - Automatic cleanup of stale requests
   - Protection against indefinite pending requests

4. **Contract Pause Mechanism**: Admins can pause the contract in emergencies, but this is a centralized control point. Consider:
   - Multi-signature admin controls
   - Transparent governance processes
   - Clear pause/unpause policies

5. **Balance Tracking**: This contract tracks balances internally but does not actually hold BTC tokens. Integration with actual BTC token contracts (like sBTC) requires additional implementation.

### Audit Recommendations

Before production use, conduct a comprehensive security audit focusing on:
- Guardian management logic
- Recovery approval mechanisms
- Balance transfer operations
- Admin privilege boundaries
- Potential reentrancy vectors
- Integer overflow/underflow scenarios

### Best Practices

1. **Initial Setup**:
   - Register guardians immediately after wallet creation
   - Test the recovery process on testnet
   - Document guardian contact information securely

2. **Operational Security**:
   - Regularly verify guardian availability
   - Update guardians if circumstances change
   - Monitor recovery requests for unauthorized attempts

3. **Recovery Process**:
   - Verify the new-owner address carefully before initiating recovery
   - Ensure multiple guardians independently verify the recovery legitimacy
   - Act promptly on recovery requests to prevent expiration

4. **Integration**:
   - This contract provides the recovery logic framework
   - Actual token transfers require integration with token contracts
   - Implement proper access controls for deposit/withdraw functions

## License

This project is provided as-is for educational and development purposes. Please review and test thoroughly before any production use.

## Support

For questions, issues, or contributions, please open an issue in the repository.

## Disclaimer

This smart contract is provided without warranty. Users assume all risks associated with its use. Always conduct thorough testing and security audits before deploying to mainnet or handling real assets.
