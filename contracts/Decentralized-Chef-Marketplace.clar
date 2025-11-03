;; title: Decentralized-Chef-Marketplace

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-booking-expired (err u105))
(define-constant err-booking-confirmed (err u106))
(define-constant err-payment-released (err u107))
(define-constant err-invalid-status (err u108))
(define-constant err-time-slot-unavailable (err u109))

(define-data-var next-chef-id uint u1)
(define-data-var next-booking-id uint u1)

(define-map chefs
  { chef-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    cuisine-type: (string-ascii 32),
    price-per-hour: uint,
    rating: uint,
    total-bookings: uint,
    active: bool
  }
)

(define-map bookings
  { booking-id: uint }
  {
    chef-id: uint,
    customer: principal,
    start-time: uint,
    duration-hours: uint,
    total-amount: uint,
    status: (string-ascii 16),
    created-at: uint,
    confirmed-at: (optional uint),
    completed-at: (optional uint)
  }
)

(define-map chef-by-owner
  { owner: principal }
  { chef-id: uint }
)

(define-map escrow-balance
  { booking-id: uint }
  { amount: uint }
)

(define-map reviews
  { booking-id: uint }
  {
    customer: principal,
    chef-id: uint,
    rating: uint,
    comment: (string-ascii 256),
    created-at: uint
  }
)

(define-map chef-unavailable-slots
  { chef-id: uint, time-slot: uint }
  { is-unavailable: bool }
)

(define-read-only (get-chef (chef-id uint))
  (map-get? chefs { chef-id: chef-id })
)

(define-read-only (get-booking (booking-id uint))
  (map-get? bookings { booking-id: booking-id })
)

(define-read-only (get-chef-by-owner (owner principal))
  (map-get? chef-by-owner { owner: owner })
)

(define-read-only (get-escrow-balance (booking-id uint))
  (map-get? escrow-balance { booking-id: booking-id })
)

(define-read-only (get-review (booking-id uint))
  (map-get? reviews { booking-id: booking-id })
)

(define-read-only (get-next-chef-id)
  (var-get next-chef-id)
)

(define-read-only (get-next-booking-id)
  (var-get next-booking-id)
)

(define-read-only (is-chef-available (chef-id uint) (time-slot uint))
  (is-none (map-get? chef-unavailable-slots { chef-id: chef-id, time-slot: time-slot }))
)

(define-public (register-chef (name (string-ascii 64)) (cuisine-type (string-ascii 32)) (price-per-hour uint))
  (let
    (
      (chef-id (var-get next-chef-id))
      (existing-chef (get-chef-by-owner tx-sender))
    )
    (asserts! (is-none existing-chef) err-already-exists)
    (asserts! (> price-per-hour u0) err-invalid-amount)
    
    (map-set chefs
      { chef-id: chef-id }
      {
        owner: tx-sender,
        name: name,
        cuisine-type: cuisine-type,
        price-per-hour: price-per-hour,
        rating: u0,
        total-bookings: u0,
        active: true
      }
    )
    
    (map-set chef-by-owner
      { owner: tx-sender }
      { chef-id: chef-id }
    )
    
    (var-set next-chef-id (+ chef-id u1))
    (ok chef-id)
  )
)

(define-public (update-chef-details (name (string-ascii 64)) (cuisine-type (string-ascii 32)) (price-per-hour uint))
  (let
    (
      (chef-data (unwrap! (get-chef-by-owner tx-sender) err-not-found))
      (chef-id (get chef-id chef-data))
      (existing-chef (unwrap! (get-chef chef-id) err-not-found))
    )
    (asserts! (> price-per-hour u0) err-invalid-amount)
    
    (map-set chefs
      { chef-id: chef-id }
      (merge existing-chef {
        name: name,
        cuisine-type: cuisine-type,
        price-per-hour: price-per-hour
      })
    )
    (ok true)
  )
)

(define-public (toggle-chef-status)
  (let
    (
      (chef-data (unwrap! (get-chef-by-owner tx-sender) err-not-found))
      (chef-id (get chef-id chef-data))
      (existing-chef (unwrap! (get-chef chef-id) err-not-found))
    )
    (map-set chefs
      { chef-id: chef-id }
      (merge existing-chef {
        active: (not (get active existing-chef))
      })
    )
    (ok true)
  )
)

(define-public (create-booking (chef-id uint) (start-time uint) (duration-hours uint))
  (let
    (
      (booking-id (var-get next-booking-id))
      (chef (unwrap! (get-chef chef-id) err-not-found))
      (total-amount (* (get price-per-hour chef) duration-hours))
      (current-block burn-block-height)
    )
    (asserts! (get active chef) err-unauthorized)
    (asserts! (> duration-hours u0) err-invalid-amount)
    (asserts! (> start-time current-block) err-booking-expired)
    (asserts! (is-chef-available chef-id start-time) err-time-slot-unavailable)
    
    (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
    
    (map-set bookings
      { booking-id: booking-id }
      {
        chef-id: chef-id,
        customer: tx-sender,
        start-time: start-time,
        duration-hours: duration-hours,
        total-amount: total-amount,
        status: "pending",
        created-at: current-block,
        confirmed-at: none,
        completed-at: none
      }
    )
    
    (map-set escrow-balance
      { booking-id: booking-id }
      { amount: total-amount }
    )
    
    (var-set next-booking-id (+ booking-id u1))
    (ok booking-id)
  )
)

(define-public (confirm-booking (booking-id uint))
  (let
    (
      (booking (unwrap! (get-booking booking-id) err-not-found))
      (chef-data (unwrap! (get-chef-by-owner tx-sender) err-not-found))
      (chef-id (get chef-id chef-data))
      (current-block burn-block-height)
    )
    (asserts! (is-eq (get chef-id booking) chef-id) err-unauthorized)
    (asserts! (is-eq (get status booking) "pending") err-invalid-status)
    
    (map-set bookings
      { booking-id: booking-id }
      (merge booking {
        status: "confirmed",
        confirmed-at: (some current-block)
      })
    )
    (ok true)
  )
)

(define-public (cancel-booking (booking-id uint))
  (let
    (
      (booking (unwrap! (get-booking booking-id) err-not-found))
      (escrow (unwrap! (get-escrow-balance booking-id) err-not-found))
      (current-block burn-block-height)
    )
    (asserts! (or 
      (is-eq tx-sender (get customer booking))
      (let ((chef-data (get-chef-by-owner tx-sender)))
        (and 
          (is-some chef-data)
          (is-eq (get chef-id (unwrap-panic chef-data)) (get chef-id booking))
        )
      )
    ) err-unauthorized)
    (asserts! (not (is-eq (get status booking) "completed")) err-invalid-status)
    (asserts! (< current-block (get start-time booking)) err-booking-expired)
    
    (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get customer booking))))
    
    (map-set bookings
      { booking-id: booking-id }
      (merge booking { status: "cancelled" })
    )
    
    (map-delete escrow-balance { booking-id: booking-id })
    (ok true)
  )
)

(define-public (complete-booking (booking-id uint))
  (let
    (
      (booking (unwrap! (get-booking booking-id) err-not-found))
      (chef (unwrap! (get-chef (get chef-id booking)) err-not-found))
      (escrow (unwrap! (get-escrow-balance booking-id) err-not-found))
      (current-block burn-block-height)
    )
    (asserts! (is-eq tx-sender (get customer booking)) err-unauthorized)
    (asserts! (is-eq (get status booking) "confirmed") err-invalid-status)
    (asserts! (>= current-block (+ (get start-time booking) (get duration-hours booking))) err-booking-expired)
    
    (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get owner chef))))
    
    (map-set bookings
      { booking-id: booking-id }
      (merge booking {
        status: "completed",
        completed-at: (some current-block)
      })
    )
    
    (map-set chefs
      { chef-id: (get chef-id booking) }
      (merge chef {
        total-bookings: (+ (get total-bookings chef) u1)
      })
    )
    
    (map-delete escrow-balance { booking-id: booking-id })
    (ok true)
  )
)

(define-public (dispute-booking (booking-id uint))
  (let
    (
      (booking (unwrap! (get-booking booking-id) err-not-found))
      (escrow (unwrap! (get-escrow-balance booking-id) err-not-found))
      (current-block burn-block-height)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq (get status booking) "completed")) err-invalid-status)
    
    (let ((refund-amount (/ (get amount escrow) u2)))
      (try! (as-contract (stx-transfer? refund-amount tx-sender (get customer booking))))
      (let ((chef (unwrap! (get-chef (get chef-id booking)) err-not-found)))
        (try! (as-contract (stx-transfer? refund-amount tx-sender (get owner chef))))
      )
    )
    
    (map-set bookings
      { booking-id: booking-id }
      (merge booking { status: "disputed" })
    )
    
    (map-delete escrow-balance { booking-id: booking-id })
    (ok true)
  )
)

(define-public (submit-review (booking-id uint) (rating uint) (comment (string-ascii 256)))
  (let
    (
      (booking (unwrap! (get-booking booking-id) err-not-found))
      (chef (unwrap! (get-chef (get chef-id booking)) err-not-found))
      (current-block burn-block-height)
    )
    (asserts! (is-eq tx-sender (get customer booking)) err-unauthorized)
    (asserts! (is-eq (get status booking) "completed") err-invalid-status)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-amount)
    
    (map-set reviews
      { booking-id: booking-id }
      {
        customer: tx-sender,
        chef-id: (get chef-id booking),
        rating: rating,
        comment: comment,
        created-at: current-block
      }
    )
    
    (let
      (
        (total-bookings (get total-bookings chef))
        (current-rating (get rating chef))
        (new-rating (if (is-eq current-rating u0)
          rating
          (/ (+ (* current-rating total-bookings) rating) (+ total-bookings u1))
        ))
      )
      (map-set chefs
        { chef-id: (get chef-id booking) }
        (merge chef { rating: new-rating })
      )
    )
    (ok true)
  )
)

(define-public (emergency-withdraw (booking-id uint))
  (let
    (
      (booking (unwrap! (get-booking booking-id) err-not-found))
      (escrow (unwrap! (get-escrow-balance booking-id) err-not-found))
      (current-block burn-block-height)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (try! (as-contract (stx-transfer? (get amount escrow) tx-sender contract-owner)))
    
    (map-set bookings
      { booking-id: booking-id }
      (merge booking { status: "withdrawn" })
    )
    
    (map-delete escrow-balance { booking-id: booking-id })
    (ok true)
  )
)

(define-public (mark-time-unavailable (time-slot uint))
  (let
    (
      (chef-data (unwrap! (get-chef-by-owner tx-sender) err-not-found))
      (chef-id (get chef-id chef-data))
    )
    (map-set chef-unavailable-slots
      { chef-id: chef-id, time-slot: time-slot }
      { is-unavailable: true }
    )
    (ok true)
  )
)

(define-public (mark-time-available (time-slot uint))
  (let
    (
      (chef-data (unwrap! (get-chef-by-owner tx-sender) err-not-found))
      (chef-id (get chef-id chef-data))
    )
    (map-delete chef-unavailable-slots { chef-id: chef-id, time-slot: time-slot })
    (ok true)
  )
)
