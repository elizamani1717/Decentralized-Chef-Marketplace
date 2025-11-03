# 👨‍🍳 Decentralized Chef Marketplace

A blockchain-based marketplace connecting independent chefs and caterers with customers through secure escrow payments and on-chain bookings.

## 🎯 Features

- **👤 Chef Registration**: Independent chefs can register with their cuisine type and hourly rates
- **📅 Booking System**: Customers can book chefs for specific time slots with escrow protection
- **💰 Secure Escrow**: Payments are held in smart contract until service completion
- **⭐ Rating System**: Customers can rate and review chefs after completed bookings
- **🛡️ Dispute Resolution**: Built-in dispute handling with fair resolution mechanisms
- **🔄 Flexible Management**: Chefs can manage their availability and booking confirmations

## 🚀 Quick Start

### Chef Registration
```clarity
(contract-call? .Decentralized-Chef-Marketplace register-chef 
  "Maria's Italian Kitchen" 
  "Italian" 
  u50) ;; 50 STX per hour
```

### Create a Booking
```clarity
(contract-call? .Decentralized-Chef-Marketplace create-booking 
  u1        ;; chef-id
  u1000     ;; start-time (block height)
  u4)       ;; duration in hours
```

### Confirm Booking (Chef)
```clarity
(contract-call? .Decentralized-Chef-Marketplace confirm-booking u1)
```

### Complete Booking (Customer)
```clarity
(contract-call? .Decentralized-Chef-Marketplace complete-booking u1)
```

### Submit Review
```clarity
(contract-call? .Decentralized-Chef-Marketplace submit-review 
  u1                    ;; booking-id
  u5                    ;; rating (1-5)
  "Excellent service!") ;; comment
```

## 📋 Contract Functions

### 👨‍🍳 Chef Management
- `register-chef` - Register as a new chef
- `update-chef-details` - Update chef profile information
- `toggle-chef-status` - Enable/disable availability

### 📅 Booking Operations
- `create-booking` - Create a new booking with escrow payment
- `confirm-booking` - Chef confirms the booking
- `cancel-booking` - Cancel booking before start time
- `complete-booking` - Mark booking as completed and release payment

### ⭐ Reviews & Ratings
- `submit-review` - Submit rating and review after completion

### 🛡️ Admin Functions
- `dispute-booking` - Handle disputes (contract owner only)
- `emergency-withdraw` - Emergency fund withdrawal (contract owner only)

## 🔍 Read-Only Functions

- `get-chef` - Get chef details by ID
- `get-booking` - Get booking details by ID
- `get-chef-by-owner` - Find chef ID by owner principal
- `get-escrow-balance` - Check escrow amount for booking
- `get-review` - Get review for specific booking

## 💡 Usage Examples

### 🧑‍💼 For Chefs

1. **Register Your Services** 🍽️
   ```clarity
   (contract-call? .Decentralized-Chef-Marketplace register-chef 
     "Sarah's Vegan Delights" 
     "Vegan" 
     u75)
   ```

2. **Update Your Profile** ✏️
   ```clarity
   (contract-call? .Decentralized-Chef-Marketplace update-chef-details
     "Sarah's Premium Vegan Cuisine"
     "Gourmet Vegan"
     u90)
   ```

3. **Manage Availability** 🔄
   ```clarity
   (contract-call? .Decentralized-Chef-Marketplace toggle-chef-status)
   ```

### 🛍️ For Customers

1. **Browse Available Chefs** 👀
   ```clarity
   (contract-call? .Decentralized-Chef-Marketplace get-chef u1)
   ```

2. **Book a Chef** 📞
   ```clarity
   ;; Books chef #2 for 6 hours starting at block 2000
   (contract-call? .Decentralized-Chef-Marketplace create-booking u2 u2000 u6)
   ```

3. **Complete & Review** ✅
   ```clarity
   ;; After service is complete
   (contract-call? .Decentralized-Chef-Marketplace complete-booking u1)
   (contract-call? .Decentralized-Chef-Marketplace submit-review 
     u1 u4 "Great food, timely service!")
   ```

## 🔒 Security Features

- **Escrow Protection**: Funds locked until service completion
- **Time-based Constraints**: Bookings have start/end time validations
- **Role-based Access**: Only authorized parties can perform specific actions
- **Dispute Resolution**: Fair resolution mechanism for conflicts

## ⚡ Smart Contract Details

- **Language**: Clarity
- **Network**: Stacks Blockchain
- **Contract Size**: 200+ lines of production-ready code
- **Gas Optimized**: Efficient data structures and minimal storage

## 🏗️ Development

Built with Clarinet for local development and testing.

### Run Tests
```bash
clarinet check
clarinet test
```

## 📝 License

MIT License - Build amazing chef experiences! 🚀👨‍🍳
