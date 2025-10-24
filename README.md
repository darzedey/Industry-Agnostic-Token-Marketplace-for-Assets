# 🌐 Industry-Agnostic Token Marketplace for Real Assets

> Tokenize and trade anything: coffee beans ☕, diesel ⛽, event tickets 🎫, or machine hours ⚙️

A Clarity smart contract for creating a decentralized marketplace where any real-world asset can be tokenized, listed, and traded securely with built-in escrow functionality.

## 🎯 Features

- **Asset Registration** - Tokenize any real-world asset with metadata
- **Asset Transfer** - Transfer tokenized assets between users
- **Marketplace Listings** - Create and manage listings with custom pricing
- **Escrow System** - Secure trades with time-locked escrow protection
- **Balance Management** - Deposit and withdraw STX for trading
- **Platform Fees** - Configurable fee structure (2% default)
- **Asset Verification** - Contract owner can verify legitimate assets

## 📋 Contract Functions

### Public Functions

#### `register-asset`
Register a new real-world asset on the blockchain.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace register-asset 
  "Coffee Beans" 
  u"Premium Arabica from Colombia" 
  u1000 
  "kg")
```

**Parameters:**
- `asset-type` - Type of asset (e.g., "Coffee Beans", "Event Ticket")
- `description` - Detailed description
- `quantity` - Initial quantity
- `unit` - Unit of measurement (e.g., "kg", "liters", "hours")

**Returns:** Asset ID

---

#### `transfer-asset`
Transfer asset ownership to another user.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace transfer-asset u1 u100 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Parameters:**
- `asset-id` - ID of the asset
- `quantity` - Amount to transfer
- `recipient` - Recipient's principal

---

#### `create-listing`
List an asset for sale on the marketplace.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace create-listing u1 u500 u1000000)
```

**Parameters:**
- `asset-id` - ID of the asset
- `quantity` - Quantity to sell
- `price-per-unit` - Price per unit in micro-STX

**Returns:** Listing ID

---

#### `cancel-listing`
Cancel an active listing.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace cancel-listing u1)
```

---

#### `create-escrow`
Create an escrow for a purchase (locks buyer funds).

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace create-escrow u1 u100)
```

**Parameters:**
- `listing-id` - ID of the listing
- `quantity` - Quantity to purchase

**Returns:** Escrow ID

**Note:** Escrows expire after 144 blocks (~24 hours)

---

#### `complete-escrow`
Complete the trade and transfer assets (callable by buyer or seller).

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace complete-escrow u1)
```

---

#### `cancel-escrow`
Cancel escrow and refund buyer (buyer can cancel anytime, anyone can cancel after expiry).

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace cancel-escrow u1)
```

---

#### `deposit-funds`
Deposit STX into marketplace balance for trading.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace deposit-funds u10000000)
```

---

#### `withdraw-funds`
Withdraw STX from marketplace balance.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace withdraw-funds u5000000)
```

---

#### `verify-asset` (Owner Only)
Mark an asset as verified.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace verify-asset u1)
```

---

#### `set-platform-fee` (Owner Only)
Set platform fee percentage (in basis points, max 10%).

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace set-platform-fee u250)
```

**Note:** 200 = 2%, 250 = 2.5%, 1000 = 10%

---

### Read-Only Functions

#### `get-asset`
Get asset details by ID.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace get-asset u1)
```

---

#### `get-listing`
Get listing details by ID.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace get-listing u1)
```

---

#### `get-escrow`
Get escrow details by ID.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace get-escrow u1)
```

---

#### `get-user-balance`
Get user's STX balance in the marketplace.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace get-user-balance tx-sender)
```

---

#### `get-asset-balance`
Get user's balance for a specific asset.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace get-asset-balance u1 tx-sender)
```

---

#### `get-platform-fee-percentage`
Get current platform fee percentage.

```clarity
(contract-call? .Industry-Agnostic-Token-Marketplace get-platform-fee-percentage)
```

---

## 🔄 Trading Flow

1. **Seller registers asset** → `register-asset()`
2. **Seller creates listing** → `create-listing()`
3. **Buyer deposits funds** → `deposit-funds()`
4. **Buyer creates escrow** → `create-escrow()` (locks buyer funds)
5. **Seller/Buyer completes trade** → `complete-escrow()` (transfers assets & releases funds)
   - OR cancel escrow → `cancel-escrow()` (refunds buyer)

## 💡 Use Cases

- **Agriculture** 🌾 - Tokenize crops, livestock, or farming equipment
- **Energy** ⚡ - Trade renewable energy credits or fuel reserves
- **Events** 🎪 - Resell event tickets or access passes
- **Manufacturing** 🏭 - Rent machine hours or production capacity
- **Real Estate** 🏠 - Fractional property ownership
- **Logistics** 📦 - Trade shipping container space

## 🔒 Security Features

- Escrow system prevents fraud
- Time-locked escrows (144 blocks expiry)
- Balance verification before trades
- Authorization checks on all transfers
- Platform fee cap at 10%

## 🛠️ Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet)

### Check Contract
```bash
clarinet check
```

### Test Contract
```bash
clarinet test
```

## 📄 Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-found | Asset/listing/escrow not found |
| u102 | err-unauthorized | User not authorized for this action |
| u103 | err-already-exists | Resource already exists |
| u104 | err-insufficient-balance | Insufficient balance for operation |
| u105 | err-listing-not-active | Listing is not active |
| u106 | err-invalid-amount | Invalid amount specified |
| u107 | err-invalid-price | Invalid price specified |
| u108 | err-escrow-locked | Escrow is locked or completed |
| u109 | err-escrow-expired | Escrow has expired |
| u110 | err-buyer-is-seller | Buyer cannot be the seller |

## 📜 License

MIT License

---

Built with ❤️ using Clarity smart contracts on Stacks blockchain
