(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-vendor-not-found (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-registered (err u104))
(define-constant err-not-registered (err u105))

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


