# 🌾 Local Farmers' Market Token Exchange

A Clarity smart contract for tracking purchases and vendor contributions in local farmers' markets using an on-chain token system.

## 🎯 Features

- 🏪 **Vendor Registration**: Vendors can register with name and location
- 💰 **Token System**: FarmToken (FARM) for market transactions
- 🛒 **Purchase Tracking**: On-chain record of all market purchases
- 📊 **Sales Analytics**: Track vendor earnings and market statistics
- 🎁 **Customer Rewards**: Contract owner can reward loyal customers
- ⚡ **Bulk Operations**: Reward multiple customers at once

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks blockchain environment

### Installation
```bash
git clone <repository-url>
cd Local-Farmers--Market-Token-Exchange
clarinet console
```

## 📝 Usage

### For Vendors 🏪

**Register as a vendor:**
```clarity
(contract-call? .Local-Farmers--Market-Token-Exchange register-vendor "Fresh Produce Co" "Downtown Market Stall 12")
```

**Deactivate your stall:**
```clarity
(contract-call? .Local-Farmers--Market-Token-Exchange deactivate-vendor)
```

### For Customers 🛒

**Make a purchase:**
```clarity
(contract-call? .Local-Farmers--Market-Token-Exchange make-purchase 'ST1VENDOR123 u50 "Organic Tomatoes 2kg")
```

**Check your balance:**
```clarity
(contract-call? .Local-Farmers--Market-Token-Exchange get-balance tx-sender)
```

### For Market Organizers 👥

**Reward customers:**
```clarity
(contract-call? .Local-Farmers--Market-Token-Exchange reward-customer 'ST1CUSTOMER123 u100)
```

**View market statistics:**
```clarity
(contract-call? .Local-Farmers--Market-Token-Exchange get-market-stats)
```

## 🔧 Functions

| Function | Description | Access |
|----------|-------------|---------|
| `register-vendor` | Register as a market vendor | Public |
| `make-purchase` | Record a purchase transaction | Public |
| `transfer` | Transfer tokens between accounts | Public |
| `reward-customer` | Mint tokens for loyal customers | Owner only |
| `get-balance` | Check token balance | Read-only |
| `get-vendor-info` | Get vendor details | Read-only |
| `get-market-stats` | View market statistics | Read-only |

## 💡 Token Economics

- **Initial Supply**: 1,000,000 FARM tokens
- **Rewards**: Configurable by market organizer
- **Transfers**: Direct peer-to-peer token transfers
- **Purchases**: Tokens flow from customers to vendors

## 🏗️ Contract Structure

- **Token Management**: Standard SIP-010 compatible functions
- **Vendor Registry**: On-chain vendor database
- **Purchase History**: Immutable transaction records
- **Access Control**: Owner-restricted administrative functions

## 📈 Getting Started

1. Deploy the contract to Stacks testnet
2. Mint initial tokens to market participants
3. Vendors register using `register-vendor`
4. Customers receive tokens through rewards
5. Track all purchases on-chain

---

*Built with ❤️ for local farmers' markets using Clarity smart contracts*
