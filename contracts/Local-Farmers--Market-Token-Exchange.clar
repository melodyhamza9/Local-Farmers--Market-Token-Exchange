(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-vendor-not-found (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-registered (err u104))
(define-constant err-not-registered (err u105))

(define-constant err-invalid-rating (err u106))
(define-constant err-no-purchase-history (err u107))
(define-constant err-rating-exists (err u108))

(define-constant err-already-disputed (err u109))
(define-constant err-not-in-escrow (err u110))
(define-constant err-unauthorized-resolution (err u111))
(define-constant err-invalid-dispute-status (err u112))

(define-constant err-insufficient-stake (err u113))
(define-constant err-subscription-active (err u114))
(define-constant err-lock-period-active (err u115))

(define-data-var token-name (string-ascii 32) "FarmToken")
(define-data-var token-symbol (string-ascii 10) "FARM")
(define-data-var total-supply uint u0)

(define-map token-balances principal uint)
(define-map vendors principal {
  name: (string-ascii 50),
  location: (string-ascii 100),
  registered-at: uint,
  total-earned: uint,
  active: bool
})

(define-map purchases uint {
  buyer: principal,
  vendor: principal,
  amount: uint,
  timestamp: uint,
  product: (string-ascii 100)
})

(define-map vendor-sales principal uint)
(define-data-var next-purchase-id uint u1)

(define-read-only (get-name)
  (ok (var-get token-name)))

(define-read-only (get-symbol)
  (ok (var-get token-symbol)))

(define-read-only (get-total-supply)
  (ok (var-get total-supply)))

(define-read-only (get-balance (who principal))
  (default-to u0 (map-get? token-balances who)))

(define-read-only (get-vendor-info (vendor principal))
  (map-get? vendors vendor))

(define-read-only (get-purchase (purchase-id uint))
  (map-get? purchases purchase-id))

(define-read-only (get-vendor-sales (vendor principal))
  (default-to u0 (map-get? vendor-sales vendor)))

(define-private (set-balance (who principal) (amount uint))
  (map-set token-balances who amount))

(define-public (transfer (amount uint) (from principal) (to principal))
  (let ((sender-balance (get-balance from)))
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (set-balance from (- sender-balance amount))
    (set-balance to (+ (get-balance to) amount))
    (ok true)))

(define-public (mint (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (set-balance recipient (+ (get-balance recipient) amount))
    (var-set total-supply (+ (var-get total-supply) amount))
    (ok true)))

(define-public (register-vendor (name (string-ascii 50)) (location (string-ascii 100)))
  (let ((vendor-exists (is-some (map-get? vendors tx-sender))))
    (asserts! (not vendor-exists) err-already-registered)
    (map-set vendors tx-sender {
      name: name,
      location: location,
      registered-at: stacks-block-height,
      total-earned: u0,
      active: true
    })
    (ok true)))

(define-public (deactivate-vendor)
  (let ((vendor-info (unwrap! (map-get? vendors tx-sender) err-vendor-not-found)))
    (map-set vendors tx-sender (merge vendor-info { active: false }))
    (ok true)))

(define-public (reactivate-vendor)
  (let ((vendor-info (unwrap! (map-get? vendors tx-sender) err-vendor-not-found)))
    (map-set vendors tx-sender (merge vendor-info { active: true }))
    (ok true)))

(define-public (make-purchase (vendor principal) (amount uint) (product (string-ascii 100)))
  (let (
    (vendor-info (unwrap! (map-get? vendors vendor) err-vendor-not-found))
    (buyer-balance (get-balance tx-sender))
    (purchase-id (var-get next-purchase-id))
  )
    (asserts! (get active vendor-info) err-vendor-not-found)
    (asserts! (>= buyer-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (transfer amount tx-sender vendor))
    
    (map-set purchases purchase-id {
      buyer: tx-sender,
      vendor: vendor,
      amount: amount,
      timestamp: stacks-block-height,
      product: product
    })
    
    (map-set vendors vendor (merge vendor-info { 
      total-earned: (+ (get total-earned vendor-info) amount) 
    }))
    
    (map-set vendor-sales vendor (+ (get-vendor-sales vendor) amount))
    (var-set next-purchase-id (+ purchase-id u1))
    
    (ok purchase-id)))

(define-public (reward-customer (customer principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (mint customer amount))
    (ok true)))

(define-public (bulk-reward (recipients (list 20 principal)) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (ok (map reward-single recipients))))

(define-private (reward-single (recipient principal))
  (begin
    (set-balance recipient (+ (get-balance recipient) u10))
    (var-set total-supply (+ (var-get total-supply) u10))
    true))

(define-read-only (get-purchase-history (buyer principal))
  (filter is-buyer-purchase (list 
    { id: u1, purchase: (get-purchase u1) }
    { id: u2, purchase: (get-purchase u2) }
    { id: u3, purchase: (get-purchase u3) }
    { id: u4, purchase: (get-purchase u4) }
    { id: u5, purchase: (get-purchase u5) }
    { id: u6, purchase: (get-purchase u6) }
    { id: u7, purchase: (get-purchase u7) }
    { id: u8, purchase: (get-purchase u8) }
    { id: u9, purchase: (get-purchase u9) }
    { id: u10, purchase: (get-purchase u10) }
  )))

(define-private (is-buyer-purchase (item { id: uint, purchase: (optional { buyer: principal, vendor: principal, amount: uint, timestamp: uint, product: (string-ascii 100) }) }))
  (match (get purchase item)
    purchase-data (is-eq (get buyer purchase-data) tx-sender)
    false))

(define-read-only (get-market-stats)
  (ok {
    total-vendors: u0,
    total-purchases: (- (var-get next-purchase-id) u1),
    total-tokens: (var-get total-supply),
    current-block: stacks-block-height
  }))

(define-public (emergency-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok true)))



(define-map vendor-ratings { vendor: principal, customer: principal } {
  rating: uint,
  timestamp: uint,
  purchase-id: uint
})

(define-map vendor-rating-stats principal {
  total-ratings: uint,
  rating-sum: uint,
  average-rating: uint
})

(define-private (has-purchased-from (customer principal) (vendor principal))
  (let ((purchase-count u0))
    (fold check-purchase-match 
      (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) 
      { customer: customer, vendor: vendor, found: false })))

(define-private (check-purchase-match (purchase-id uint) (acc { customer: principal, vendor: principal, found: bool }))
  (if (get found acc)
    acc
    (match (map-get? purchases purchase-id)
      purchase-data 
        (if (and (is-eq (get buyer purchase-data) (get customer acc))
                 (is-eq (get vendor purchase-data) (get vendor acc)))
          (merge acc { found: true })
          acc)
      acc)))

(define-public (rate-vendor (vendor principal) (rating uint) (purchase-id uint))
  (let (
    (rating-key { vendor: vendor, customer: tx-sender })
    (existing-rating (map-get? vendor-ratings rating-key))
    (purchase-data (unwrap! (map-get? purchases purchase-id) err-no-purchase-history))
    (vendor-stats (default-to { total-ratings: u0, rating-sum: u0, average-rating: u0 } 
                               (map-get? vendor-rating-stats vendor)))
  )
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (is-none existing-rating) err-rating-exists)
    (asserts! (is-eq (get buyer purchase-data) tx-sender) err-no-purchase-history)
    (asserts! (is-eq (get vendor purchase-data) vendor) err-no-purchase-history)
    
    (map-set vendor-ratings rating-key {
      rating: rating,
      timestamp: stacks-block-height,
      purchase-id: purchase-id
    })
    
    (let (
      (new-total (+ (get total-ratings vendor-stats) u1))
      (new-sum (+ (get rating-sum vendor-stats) rating))
      (new-average (/ new-sum new-total))
    )
      (map-set vendor-rating-stats vendor {
        total-ratings: new-total,
        rating-sum: new-sum,
        average-rating: new-average
      }))
    
    (ok rating)))

(define-read-only (get-vendor-rating (vendor principal))
  (map-get? vendor-rating-stats vendor))

(define-read-only (get-customer-rating (vendor principal) (customer principal))
  (map-get? vendor-ratings { vendor: vendor, customer: customer }))

(define-read-only (get-vendor-reputation (vendor principal))
  (let ((stats (map-get? vendor-rating-stats vendor)))
    (match stats
      rating-data (ok {
        average: (get average-rating rating-data),
        total: (get total-ratings rating-data),
        reputation-score: (* (get average-rating rating-data) 
                           (if (<= (get total-ratings rating-data) u10) 
                               (get total-ratings rating-data) 
                               u10))
      })
      (ok { average: u0, total: u0, reputation-score: u0 }))))


(define-map escrow-purchases uint {
  buyer: principal,
  vendor: principal,
  amount: uint,
  product: (string-ascii 100),
  timestamp: uint,
  in-escrow: bool
})

(define-map disputes uint {
  purchase-id: uint,
  reason: (string-ascii 200),
  filed-at: uint,
  vendor-response: (optional (string-ascii 200)),
  resolved: bool,
  resolution: (optional (string-ascii 10))
})

(define-data-var next-escrow-id uint u1)

(define-public (purchase-with-escrow (vendor principal) (amount uint) (product (string-ascii 100)))
  (let (
    (vendor-info (unwrap! (map-get? vendors vendor) err-vendor-not-found))
    (buyer-balance (get-balance tx-sender))
    (escrow-id (var-get next-escrow-id))
  )
    (asserts! (get active vendor-info) err-vendor-not-found)
    (asserts! (>= buyer-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    
    (set-balance tx-sender (- buyer-balance amount))
    
    (map-set escrow-purchases escrow-id {
      buyer: tx-sender,
      vendor: vendor,
      amount: amount,
      product: product,
      timestamp: stacks-block-height,
      in-escrow: true
    })
    
    (var-set next-escrow-id (+ escrow-id u1))
    (ok escrow-id)))

(define-public (file-dispute (escrow-id uint) (reason (string-ascii 200)))
  (let ((escrow-data (unwrap! (map-get? escrow-purchases escrow-id) err-not-in-escrow)))
    (asserts! (is-eq (get buyer escrow-data) tx-sender) err-unauthorized-resolution)
    (asserts! (get in-escrow escrow-data) err-not-in-escrow)
    (asserts! (is-none (map-get? disputes escrow-id)) err-already-disputed)
    
    (map-set disputes escrow-id {
      purchase-id: escrow-id,
      reason: reason,
      filed-at: stacks-block-height,
      vendor-response: none,
      resolved: false,
      resolution: none
    })
    (ok true)))

(define-public (respond-to-dispute (escrow-id uint) (response (string-ascii 200)))
  (let (
    (escrow-data (unwrap! (map-get? escrow-purchases escrow-id) err-not-in-escrow))
    (dispute-data (unwrap! (map-get? disputes escrow-id) err-invalid-dispute-status))
  )
    (asserts! (is-eq (get vendor escrow-data) tx-sender) err-unauthorized-resolution)
    (asserts! (not (get resolved dispute-data)) err-invalid-dispute-status)
    
    (map-set disputes escrow-id (merge dispute-data { vendor-response: (some response) }))
    (ok true)))

(define-public (resolve-dispute (escrow-id uint) (favor-buyer bool))
  (let (
    (escrow-data (unwrap! (map-get? escrow-purchases escrow-id) err-not-in-escrow))
    (dispute-data (unwrap! (map-get? disputes escrow-id) err-invalid-dispute-status))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get in-escrow escrow-data) err-not-in-escrow)
    (asserts! (not (get resolved dispute-data)) err-invalid-dispute-status)
    
    (if favor-buyer
      (set-balance (get buyer escrow-data) (+ (get-balance (get buyer escrow-data)) (get amount escrow-data)))
      (set-balance (get vendor escrow-data) (+ (get-balance (get vendor escrow-data)) (get amount escrow-data))))
    
    (map-set escrow-purchases escrow-id (merge escrow-data { in-escrow: false }))
    (map-set disputes escrow-id (merge dispute-data { 
      resolved: true, 
      resolution: (some (if favor-buyer "buyer" "vendor"))
    }))
    (ok true)))

(define-read-only (get-escrow-purchase (escrow-id uint))
  (map-get? escrow-purchases escrow-id))

(define-read-only (get-dispute (escrow-id uint))
  (map-get? disputes escrow-id))

(define-map vendor-subscriptions principal {
  staked-amount: uint,
  tier: (string-ascii 10),
  locked-until: uint,
  started-at: uint
})

(define-public (stake-for-tier (amount uint) (lock-days uint))
  (let (
    (vendor-info (unwrap! (map-get? vendors tx-sender) err-not-registered))
    (current-balance (get-balance tx-sender))
    (existing-sub (map-get? vendor-subscriptions tx-sender))
    (tier (if (>= amount u1000) "gold" (if (>= amount u500) "silver" "bronze")))
    (lock-blocks (if (is-eq lock-days u90) u12960 (if (is-eq lock-days u60) u8640 u4320)))
  )
    (asserts! (is-none existing-sub) err-subscription-active)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (asserts! (>= amount u100) err-insufficient-stake)
    (asserts! (or (is-eq lock-days u30) (or (is-eq lock-days u60) (is-eq lock-days u90))) err-invalid-amount)
    
    (set-balance tx-sender (- current-balance amount))
    (map-set vendor-subscriptions tx-sender {
      staked-amount: amount,
      tier: tier,
      locked-until: (+ stacks-block-height lock-blocks),
      started-at: stacks-block-height
    })
    (ok tier)))

(define-public (unstake-subscription)
  (let (
    (sub-data (unwrap! (map-get? vendor-subscriptions tx-sender) err-not-registered))
    (staked-amount (get staked-amount sub-data))
    (locked-until (get locked-until sub-data))
  )
    (asserts! (>= stacks-block-height locked-until) err-lock-period-active)
    
    (set-balance tx-sender (+ (get-balance tx-sender) staked-amount))
    (map-delete vendor-subscriptions tx-sender)
    (ok staked-amount)))

(define-read-only (get-vendor-subscription (vendor principal))
  (map-get? vendor-subscriptions vendor))

(define-read-only (get-vendor-tier (vendor principal))
  (match (map-get? vendor-subscriptions vendor)
    sub-data (ok (get tier sub-data))
    (ok "none")))

(define-read-only (is-subscription-active (vendor principal))
  (match (map-get? vendor-subscriptions vendor)
    sub-data (ok (< stacks-block-height (get locked-until sub-data)))
    (ok false)))
