# Smart Parking Marketplace - Decentralized Peer-to-Peer Parking Solution

A comprehensive blockchain-based parking marketplace built on the Stacks blockchain that enables property owners to monetize parking spaces and drivers to find, reserve, and pay for parking spots with integrated dispute resolution, rating systems, and automated payment processing.

## Overview

The Smart Parking Marketplace is a decentralized platform that connects parking space owners with drivers seeking parking. Built on the Stacks blockchain, it eliminates intermediaries while providing secure, transparent, and automated parking transactions.

### Key Benefits

- **Decentralized**: No central authority controls the platform
- **Transparent**: All transactions are recorded on the blockchain
- **Automated**: Smart contracts handle payments and dispute resolution
- **Secure**: Blockchain technology ensures transaction integrity
- **Cost-effective**: Low fees compared to traditional parking platforms

## Features

### For Parking Space Owners
- Register and manage parking spots
- Set dynamic pricing (hourly rates)
- Update availability status in real-time
- Receive automatic payments upon booking completion
- View earnings and booking statistics
- Manage spot maintenance periods

### For Drivers
- Search and reserve available parking spots
- Make secure payments using STX tokens
- Cancel reservations before start time
- Rate and review parking experiences
- View booking history and spending analytics
- File disputes for unsatisfactory service

### Platform Features
- Integrated rating and review system
- Dispute resolution mechanism
- Automated commission collection (5%)
- Real-time availability updates
- Comprehensive user profiles
- Platform performance analytics

## Architecture

The smart contract consists of several key components:

### Core Components
1. **Parking Spot Management**: Registration, updates, and availability tracking
2. **Booking System**: Reservation creation, completion, and cancellation
3. **Payment Processing**: Automated STX transfers with commission calculation
4. **Rating System**: Customer feedback and spot ratings
5. **Dispute Resolution**: Formal complaint and resolution process
6. **User Management**: Account profiles and activity tracking

### System Constants
- **Service Commission Rate**: 5% of each transaction
- **Minimum Hourly Rate**: 1,000 microSTX
- **Maximum Hourly Rate**: 10,000,000 microSTX
- **Booking Grace Period**: 144 blocks (~24 hours)
- **Dispute Filing Window**: 1,008 blocks (~1 week)

## Installation

### Prerequisites
- Stacks blockchain development environment
- Clarinet for local testing
- STX wallet for transactions

### Setup
1. Clone the repository
2. Install Clarinet CLI tool
3. Deploy the contract to your chosen network:

```bash
clarinet deploy --network=testnet
```

## Usage

### Registering a Parking Spot

```clarity
(contract-call? .parking-marketplace register-new-parking-spot 
  "Downtown garage, Level 2, Spot A15" 
  u5000) ;; 5000 microSTX per hour
```

### Creating a Booking

```clarity
(contract-call? .parking-marketplace create-parking-reservation 
  u1      ;; spot ID
  u1000   ;; start time (block height)
  u1006)  ;; end time (block height)
```

### Completing a Parking Session

```clarity
(contract-call? .parking-marketplace finalize-parking-session u1) ;; booking ID
```

### Submitting a Review

```clarity
(contract-call? .parking-marketplace submit-parking-spot-review 
  u1                              ;; spot ID
  u4                              ;; rating (1-5)
  (some "Great location, easy access"))  ;; optional comment
```

## API Reference

### Public Functions

#### Parking Spot Management
- `register-new-parking-spot(location, rate)` - Register a new parking spot
- `modify-parking-spot-details(spot-id, location, rate)` - Update spot information
- `update-spot-availability-status(spot-id, status)` - Change availability status

#### Booking Operations
- `create-parking-reservation(spot-id, start-time, end-time)` - Create new booking
- `finalize-parking-session(booking-id)` - Complete a parking session
- `cancel-active-reservation(booking-id)` - Cancel reservation before start

#### Rating and Reviews
- `submit-parking-spot-review(spot-id, rating, comment)` - Submit customer review

#### Dispute Management
- `file-service-dispute(booking-id, explanation)` - File a dispute claim

### Read-Only Functions

#### Information Retrieval
- `get-parking-spot-details(spot-id)` - Retrieve spot information
- `get-booking-transaction-details(booking-id)` - Get booking details
- `get-user-account-profile(principal)` - View user profile
- `calculate-spot-average-rating(spot-id)` - Get average rating
- `get-available-spots-count()` - Count available spots
- `get-marketplace-statistics()` - Platform performance metrics
- `can-customer-review-spot(customer, spot-id)` - Check review eligibility

### Administrative Functions
- `withdraw-platform-revenue(amount)` - Withdraw platform earnings
- `resolve-dispute-case(dispute-id, decision)` - Resolve customer disputes

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 401 | ERR-UNAUTHORIZED-ACCESS | Insufficient permissions for operation |
| 404 | ERR-PARKING-SPOT-NOT-FOUND | Specified parking spot does not exist |
| 409 | ERR-PARKING-SPOT-ALREADY-REGISTERED | Spot already registered in system |
| 410 | ERR-PARKING-SPOT-UNAVAILABLE | Spot not available for booking |
| 411 | ERR-INVALID-PAYMENT-AMOUNT | Payment amount outside valid range |
| 412 | ERR-BOOKING-TIME-EXPIRED | Booking time has passed |
| 413 | ERR-BOOKING-RECORD-NOT-FOUND | Booking does not exist |
| 414 | ERR-INVALID-TIME-PARAMETERS | Invalid start/end time configuration |
| 415 | ERR-INSUFFICIENT-PAYMENT-PROVIDED | Payment amount too low |
| 416 | ERR-PAYMENT-TRANSFER-FAILED | STX transfer operation failed |
| 417 | ERR-DISPUTE-DEADLINE-PASSED | Too late to file dispute |
| 418 | ERR-INVALID-STATUS-TRANSITION | Invalid status change attempt |
| 419 | ERR-DUPLICATE-RATING-ATTEMPT | Customer already rated this spot |
| 420 | ERR-INVALID-RATING-VALUE | Rating must be between 1-5 |
| 421 | ERR-INVALID-INPUT-PARAMETERS | Invalid function parameters |

## Data Structures

### Parking Spot Record
```clarity
{
  spot-owner-principal: principal,
  geographic-location-description: (string-ascii 100),
  hourly-parking-fee: uint,
  current-availability-status: uint,
  completed-bookings-count: uint,
  total-revenue-generated: uint,
  accumulated-rating-points: uint,
  total-ratings-received: uint,
  spot-creation-timestamp: uint,
  last-update-timestamp: uint
}
```

### Booking Record
```clarity
{
  associated-parking-spot-id: uint,
  customer-principal: principal,
  booking-start-timestamp: uint,
  booking-end-timestamp: uint,
  total-payment-amount: uint,
  marketplace-service-fee: uint,
  current-booking-status: uint,
  booking-creation-timestamp: uint,
  completion-timestamp: (optional uint),
  dispute-description: (optional (string-ascii 200))
}
```

### User Account Profile
```clarity
{
  owned-parking-spots-count: uint,
  completed-bookings-as-customer: uint,
  user-reputation-score: uint,
  total-earnings-as-owner: uint,
  total-spending-as-customer: uint,
  account-registration-timestamp: uint
}
```

## Security Considerations

### Access Control
- Only spot owners can modify their parking spots
- Only customers can cancel their own bookings
- Administrative functions restricted to contract deployer
- Dispute filing limited to booking participants

### Payment Security
- All payments held in contract until completion
- Automatic refunds for valid cancellations
- Commission automatically deducted and tracked
- Failed transfers return appropriate error codes

### Data Validation
- All inputs validated before processing
- Time parameters checked for logical consistency
- Rate limits enforced on pricing
- String length limits prevent data overflow

### Anti-Fraud Measures
- One rating per customer per spot
- Time-limited dispute filing window
- Booking grace period for late completion
- Comprehensive audit trail for all transactions

## Gas Optimization

The contract implements several gas optimization strategies:
- Efficient data structures using maps
- Minimal storage operations
- Batched updates where possible
- Optional parameters to reduce function calls

## Testing

Run the test suite using Clarinet:

```bash
clarinet test
```