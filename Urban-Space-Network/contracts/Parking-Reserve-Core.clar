;; Smart Parking Marketplace - Decentralized Peer-to-Peer Parking Solution Smart Contract
;; Description: A comprehensive blockchain-based parking marketplace enabling property owners to monetize 
;; parking spaces and drivers to find, reserve, and pay for parking spots with integrated dispute resolution,
;; rating systems, and automated payment processing.

;; SYSTEM CONFIGURATION & ERROR DEFINITIONS

;; Core system settings
(define-constant contract-administrator tx-sender)
(define-constant service-commission-rate u5) ;; 5% marketplace commission
(define-constant minimum-hourly-rate u1000) ;; Minimum rate in microSTX
(define-constant maximum-hourly-rate u10000000) ;; Maximum rate in microSTX
(define-constant booking-grace-period-blocks u144) ;; ~24 hours for late completion
(define-constant dispute-filing-window-blocks u1008) ;; ~1 week dispute window
(define-constant maximum-parking-spot-identifier u999999)
(define-constant maximum-booking-identifier u999999)
(define-constant maximum-dispute-case-identifier u999999)

;; System error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u401))
(define-constant ERR-PARKING-SPOT-NOT-FOUND (err u404))
(define-constant ERR-PARKING-SPOT-ALREADY-REGISTERED (err u409))
(define-constant ERR-PARKING-SPOT-UNAVAILABLE (err u410))
(define-constant ERR-INVALID-PAYMENT-AMOUNT (err u411))
(define-constant ERR-BOOKING-TIME-EXPIRED (err u412))
(define-constant ERR-BOOKING-RECORD-NOT-FOUND (err u413))
(define-constant ERR-INVALID-TIME-PARAMETERS (err u414))
(define-constant ERR-INSUFFICIENT-PAYMENT-PROVIDED (err u415))
(define-constant ERR-PAYMENT-TRANSFER-FAILED (err u416))
(define-constant ERR-DISPUTE-DEADLINE-PASSED (err u417))
(define-constant ERR-INVALID-STATUS-TRANSITION (err u418))
(define-constant ERR-DUPLICATE-RATING-ATTEMPT (err u419))
(define-constant ERR-INVALID-RATING-VALUE (err u420))
(define-constant ERR-INVALID-INPUT-PARAMETERS (err u421))

;; ENUMERATION CONSTANTS

;; Parking spot availability states
(define-constant spot-status-available u0)
(define-constant spot-status-reserved u1)
(define-constant spot-status-currently-occupied u2)
(define-constant spot-status-under-maintenance u3)

;; Booking lifecycle states
(define-constant booking-status-active u0)
(define-constant booking-status-successfully-completed u1)
(define-constant booking-status-cancelled-by-user u2)
(define-constant booking-status-under-dispute u3)

;; DATA STRUCTURE DEFINITIONS

;; Comprehensive parking spot registry
(define-map registered-parking-spots
  { parking-spot-identifier: uint }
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
)

;; Detailed booking transaction records
(define-map parking-booking-records
  { booking-transaction-identifier: uint }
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
)

;; User account and activity profiles
(define-map marketplace-user-accounts
  { user-wallet-principal: principal }
  {
    owned-parking-spots-count: uint,
    completed-bookings-as-customer: uint,
    user-reputation-score: uint,
    total-earnings-as-owner: uint,
    total-spending-as-customer: uint,
    account-registration-timestamp: uint
  }
)

;; Customer feedback and rating system
(define-map parking-spot-customer-reviews
  { reviewing-customer: principal, reviewed-spot-id: uint }
  { 
    assigned-rating-score: uint, 
    optional-written-feedback: (optional (string-ascii 200)) 
  }
)

;; Dispute resolution case management
(define-map marketplace-dispute-cases
  { dispute-case-identifier: uint }
  {
    disputed-booking-id: uint,
    dispute-initiator-principal: principal,
    dispute-explanation: (string-ascii 200),
    case-resolution-status: uint,
    administrative-resolution: (optional (string-ascii 200)),
    case-opening-timestamp: uint,
    case-closure-timestamp: (optional uint)
  }
)

;; SYSTEM STATE VARIABLES

(define-data-var next-available-spot-id uint u1)
(define-data-var next-available-booking-id uint u1)
(define-data-var next-available-dispute-id uint u1)
(define-data-var total-registered-parking-spots uint u0)
(define-data-var total-completed-bookings uint u0)
(define-data-var accumulated-platform-revenue uint u0)

;; INPUT VALIDATION UTILITY FUNCTIONS

;; Validate parking spot identifier range
(define-private (is-valid-parking-spot-identifier (spot-identifier uint))
  (and (> spot-identifier u0) (<= spot-identifier maximum-parking-spot-identifier))
)

;; Validate booking transaction identifier range
(define-private (is-valid-booking-identifier (booking-identifier uint))
  (and (> booking-identifier u0) (<= booking-identifier maximum-booking-identifier))
)

;; Validate dispute case identifier range
(define-private (is-valid-dispute-case-identifier (dispute-identifier uint))
  (and (> dispute-identifier u0) (<= dispute-identifier maximum-dispute-case-identifier))
)

;; Validate location description content
(define-private (is-valid-location-description (location-text (string-ascii 100)))
  (> (len location-text) u0)
)

;; Validate customer rating value
(define-private (is-valid-customer-rating (rating-value uint))
  (and (>= rating-value u1) (<= rating-value u5))
)

;; Validate spot availability status
(define-private (is-valid-spot-status (status-value uint))
  (<= status-value spot-status-under-maintenance)
)

;; Validate textual reason content
(define-private (is-valid-textual-reason (reason-text (string-ascii 200)))
  (> (len reason-text) u0)
)

;; Validate optional comment content
(define-private (is-valid-optional-comment (comment-text (optional (string-ascii 200))))
  (match comment-text
    provided-comment (> (len provided-comment) u0)
    true
  )
)

;; BUSINESS LOGIC UTILITY FUNCTIONS

;; Calculate marketplace commission from payment
(define-private (calculate-service-commission (payment-amount uint))
  (/ (* payment-amount service-commission-rate) u100)
)

;; Get current blockchain timestamp
(define-private (get-current-blockchain-time)
  block-height
)

;; Validate booking time parameters
(define-private (are-valid-booking-times (start-time uint) (end-time uint))
  (and 
    (> end-time start-time)
    (>= start-time (get-current-blockchain-time))
  )
)

;; Check if booking has exceeded grace period
(define-private (has-booking-exceeded-grace-period (booking-identifier uint))
  (match (map-get? parking-booking-records { booking-transaction-identifier: booking-identifier })
    booking-details
    (let ((current-time (get-current-blockchain-time)))
      (and 
        (is-eq (get current-booking-status booking-details) booking-status-active)
        (> current-time (+ (get booking-end-timestamp booking-details) booking-grace-period-blocks))
      )
    )
    true
  )
)

;; PARKING SPOT MANAGEMENT OPERATIONS

;; Register new parking spot in marketplace
(define-public (register-new-parking-spot 
  (location-description (string-ascii 100)) 
  (proposed-hourly-rate uint)
)
  (let (
    (assigned-spot-id (var-get next-available-spot-id))
    (registration-timestamp (get-current-blockchain-time))
  )
    ;; Validate input parameters
    (asserts! (is-valid-location-description location-description) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! 
      (and 
        (>= proposed-hourly-rate minimum-hourly-rate) 
        (<= proposed-hourly-rate maximum-hourly-rate)
      ) 
      ERR-INVALID-PAYMENT-AMOUNT
    )
    
    ;; Create parking spot registry entry
    (map-set registered-parking-spots
      { parking-spot-identifier: assigned-spot-id }
      {
        spot-owner-principal: tx-sender,
        geographic-location-description: location-description,
        hourly-parking-fee: proposed-hourly-rate,
        current-availability-status: spot-status-available,
        completed-bookings-count: u0,
        total-revenue-generated: u0,
        accumulated-rating-points: u0,
        total-ratings-received: u0,
        spot-creation-timestamp: registration-timestamp,
        last-update-timestamp: registration-timestamp
      }
    )
    
    ;; Update or create user account profile
    (match (map-get? marketplace-user-accounts { user-wallet-principal: tx-sender })
      existing-user-profile
      (map-set marketplace-user-accounts
        { user-wallet-principal: tx-sender }
        (merge existing-user-profile { 
          owned-parking-spots-count: (+ (get owned-parking-spots-count existing-user-profile) u1) 
        })
      )
      ;; Initialize new user profile
      (map-set marketplace-user-accounts
        { user-wallet-principal: tx-sender }
        {
          owned-parking-spots-count: u1,
          completed-bookings-as-customer: u0,
          user-reputation-score: u100,
          total-earnings-as-owner: u0,
          total-spending-as-customer: u0,
          account-registration-timestamp: registration-timestamp
        }
      )
    )
    
    ;; Update system counters
    (var-set next-available-spot-id (+ assigned-spot-id u1))
    (var-set total-registered-parking-spots (+ (var-get total-registered-parking-spots) u1))
    
    (ok assigned-spot-id)
  )
)

;; Update existing parking spot configuration
(define-public (modify-parking-spot-details 
  (target-spot-id uint) 
  (updated-location (optional (string-ascii 100)))
  (updated-hourly-rate (optional uint))
)
  (begin
    ;; Validate spot identifier
    (asserts! (is-valid-parking-spot-identifier target-spot-id) ERR-INVALID-INPUT-PARAMETERS)
    
    (match (map-get? registered-parking-spots { parking-spot-identifier: target-spot-id })
      spot-details
      (begin
        (asserts! (is-eq (get spot-owner-principal spot-details) tx-sender) ERR-UNAUTHORIZED-ACCESS)
        
        (let (
          (final-location (default-to (get geographic-location-description spot-details) updated-location))
          (final-rate (default-to (get hourly-parking-fee spot-details) updated-hourly-rate))
        )
          ;; Validate updated values
          (asserts! (is-valid-location-description final-location) ERR-INVALID-INPUT-PARAMETERS)
          (asserts! 
            (and 
              (>= final-rate minimum-hourly-rate) 
              (<= final-rate maximum-hourly-rate)
            ) 
            ERR-INVALID-PAYMENT-AMOUNT
          )
          
          (map-set registered-parking-spots
            { parking-spot-identifier: target-spot-id }
            (merge spot-details {
              geographic-location-description: final-location,
              hourly-parking-fee: final-rate,
              last-update-timestamp: (get-current-blockchain-time)
            })
          )
          (ok true)
        )
      )
      ERR-PARKING-SPOT-NOT-FOUND
    )
  )
)

;; Update parking spot availability status
(define-public (update-spot-availability-status (target-spot-id uint) (new-status-value uint))
  (begin
    ;; Validate parameters
    (asserts! (is-valid-parking-spot-identifier target-spot-id) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (is-valid-spot-status new-status-value) ERR-INVALID-STATUS-TRANSITION)
    
    (match (map-get? registered-parking-spots { parking-spot-identifier: target-spot-id })
      spot-details
      (begin
        (asserts! (is-eq (get spot-owner-principal spot-details) tx-sender) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set registered-parking-spots
          { parking-spot-identifier: target-spot-id }
          (merge spot-details {
            current-availability-status: new-status-value,
            last-update-timestamp: (get-current-blockchain-time)
          })
        )
        (ok true)
      )
      ERR-PARKING-SPOT-NOT-FOUND
    )
  )
)

;; BOOKING MANAGEMENT OPERATIONS

;; Create new parking reservation
(define-public (create-parking-reservation 
  (desired-spot-id uint) 
  (reservation-start-time uint) 
  (reservation-end-time uint)
)
  (let (
    (assigned-booking-id (var-get next-available-booking-id))
    (booking-creation-time (get-current-blockchain-time))
  )
    ;; Validate booking parameters
    (asserts! (is-valid-parking-spot-identifier desired-spot-id) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (are-valid-booking-times reservation-start-time reservation-end-time) ERR-INVALID-TIME-PARAMETERS)
    
    (match (map-get? registered-parking-spots { parking-spot-identifier: desired-spot-id })
      target-spot-details
      (let (
        (booking-duration-hours (/ (- reservation-end-time reservation-start-time) u6)) ;; 6 blocks per hour
        (calculated-total-cost (* (get hourly-parking-fee target-spot-details) booking-duration-hours))
        (calculated-service-fee (calculate-service-commission calculated-total-cost))
        (owner-payment-amount (- calculated-total-cost calculated-service-fee))
      )
        (asserts! (is-eq (get current-availability-status target-spot-details) spot-status-available) ERR-PARKING-SPOT-UNAVAILABLE)
        (asserts! (>= calculated-total-cost minimum-hourly-rate) ERR-INVALID-PAYMENT-AMOUNT)
        
        ;; Process customer payment
        (try! (stx-transfer? calculated-total-cost tx-sender (as-contract tx-sender)))
        
        ;; Create booking record
        (map-set parking-booking-records
          { booking-transaction-identifier: assigned-booking-id }
          {
            associated-parking-spot-id: desired-spot-id,
            customer-principal: tx-sender,
            booking-start-timestamp: reservation-start-time,
            booking-end-timestamp: reservation-end-time,
            total-payment-amount: calculated-total-cost,
            marketplace-service-fee: calculated-service-fee,
            current-booking-status: booking-status-active,
            booking-creation-timestamp: booking-creation-time,
            completion-timestamp: none,
            dispute-description: none
          }
        )
        
        ;; Update spot status and statistics
        (map-set registered-parking-spots
          { parking-spot-identifier: desired-spot-id }
          (merge target-spot-details {
            current-availability-status: spot-status-reserved,
            completed-bookings-count: (+ (get completed-bookings-count target-spot-details) u1),
            last-update-timestamp: booking-creation-time
          })
        )
        
        ;; Update customer profile
        (match (map-get? marketplace-user-accounts { user-wallet-principal: tx-sender })
          existing-customer-profile
          (map-set marketplace-user-accounts
            { user-wallet-principal: tx-sender }
            (merge existing-customer-profile { 
              completed-bookings-as-customer: (+ (get completed-bookings-as-customer existing-customer-profile) u1),
              total-spending-as-customer: (+ (get total-spending-as-customer existing-customer-profile) calculated-total-cost)
            })
          )
          ;; Create new customer profile
          (map-set marketplace-user-accounts
            { user-wallet-principal: tx-sender }
            {
              owned-parking-spots-count: u0,
              completed-bookings-as-customer: u1,
              user-reputation-score: u100,
              total-earnings-as-owner: u0,
              total-spending-as-customer: calculated-total-cost,
              account-registration-timestamp: booking-creation-time
            }
          )
        )
        
        ;; Update system statistics
        (var-set next-available-booking-id (+ assigned-booking-id u1))
        (var-set total-completed-bookings (+ (var-get total-completed-bookings) u1))
        
        (ok assigned-booking-id)
      )
      ERR-PARKING-SPOT-NOT-FOUND
    )
  )
)

;; Finalize completed parking session
(define-public (finalize-parking-session (target-booking-id uint))
  (begin
    ;; Validate booking identifier
    (asserts! (is-valid-booking-identifier target-booking-id) ERR-INVALID-INPUT-PARAMETERS)
    
    (match (map-get? parking-booking-records { booking-transaction-identifier: target-booking-id })
      booking-details
      (match (map-get? registered-parking-spots { parking-spot-identifier: (get associated-parking-spot-id booking-details) })
        associated-spot
        (let (
          (session-completion-time (get-current-blockchain-time))
          (spot-owner-payment (- (get total-payment-amount booking-details) (get marketplace-service-fee booking-details)))
        )
          (asserts! 
            (or 
              (is-eq tx-sender (get customer-principal booking-details))
              (is-eq tx-sender (get spot-owner-principal associated-spot))
            ) 
            ERR-UNAUTHORIZED-ACCESS
          )
          (asserts! (is-eq (get current-booking-status booking-details) booking-status-active) ERR-INVALID-STATUS-TRANSITION)
          (asserts! (>= session-completion-time (get booking-start-timestamp booking-details)) ERR-INVALID-TIME-PARAMETERS)
          
          ;; Transfer payment to spot owner
          (try! (as-contract (stx-transfer? spot-owner-payment tx-sender (get spot-owner-principal associated-spot))))
          
          ;; Update platform revenue
          (var-set accumulated-platform-revenue (+ (var-get accumulated-platform-revenue) (get marketplace-service-fee booking-details)))
          
          ;; Update booking status
          (map-set parking-booking-records
            { booking-transaction-identifier: target-booking-id }
            (merge booking-details {
              current-booking-status: booking-status-successfully-completed,
              completion-timestamp: (some session-completion-time)
            })
          )
          
          ;; Update spot availability and revenue
          (map-set registered-parking-spots
            { parking-spot-identifier: (get associated-parking-spot-id booking-details) }
            (merge associated-spot {
              current-availability-status: spot-status-available,
              total-revenue-generated: (+ (get total-revenue-generated associated-spot) spot-owner-payment),
              last-update-timestamp: session-completion-time
            })
          )
          
          ;; Update spot owner earnings
          (match (map-get? marketplace-user-accounts { user-wallet-principal: (get spot-owner-principal associated-spot) })
            owner-profile
            (map-set marketplace-user-accounts
              { user-wallet-principal: (get spot-owner-principal associated-spot) }
              (merge owner-profile {
                total-earnings-as-owner: (+ (get total-earnings-as-owner owner-profile) spot-owner-payment)
              })
            )
            false ;; Should not occur if spot exists
          )
          
          (ok true)
        )
        ERR-PARKING-SPOT-NOT-FOUND
      )
      ERR-BOOKING-RECORD-NOT-FOUND
    )
  )
)

;; Cancel active reservation before start time
(define-public (cancel-active-reservation (target-booking-id uint))
  (begin
    ;; Validate booking identifier
    (asserts! (is-valid-booking-identifier target-booking-id) ERR-INVALID-INPUT-PARAMETERS)
    
    (match (map-get? parking-booking-records { booking-transaction-identifier: target-booking-id })
      booking-details
      (match (map-get? registered-parking-spots { parking-spot-identifier: (get associated-parking-spot-id booking-details) })
        associated-spot
        (let ((cancellation-timestamp (get-current-blockchain-time)))
          (asserts! (is-eq tx-sender (get customer-principal booking-details)) ERR-UNAUTHORIZED-ACCESS)
          (asserts! (is-eq (get current-booking-status booking-details) booking-status-active) ERR-INVALID-STATUS-TRANSITION)
          (asserts! (< cancellation-timestamp (get booking-start-timestamp booking-details)) ERR-INVALID-TIME-PARAMETERS)
          
          ;; Process refund with cancellation fee
          (let ((refund-amount (- (get total-payment-amount booking-details) (calculate-service-commission (get total-payment-amount booking-details)))))
            (try! (as-contract (stx-transfer? refund-amount tx-sender (get customer-principal booking-details))))
          )
          
          ;; Update booking status
          (map-set parking-booking-records
            { booking-transaction-identifier: target-booking-id }
            (merge booking-details { current-booking-status: booking-status-cancelled-by-user })
          )
          
          ;; Restore spot availability
          (map-set registered-parking-spots
            { parking-spot-identifier: (get associated-parking-spot-id booking-details) }
            (merge associated-spot {
              current-availability-status: spot-status-available,
              last-update-timestamp: cancellation-timestamp
            })
          )
          
          (ok true)
        )
        ERR-PARKING-SPOT-NOT-FOUND
      )
      ERR-BOOKING-RECORD-NOT-FOUND
    )
  )
)

;; CUSTOMER FEEDBACK AND RATING SYSTEM

;; Submit customer review for parking experience
(define-public (submit-parking-spot-review 
  (reviewed-spot-id uint) 
  (assigned-rating uint) 
  (written-feedback (optional (string-ascii 200)))
)
  (begin
    ;; Validate review parameters
    (asserts! (is-valid-parking-spot-identifier reviewed-spot-id) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (is-valid-customer-rating assigned-rating) ERR-INVALID-RATING-VALUE)
    (asserts! (is-valid-optional-comment written-feedback) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! 
      (is-none (map-get? parking-spot-customer-reviews { reviewing-customer: tx-sender, reviewed-spot-id: reviewed-spot-id })) 
      ERR-DUPLICATE-RATING-ATTEMPT
    )
    
    (match (map-get? registered-parking-spots { parking-spot-identifier: reviewed-spot-id })
      target-spot
      (begin
        ;; Store customer review
        (map-set parking-spot-customer-reviews
          { reviewing-customer: tx-sender, reviewed-spot-id: reviewed-spot-id }
          { assigned-rating-score: assigned-rating, optional-written-feedback: written-feedback }
        )
        
        ;; Update spot rating statistics
        (let (
          (updated-rating-sum (+ (get accumulated-rating-points target-spot) assigned-rating))
          (updated-rating-count (+ (get total-ratings-received target-spot) u1))
        )
          (map-set registered-parking-spots
            { parking-spot-identifier: reviewed-spot-id }
            (merge target-spot {
              accumulated-rating-points: updated-rating-sum,
              total-ratings-received: updated-rating-count,
              last-update-timestamp: (get-current-blockchain-time)
            })
          )
        )
        
        (ok true)
      )
      ERR-PARKING-SPOT-NOT-FOUND
    )
  )
)

;; DISPUTE RESOLUTION SYSTEM

;; File dispute against parking service
(define-public (file-service-dispute 
  (disputed-booking-id uint) 
  (dispute-explanation (string-ascii 200))
)
  (begin
    ;; Validate dispute parameters
    (asserts! (is-valid-booking-identifier disputed-booking-id) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (is-valid-textual-reason dispute-explanation) ERR-INVALID-INPUT-PARAMETERS)
    
    (match (map-get? parking-booking-records { booking-transaction-identifier: disputed-booking-id })
      target-booking
      (let (
        (assigned-dispute-id (var-get next-available-dispute-id))
        (dispute-filing-time (get-current-blockchain-time))
      )
        (asserts! (is-eq tx-sender (get customer-principal target-booking)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! 
          (< dispute-filing-time (+ (get booking-end-timestamp target-booking) dispute-filing-window-blocks))
          ERR-DISPUTE-DEADLINE-PASSED
        )
        
        ;; Create dispute case record
        (map-set marketplace-dispute-cases
          { dispute-case-identifier: assigned-dispute-id }
          {
            disputed-booking-id: disputed-booking-id,
            dispute-initiator-principal: tx-sender,
            dispute-explanation: dispute-explanation,
            case-resolution-status: u0, ;; Open status
            administrative-resolution: none,
            case-opening-timestamp: dispute-filing-time,
            case-closure-timestamp: none
          }
        )
        
        ;; Update booking dispute status
        (map-set parking-booking-records
          { booking-transaction-identifier: disputed-booking-id }
          (merge target-booking {
            current-booking-status: booking-status-under-dispute,
            dispute-description: (some dispute-explanation)
          })
        )
        
        (var-set next-available-dispute-id (+ assigned-dispute-id u1))
        (ok assigned-dispute-id)
      )
      ERR-BOOKING-RECORD-NOT-FOUND
    )
  )
)

;; PUBLIC QUERY FUNCTIONS

;; Retrieve parking spot information
(define-read-only (get-parking-spot-details (spot-identifier uint))
  (map-get? registered-parking-spots { parking-spot-identifier: spot-identifier })
)

;; Retrieve booking transaction details
(define-read-only (get-booking-transaction-details (booking-identifier uint))
  (map-get? parking-booking-records { booking-transaction-identifier: booking-identifier })
)

;; Retrieve user account profile
(define-read-only (get-user-account-profile (user-principal principal))
  (map-get? marketplace-user-accounts { user-wallet-principal: user-principal })
)

;; Calculate average spot rating
(define-read-only (calculate-spot-average-rating (spot-identifier uint))
  (match (map-get? registered-parking-spots { parking-spot-identifier: spot-identifier })
    spot-details
    (if (> (get total-ratings-received spot-details) u0)
      (some (/ (get accumulated-rating-points spot-details) (get total-ratings-received spot-details)))
      none
    )
    none
  )
)

;; Get count of available parking spots
(define-read-only (get-available-spots-count)
  (var-get total-registered-parking-spots) ;; Simplified implementation
)

;; Retrieve platform performance statistics
(define-read-only (get-marketplace-statistics)
  {
    total-registered-spots: (var-get total-registered-parking-spots),
    total-completed-transactions: (var-get total-completed-bookings),
    accumulated-platform-earnings: (var-get accumulated-platform-revenue)
  }
)

;; Check customer review eligibility
(define-read-only (can-customer-review-spot (customer-principal principal) (spot-identifier uint))
  (is-none (map-get? parking-spot-customer-reviews { reviewing-customer: customer-principal, reviewed-spot-id: spot-identifier }))
)

;; ADMINISTRATIVE FUNCTIONS

;; Withdraw accumulated platform revenue
(define-public (withdraw-platform-revenue (withdrawal-amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= withdrawal-amount (var-get accumulated-platform-revenue)) ERR-INSUFFICIENT-PAYMENT-PROVIDED)
    
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender contract-administrator)))
    (var-set accumulated-platform-revenue (- (var-get accumulated-platform-revenue) withdrawal-amount))
    (ok true)
  )
)

;; Administrative dispute resolution
(define-public (resolve-dispute-case 
  (dispute-case-id uint) 
  (administrative-decision (string-ascii 200))
)
  (begin
    ;; Validate administrative access and parameters
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-dispute-case-identifier dispute-case-id) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (> (len administrative-decision) u0) ERR-INVALID-INPUT-PARAMETERS)
    
    (match (map-get? marketplace-dispute-cases { dispute-case-identifier: dispute-case-id })
      dispute-details
      (begin
        (map-set marketplace-dispute-cases
          { dispute-case-identifier: dispute-case-id }
          (merge dispute-details {
            case-resolution-status: u1, ;; Resolved status
            administrative-resolution: (some administrative-decision),
            case-closure-timestamp: (some (get-current-blockchain-time))
          })
        )
        (ok true)
      )
      (err u404)
    )
  )
)