# Carbon Flow

A smart contract enabling continuous carbon credit streaming and real-time offset calculations for automated climate impact tracking on the Stacks blockchain.

## Overview

Carbon Flow is a decentralized carbon credit management system that allows users to mint, transfer, and stream carbon credits while maintaining transparent offset records. The contract enables automated, time-based carbon credit distribution through streaming mechanisms, making it ideal for continuous emissions tracking and real-time climate impact monitoring.

## Features

- **Carbon Credit Minting**: Contract owner can mint carbon credits to recipients
- **Credit Streaming**: Create time-based carbon credit streams with configurable rates and durations
- **Real-time Calculations**: Calculate available credits in streams based on elapsed blocks
- **Stream Management**: Recipients can withdraw from active streams; senders can cancel streams
- **Offset Tracking**: Record and track carbon credit offsets with complete history
- **Transfer Functionality**: Transfer carbon credits between principals
- **Impact Monitoring**: Calculate real-time climate impact metrics per user
- **Global Statistics**: Track total carbon offsets across the entire system

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest
- **Contract Name**: carbon-flow

### Data Structures

**Carbon Balances**
- Maps principals to their carbon credit balances

**Streams**
- Stores stream configuration including sender, recipient, rate, duration, and status
- Tracks withdrawn amounts and active state

**Offset Records**
- Maintains historical records of carbon offsets per user
- Includes amount, block height, and timestamp

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js (for testing utilities)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd carbon-flow
```

2. Navigate to the contract directory:
```bash
cd carbon-flow_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Minting Carbon Credits

Only the contract owner can mint carbon credits:

```clarity
(contract-call? .carbon-flow mint-credits recipient-principal u1000)
```

### Creating a Carbon Credit Stream

Create a stream that distributes credits over time:

```clarity
(contract-call? .carbon-flow create-stream
  recipient-principal
  u10              ;; rate-per-block (10 credits per block)
  u1000            ;; duration-blocks (1000 blocks)
  u10000)          ;; total-amount (10,000 credits)
```

### Withdrawing from a Stream

Recipients can withdraw available credits:

```clarity
(contract-call? .carbon-flow withdraw-from-stream u0)
```

### Offsetting Carbon Credits

Record carbon credit offsets:

```clarity
(contract-call? .carbon-flow offset-credits u500)
```

### Transferring Credits

Transfer credits to another principal:

```clarity
(contract-call? .carbon-flow transfer recipient-principal u100)
```

### Checking Balance

Query a principal's carbon credit balance:

```clarity
(contract-call? .carbon-flow get-balance account-principal)
```

### Calculating Available Stream Amount

Check how many credits are available to withdraw from a stream:

```clarity
(contract-call? .carbon-flow calculate-available-amount u0)
```

## Contract Functions Documentation

### Public Functions

#### `mint-credits`
```clarity
(mint-credits (recipient principal) (amount uint))
```
Mints carbon credits to a recipient. Restricted to contract owner.

**Parameters:**
- `recipient`: Principal to receive the credits
- `amount`: Number of credits to mint (must be > 0)

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner
- `err-invalid-amount` (u104): Amount is zero or invalid

---

#### `create-stream`
```clarity
(create-stream (recipient principal) (rate-per-block uint) (duration-blocks uint) (total-amount uint))
```
Creates a new carbon credit stream with time-based distribution.

**Parameters:**
- `recipient`: Principal receiving the stream
- `rate-per-block`: Credits distributed per block
- `duration-blocks`: Stream duration in blocks
- `total-amount`: Total credits allocated to stream

**Returns:** `(ok stream-id)` with the new stream ID

**Errors:**
- `err-invalid-rate` (u107): Rate is zero
- `err-invalid-amount` (u104): Duration or total amount is invalid
- `err-insufficient-balance` (u103): Sender lacks sufficient credits

---

#### `withdraw-from-stream`
```clarity
(withdraw-from-stream (stream-id uint))
```
Withdraws available credits from a stream. Only callable by stream recipient.

**Parameters:**
- `stream-id`: ID of the stream to withdraw from

**Returns:** `(ok amount-withdrawn)` with the withdrawn amount

**Errors:**
- `err-not-found` (u101): Stream does not exist
- `err-stream-not-active` (u105): Stream is not active
- `err-unauthorized` (u106): Caller is not the recipient
- `err-insufficient-balance` (u103): No credits available

---

#### `cancel-stream`
```clarity
(cancel-stream (stream-id uint))
```
Cancels an active stream. Only callable by stream sender. Distributes available credits to recipient and returns remaining credits to sender.

**Parameters:**
- `stream-id`: ID of the stream to cancel

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found` (u101): Stream does not exist
- `err-unauthorized` (u106): Caller is not the sender
- `err-stream-not-active` (u105): Stream is already inactive

---

#### `offset-credits`
```clarity
(offset-credits (amount uint))
```
Records a carbon offset, burning credits from the caller's balance and creating a permanent record.

**Parameters:**
- `amount`: Number of credits to offset

**Returns:** `(ok offset-id)` with the new offset record ID

**Errors:**
- `err-invalid-amount` (u104): Amount is zero
- `err-insufficient-balance` (u103): Insufficient credits

---

#### `transfer`
```clarity
(transfer (recipient principal) (amount uint))
```
Transfers carbon credits to another principal.

**Parameters:**
- `recipient`: Principal to receive credits
- `amount`: Number of credits to transfer

**Returns:** `(ok true)` on success

**Errors:**
- `err-invalid-amount` (u104): Amount is zero
- `err-insufficient-balance` (u103): Insufficient credits

---

### Read-Only Functions

#### `get-balance`
```clarity
(get-balance (account principal))
```
Returns the carbon credit balance for a principal.

**Returns:** `(ok uint)` with the balance amount

---

#### `get-stream`
```clarity
(get-stream (stream-id uint))
```
Retrieves complete stream information.

**Returns:** `(ok (optional stream-data))` with stream details or none

---

#### `calculate-available-amount`
```clarity
(calculate-available-amount (stream-id uint))
```
Calculates the available credits that can be withdrawn from a stream based on elapsed blocks.

**Returns:** `(ok uint)` with available amount

**Errors:**
- `err-not-found` (u101): Stream does not exist

---

#### `get-offset-record`
```clarity
(get-offset-record (user principal) (offset-id uint))
```
Retrieves a specific offset record for a user.

**Returns:** `(ok (optional offset-data))` with offset details or none

---

#### `get-user-offset-count`
```clarity
(get-user-offset-count (user principal))
```
Returns the total number of offset records for a user.

**Returns:** `(ok uint)` with offset count

---

#### `get-total-carbon-offset`
```clarity
(get-total-carbon-offset)
```
Returns the global total of all carbon credits offset across the system.

**Returns:** `(ok uint)` with total offset amount

---

#### `get-next-stream-id`
```clarity
(get-next-stream-id)
```
Returns the next stream ID that will be assigned.

**Returns:** `(ok uint)` with next stream ID

---

#### `calculate-user-impact`
```clarity
(calculate-user-impact (user principal))
```
Calculates real-time impact metrics for a user including total offsets and current balance.

**Returns:** `(ok {total-offsets: uint, current-balance: uint})`

---

## Deployment Guide

### Development Network (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .carbon-flow mint-credits tx-sender u10000)
```

### Testnet Deployment

1. Configure your Testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Update configuration in `settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

**Important**: Ensure you have sufficient STX for deployment fees and have verified all contract functionality on testnet.

## Security Notes

### Access Control
- **Minting**: Only the contract owner (deployer) can mint new carbon credits
- **Stream Withdrawal**: Only stream recipients can withdraw from their streams
- **Stream Cancellation**: Only stream senders can cancel their own streams
- **Offset Records**: Immutable once created, ensuring audit trail integrity

### Error Handling
The contract implements comprehensive error codes:
- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Insufficient balance
- `u104`: Invalid amount
- `u105`: Stream not active
- `u106`: Unauthorized operation
- `u107`: Invalid rate

### Best Practices

1. **Stream Creation**: Ensure total-amount matches rate-per-block * duration-blocks for accurate distribution
2. **Balance Management**: Always verify balance before creating streams or offsetting credits
3. **Stream Monitoring**: Regularly check available amounts in active streams
4. **Offset Verification**: Record offset IDs for future reference and audit purposes
5. **Testing**: Thoroughly test all operations on devnet/testnet before mainnet deployment

### Known Limitations

- Stream rates are fixed at creation and cannot be modified
- Offset records cannot be deleted or modified once created
- Only the contract owner can mint new credits (centralized issuance)
- Block-based timing may vary depending on network conditions

## Architecture

The contract uses a straightforward architecture with clear separation of concerns:

1. **State Management**: Data variables track global state (next stream ID, total offsets)
2. **Balance Tracking**: Map-based balance system for efficient lookups
3. **Stream Mechanics**: Time-based calculation using block heights for automated distribution
4. **Audit Trail**: Immutable offset records with block height and timestamp metadata

## Contributing

Contributions are welcome. Please ensure all changes:
- Pass Clarinet checks
- Include appropriate test coverage
- Maintain backward compatibility
- Follow Clarity best practices

## License

Please refer to the LICENSE file in the repository.

## Support

For issues, questions, or contributions, please open an issue in the repository.

---

**Version**: 1.0.0
**Last Updated**: 2024
