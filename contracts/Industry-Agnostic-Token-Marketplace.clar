;; title: Industry-Agnostic-Token-Marketplace

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-listing-not-active (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-invalid-price (err u107))
(define-constant err-escrow-locked (err u108))
(define-constant err-escrow-expired (err u109))
(define-constant err-buyer-is-seller (err u110))

(define-data-var asset-nonce uint u0)
(define-data-var listing-nonce uint u0)
(define-data-var escrow-nonce uint u0)
(define-data-var platform-fee-percentage uint u200)

(define-map assets
  { asset-id: uint }
  {
    owner: principal,
    asset-type: (string-ascii 50),
    description: (string-utf8 256),
    quantity: uint,
    unit: (string-ascii 20),
    created-at: uint,
    verified: bool
  }
)

(define-map listings
  { listing-id: uint }
  {
    seller: principal,
    asset-id: uint,
    quantity: uint,
    price-per-unit: uint,
    active: bool,
    created-at: uint
  }
)

(define-map escrows
  { escrow-id: uint }
  {
    buyer: principal,
    seller: principal,
    listing-id: uint,
    quantity: uint,
    total-amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    expires-at: uint
  }
)

(define-map user-balances
  { user: principal }
  { balance: uint }
)

(define-map asset-balances
  { asset-id: uint, owner: principal }
  { quantity: uint }
)

(define-read-only (get-asset (asset-id uint))
  (map-get? assets { asset-id: asset-id })
)

(define-read-only (get-listing (listing-id uint))
  (map-get? listings { listing-id: listing-id })
)

(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrows { escrow-id: escrow-id })
)

(define-read-only (get-user-balance (user principal))
  (default-to { balance: u0 } (map-get? user-balances { user: user }))
)

(define-read-only (get-asset-balance (asset-id uint) (owner principal))
  (default-to { quantity: u0 } (map-get? asset-balances { asset-id: asset-id, owner: owner }))
)

(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (get-asset-nonce)
  (ok (var-get asset-nonce))
)

(define-read-only (get-listing-nonce)
  (ok (var-get listing-nonce))
)

(define-read-only (get-escrow-nonce)
  (ok (var-get escrow-nonce))
)

(define-public (register-asset (asset-type (string-ascii 50)) (description (string-utf8 256)) (quantity uint) (unit (string-ascii 20)))
  (let
    (
      (new-asset-id (+ (var-get asset-nonce) u1))
    )
    (asserts! (> quantity u0) err-invalid-amount)
    (map-set assets
      { asset-id: new-asset-id }
      {
        owner: tx-sender,
        asset-type: asset-type,
        description: description,
        quantity: quantity,
        unit: unit,
        created-at: burn-block-height,
        verified: false
      }
    )
    (map-set asset-balances
      { asset-id: new-asset-id, owner: tx-sender }
      { quantity: quantity }
    )
    (var-set asset-nonce new-asset-id)
    (ok new-asset-id)
  )
)

(define-public (transfer-asset (asset-id uint) (quantity uint) (recipient principal))
  (let
    (
      (sender-balance (get quantity (get-asset-balance asset-id tx-sender)))
      (recipient-balance (get quantity (get-asset-balance asset-id recipient)))
    )
    (asserts! (>= sender-balance quantity) err-insufficient-balance)
    (asserts! (> quantity u0) err-invalid-amount)
    (map-set asset-balances
      { asset-id: asset-id, owner: tx-sender }
      { quantity: (- sender-balance quantity) }
    )
    (map-set asset-balances
      { asset-id: asset-id, owner: recipient }
      { quantity: (+ recipient-balance quantity) }
    )
    (ok true)
  )
)

(define-public (create-listing (asset-id uint) (quantity uint) (price-per-unit uint))
  (let
    (
      (asset (unwrap! (get-asset asset-id) err-not-found))
      (seller-balance (get quantity (get-asset-balance asset-id tx-sender)))
      (new-listing-id (+ (var-get listing-nonce) u1))
    )
    (asserts! (>= seller-balance quantity) err-insufficient-balance)
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (> price-per-unit u0) err-invalid-price)
    (map-set listings
      { listing-id: new-listing-id }
      {
        seller: tx-sender,
        asset-id: asset-id,
        quantity: quantity,
        price-per-unit: price-per-unit,
        active: true,
        created-at: burn-block-height
      }
    )
    (var-set listing-nonce new-listing-id)
    (ok new-listing-id)
  )
)

(define-public (cancel-listing (listing-id uint))
  (let
    (
      (listing (unwrap! (get-listing listing-id) err-not-found))
    )
    (asserts! (is-eq (get seller listing) tx-sender) err-unauthorized)
    (asserts! (get active listing) err-listing-not-active)
    (map-set listings
      { listing-id: listing-id }
      (merge listing { active: false })
    )
    (ok true)
  )
)

(define-public (create-escrow (listing-id uint) (quantity uint))
  (let
    (
      (listing (unwrap! (get-listing listing-id) err-not-found))
      (seller (get seller listing))
      (asset-id (get asset-id listing))
      (price-per-unit (get price-per-unit listing))
      (total-amount (* quantity price-per-unit))
      (buyer-balance (get balance (get-user-balance tx-sender)))
      (seller-asset-balance (get quantity (get-asset-balance asset-id seller)))
      (new-escrow-id (+ (var-get escrow-nonce) u1))
    )
    (asserts! (get active listing) err-listing-not-active)
    (asserts! (not (is-eq tx-sender seller)) err-buyer-is-seller)
    (asserts! (>= (get quantity listing) quantity) err-insufficient-balance)
    (asserts! (>= seller-asset-balance quantity) err-insufficient-balance)
    (asserts! (>= buyer-balance total-amount) err-insufficient-balance)
    (asserts! (> quantity u0) err-invalid-amount)
    (map-set user-balances
      { user: tx-sender }
      { balance: (- buyer-balance total-amount) }
    )
    (map-set escrows
      { escrow-id: new-escrow-id }
      {
        buyer: tx-sender,
        seller: seller,
        listing-id: listing-id,
        quantity: quantity,
        total-amount: total-amount,
        status: "pending",
        created-at: burn-block-height,
        expires-at: (+ burn-block-height u144)
      }
    )
    (var-set escrow-nonce new-escrow-id)
    (ok new-escrow-id)
  )
)

(define-public (complete-escrow (escrow-id uint))
  (let
    (
      (escrow (unwrap! (get-escrow escrow-id) err-not-found))
      (listing (unwrap! (get-listing (get listing-id escrow)) err-not-found))
      (seller (get seller escrow))
      (buyer (get buyer escrow))
      (asset-id (get asset-id listing))
      (quantity (get quantity escrow))
      (total-amount (get total-amount escrow))
      (platform-fee (/ (* total-amount (var-get platform-fee-percentage)) u10000))
      (seller-amount (- total-amount platform-fee))
      (seller-balance (get balance (get-user-balance seller)))
      (seller-asset-balance (get quantity (get-asset-balance asset-id seller)))
      (buyer-asset-balance (get quantity (get-asset-balance asset-id buyer)))
    )
    (asserts! (is-eq (get status escrow) "pending") err-escrow-locked)
    (asserts! (or (is-eq tx-sender seller) (is-eq tx-sender buyer)) err-unauthorized)
    (asserts! (< burn-block-height (get expires-at escrow)) err-escrow-expired)
    (asserts! (>= seller-asset-balance quantity) err-insufficient-balance)
    (map-set asset-balances
      { asset-id: asset-id, owner: seller }
      { quantity: (- seller-asset-balance quantity) }
    )
    (map-set asset-balances
      { asset-id: asset-id, owner: buyer }
      { quantity: (+ buyer-asset-balance quantity) }
    )
    (map-set user-balances
      { user: seller }
      { balance: (+ seller-balance seller-amount) }
    )
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow { status: "completed" })
    )
    (ok true)
  )
)

(define-public (cancel-escrow (escrow-id uint))
  (let
    (
      (escrow (unwrap! (get-escrow escrow-id) err-not-found))
      (buyer (get buyer escrow))
      (total-amount (get total-amount escrow))
      (buyer-balance (get balance (get-user-balance buyer)))
    )
    (asserts! (is-eq (get status escrow) "pending") err-escrow-locked)
    (asserts! (or (is-eq tx-sender buyer) (>= burn-block-height (get expires-at escrow))) err-unauthorized)
    (map-set user-balances
      { user: buyer }
      { balance: (+ buyer-balance total-amount) }
    )
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow { status: "cancelled" })
    )
    (ok true)
  )
)

(define-public (deposit-funds (amount uint))
  (let
    (
      (current-balance (get balance (get-user-balance tx-sender)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set user-balances
      { user: tx-sender }
      { balance: (+ current-balance amount) }
    )
    (ok true)
  )
)

(define-public (withdraw-funds (amount uint))
  (let
    (
      (current-balance (get balance (get-user-balance tx-sender)))
    )
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (map-set user-balances
      { user: tx-sender }
      { balance: (- current-balance amount) }
    )
    (ok true)
  )
)

(define-public (verify-asset (asset-id uint))
  (let
    (
      (asset (unwrap! (get-asset asset-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set assets
      { asset-id: asset-id }
      (merge asset { verified: true })
    )
    (ok true)
  )
)

(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-private (register-single-asset (asset-data {asset-type: (string-ascii 50), description: (string-utf8 256), quantity: uint, unit: (string-ascii 20)}) (acc (response (list 100 uint) uint)))
  (match acc
    success-list
      (match (register-asset (get asset-type asset-data) (get description asset-data) (get quantity asset-data) (get unit asset-data))
        new-asset-id (ok (unwrap-panic (as-max-len? (append success-list new-asset-id) u100)))
        error-val (err error-val)
      )
    error-val (err error-val)
  )
)

(define-public (batch-register-assets (assets-list (list 100 {asset-type: (string-ascii 50), description: (string-utf8 256), quantity: uint, unit: (string-ascii 20)})))
  (fold register-single-asset assets-list (ok (list)))
)
