;; Smart Reusable School Uniform Exchange Platform
;; A decentralized marketplace for trading quality-verified school uniforms as NFTs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-listed (err u103))
(define-constant err-not-available (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-quality (err u106))
(define-constant err-invalid-price (err u107))
(define-constant err-self-exchange (err u108))
(define-constant err-already-exists (err u109))
(define-constant err-transfer-failed (err u110))
(define-constant err-invalid-size (err u111))
(define-constant err-dispute-active (err u112))
(define-constant err-listing-inactive (err u113))
(define-constant err-offer-expired (err u114))

(define-constant platform-fee-percentage u2) ;; 2% platform fee
(define-constant quality-min u0)
(define-constant quality-max u100)

;; Data Variables
(define-data-var uniform-id-nonce uint u0)
(define-data-var listing-id-nonce uint u0)
(define-data-var exchange-offer-id-nonce uint u0)
(define-data-var total-uniforms-minted uint u0)
(define-data-var total-transactions uint u0)
(define-data-var platform-earnings uint u0)

;; Data Maps
(define-map uniforms
  uint
  {
    owner: principal,
    school-name: (string-ascii 100),
    item-type: (string-ascii 50),
    color: (string-ascii 30),
    size: (string-ascii 20),
    quality-score: uint,
    mint-block: uint,
    last-transfer-block: uint,
    verified: bool,
    total-owners: uint,
    is-active: bool
  }
)

(define-map uniform-metadata
  uint
  {
    material: (string-ascii 50),
    manufacturer: (string-ascii 100),
    year-produced: uint,
    care-instructions: (string-ascii 200),
    original-price: uint
  }
)

(define-map listings
  uint
  {
    uniform-id: uint,
    seller: principal,
    price: uint,
    listed-at-block: uint,
    is-active: bool,
    accepts-exchanges: bool,
    minimum-quality-for-exchange: uint
  }
)

(define-map exchange-offers
  uint
  {
    offering-uniform-id: uint,
    requesting-uniform-id: uint,
    offerer: principal,
    recipient: principal,
    additional-stx: uint,
    status: (string-ascii 20),
    created-at-block: uint,
    expires-at-block: uint
  }
)

(define-map user-profiles
  principal
  {
    total-sales: uint,
    total-purchases: uint,
    total-exchanges: uint,
    reputation-score: uint,
    joined-at-block: uint,
    is-verified: bool
  }
)

(define-map quality-disputes
  uint
  {
    uniform-id: uint,
    disputer: principal,
    claimed-quality: uint,
    actual-quality: uint,
    status: (string-ascii 20),
    created-at-block: uint,
    resolved-at-block: uint
  }
)

(define-map escrow-holds
  uint
  {
    holder: principal,
    amount: uint,
    uniform-id: uint,
    release-block: uint,
    is-released: bool
  }
)

(define-map uniform-ownership-history
  { uniform-id: uint, index: uint }
  {
    owner: principal,
    acquired-at-block: uint,
    transferred-at-block: uint,
    price-paid: uint
  }
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount platform-fee-percentage) u100)
)

(define-private (increment-uniform-nonce)
  (let ((current-id (var-get uniform-id-nonce)))
    (var-set uniform-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (increment-listing-nonce)
  (let ((current-id (var-get listing-id-nonce)))
    (var-set listing-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (increment-exchange-nonce)
  (let ((current-id (var-get exchange-offer-id-nonce)))
    (var-set exchange-offer-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (get-or-create-profile (user principal))
  (match (map-get? user-profiles user)
    profile profile
    {
      total-sales: u0,
      total-purchases: u0,
      total-exchanges: u0,
      reputation-score: u50,
      joined-at-block: stacks-block-height,
      is-verified: false
    }
  )
)

(define-private (update-ownership-history (uniform-id uint) (new-owner principal) (price uint))
  (let
    (
      (uniform (unwrap! (map-get? uniforms uniform-id) false))
      (history-index (get total-owners uniform))
    )
    (map-set uniform-ownership-history
      { uniform-id: uniform-id, index: history-index }
      {
        owner: new-owner,
        acquired-at-block: stacks-block-height,
        transferred-at-block: u0,
        price-paid: price
      }
    )
    true
  )
)

;; Read-only Functions
(define-read-only (get-uniform (uniform-id uint))
  (map-get? uniforms uniform-id)
)

(define-read-only (get-uniform-metadata (uniform-id uint))
  (map-get? uniform-metadata uniform-id)
)

(define-read-only (get-listing (listing-id uint))
  (map-get? listings listing-id)
)

(define-read-only (get-exchange-offer (offer-id uint))
  (map-get? exchange-offers offer-id)
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

(define-read-only (get-quality-dispute (dispute-id uint))
  (map-get? quality-disputes dispute-id)
)

(define-read-only (get-platform-stats)
  {
    total-uniforms: (var-get total-uniforms-minted),
    total-transactions: (var-get total-transactions),
    platform-earnings: (var-get platform-earnings),
    current-uniform-nonce: (var-get uniform-id-nonce),
    current-listing-nonce: (var-get listing-id-nonce)
  }
)

(define-read-only (get-ownership-history (uniform-id uint) (index uint))
  (map-get? uniform-ownership-history { uniform-id: uniform-id, index: index })
)

(define-read-only (is-uniform-owner (uniform-id uint) (user principal))
  (match (map-get? uniforms uniform-id)
    uniform (is-eq (get owner uniform) user)
    false
  )
)

(define-read-only (calculate-sale-proceeds (price uint))
  (let
    (
      (fee (calculate-platform-fee price))
      (seller-amount (- price fee))
    )
    { fee: fee, seller-receives: seller-amount }
  )
)

;; Public Functions

;; Mint a new uniform NFT
(define-public (mint-uniform 
    (school-name (string-ascii 100))
    (item-type (string-ascii 50))
    (color (string-ascii 30))
    (size (string-ascii 20))
    (quality-score uint)
  )
  (let
    (
      (new-uniform-id (increment-uniform-nonce))
      (caller tx-sender)
    )
    (asserts! (and (>= quality-score quality-min) (<= quality-score quality-max)) err-invalid-quality)
    
    (map-set uniforms new-uniform-id
      {
        owner: caller,
        school-name: school-name,
        item-type: item-type,
        color: color,
        size: size,
        quality-score: quality-score,
        mint-block: stacks-block-height,
        last-transfer-block: stacks-block-height,
        verified: false,
        total-owners: u1,
        is-active: true
      }
    )
    
    (update-ownership-history new-uniform-id caller u0)
    (var-set total-uniforms-minted (+ (var-get total-uniforms-minted) u1))
    
    (ok new-uniform-id)
  )
)

;; Set detailed metadata for a uniform
(define-public (set-uniform-metadata
    (uniform-id uint)
    (material (string-ascii 50))
    (manufacturer (string-ascii 100))
    (year-produced uint)
    (care-instructions (string-ascii 200))
    (original-price uint)
  )
  (let
    (
      (uniform (unwrap! (map-get? uniforms uniform-id) err-not-found))
    )
    (asserts! (is-eq (get owner uniform) tx-sender) err-unauthorized)
    
    (map-set uniform-metadata uniform-id
      {
        material: material,
        manufacturer: manufacturer,
        year-produced: year-produced,
        care-instructions: care-instructions,
        original-price: original-price
      }
    )
    (ok true)
  )
)

;; Create a marketplace listing
(define-public (create-listing
    (uniform-id uint)
    (price uint)
    (accepts-exchanges bool)
  )
  (let
    (
      (uniform (unwrap! (map-get? uniforms uniform-id) err-not-found))
      (new-listing-id (increment-listing-nonce))
    )
    (asserts! (is-eq (get owner uniform) tx-sender) err-unauthorized)
    (asserts! (get is-active uniform) err-not-available)
    (asserts! (> price u0) err-invalid-price)
    
    (map-set listings new-listing-id
      {
        uniform-id: uniform-id,
        seller: tx-sender,
        price: price,
        listed-at-block: stacks-block-height,
        is-active: true,
        accepts-exchanges: accepts-exchanges,
        minimum-quality-for-exchange: (get quality-score uniform)
      }
    )
    
    (ok new-listing-id)
  )
)

;; Purchase a listed uniform
(define-public (purchase-uniform (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings listing-id) err-not-found))
      (uniform-id (get uniform-id listing))
      (uniform (unwrap! (map-get? uniforms uniform-id) err-not-found))
      (seller (get seller listing))
      (price (get price listing))
      (fee (calculate-platform-fee price))
      (seller-amount (- price fee))
      (buyer tx-sender)
      (buyer-profile (get-or-create-profile buyer))
      (seller-profile (get-or-create-profile seller))
    )
    (asserts! (get is-active listing) err-listing-inactive)
    (asserts! (not (is-eq buyer seller)) err-self-exchange)
    (asserts! (get is-active uniform) err-not-available)
    
    ;; Transfer STX from buyer to seller
    (unwrap! (stx-transfer? seller-amount buyer seller) err-transfer-failed)
    
    ;; Transfer platform fee
    (unwrap! (stx-transfer? fee buyer contract-owner) err-transfer-failed)
    
    ;; Update uniform ownership
    (map-set uniforms uniform-id
      (merge uniform {
        owner: buyer,
        last-transfer-block: stacks-block-height,
        total-owners: (+ (get total-owners uniform) u1)
      })
    )
    
    ;; Deactivate listing
    (map-set listings listing-id (merge listing { is-active: false }))
    
    ;; Update profiles
    (map-set user-profiles buyer
      (merge buyer-profile { total-purchases: (+ (get total-purchases buyer-profile) u1) })
    )
    (map-set user-profiles seller
      (merge seller-profile { total-sales: (+ (get total-sales seller-profile) u1) })
    )
    
    ;; Update history
    (update-ownership-history uniform-id buyer price)
    
    ;; Update platform stats
    (var-set total-transactions (+ (var-get total-transactions) u1))
    (var-set platform-earnings (+ (var-get platform-earnings) fee))
    
    (ok true)
  )
)

;; Create an exchange offer
(define-public (create-exchange-offer
    (offering-uniform-id uint)
    (requesting-uniform-id uint)
    (additional-stx uint)
  )
  (let
    (
      (offering-uniform (unwrap! (map-get? uniforms offering-uniform-id) err-not-found))
      (requesting-uniform (unwrap! (map-get? uniforms requesting-uniform-id) err-not-found))
      (new-offer-id (increment-exchange-nonce))
      (offerer tx-sender)
      (recipient (get owner requesting-uniform))
    )
    (asserts! (is-eq (get owner offering-uniform) offerer) err-unauthorized)
    (asserts! (not (is-eq offerer recipient)) err-self-exchange)
    (asserts! (get is-active offering-uniform) err-not-available)
    (asserts! (get is-active requesting-uniform) err-not-available)
    
    (map-set exchange-offers new-offer-id
      {
        offering-uniform-id: offering-uniform-id,
        requesting-uniform-id: requesting-uniform-id,
        offerer: offerer,
        recipient: recipient,
        additional-stx: additional-stx,
        status: "pending",
        created-at-block: stacks-block-height,
        expires-at-block: (+ stacks-block-height u1440) ;; Expires in ~10 days
      }
    )
    
    (ok new-offer-id)
  )
)

;; Accept an exchange offer
(define-public (accept-exchange-offer (offer-id uint))
  (let
    (
      (offer (unwrap! (map-get? exchange-offers offer-id) err-not-found))
      (offering-uniform-id (get offering-uniform-id offer))
      (requesting-uniform-id (get requesting-uniform-id offer))
      (offering-uniform (unwrap! (map-get? uniforms offering-uniform-id) err-not-found))
      (requesting-uniform (unwrap! (map-get? uniforms requesting-uniform-id) err-not-found))
      (offerer (get offerer offer))
      (recipient (get recipient offer))
      (additional-stx (get additional-stx offer))
      (offerer-profile (get-or-create-profile offerer))
      (recipient-profile (get-or-create-profile recipient))
    )
    (asserts! (is-eq tx-sender recipient) err-unauthorized)
    (asserts! (is-eq (get status offer) "pending") err-not-available)
    (asserts! (< stacks-block-height (get expires-at-block offer)) err-offer-expired)
    
    ;; Transfer additional STX if applicable
    (if (> additional-stx u0)
      (unwrap! (stx-transfer? additional-stx offerer recipient) err-transfer-failed)
      true
    )
    
    ;; Swap uniform ownership
    (map-set uniforms offering-uniform-id
      (merge offering-uniform {
        owner: recipient,
        last-transfer-block: stacks-block-height,
        total-owners: (+ (get total-owners offering-uniform) u1)
      })
    )
    
    (map-set uniforms requesting-uniform-id
      (merge requesting-uniform {
        owner: offerer,
        last-transfer-block: stacks-block-height,
        total-owners: (+ (get total-owners requesting-uniform) u1)
      })
    )
    
    ;; Update offer status
    (map-set exchange-offers offer-id (merge offer { status: "completed" }))
    
    ;; Update profiles
    (map-set user-profiles offerer
      (merge offerer-profile { total-exchanges: (+ (get total-exchanges offerer-profile) u1) })
    )
    (map-set user-profiles recipient
      (merge recipient-profile { total-exchanges: (+ (get total-exchanges recipient-profile) u1) })
    )
    
    ;; Update history for both uniforms
    (update-ownership-history offering-uniform-id recipient additional-stx)
    (update-ownership-history requesting-uniform-id offerer u0)
    
    ;; Update stats
    (var-set total-transactions (+ (var-get total-transactions) u2))
    
    (ok true)
  )
)

;; Reject an exchange offer
(define-public (reject-exchange-offer (offer-id uint))
  (let
    (
      (offer (unwrap! (map-get? exchange-offers offer-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get recipient offer)) err-unauthorized)
    (asserts! (is-eq (get status offer) "pending") err-not-available)
    
    (map-set exchange-offers offer-id (merge offer { status: "rejected" }))
    (ok true)
  )
)

;; Update quality score (only owner or contract owner)
(define-public (update-quality-score (uniform-id uint) (new-quality uint))
  (let
    (
      (uniform (unwrap! (map-get? uniforms uniform-id) err-not-found))
    )
    (asserts! 
      (or (is-eq tx-sender (get owner uniform)) (is-eq tx-sender contract-owner))
      err-unauthorized
    )
    (asserts! (and (>= new-quality quality-min) (<= new-quality quality-max)) err-invalid-quality)
    
    (map-set uniforms uniform-id (merge uniform { quality-score: new-quality }))
    (ok true)
  )
)

;; Verify a uniform (admin only)
(define-public (verify-uniform (uniform-id uint))
  (let
    (
      (uniform (unwrap! (map-get? uniforms uniform-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set uniforms uniform-id (merge uniform { verified: true }))
    (ok true)
  )
)

;; Delist a uniform from marketplace
(define-public (delist-uniform (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings listing-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get seller listing)) err-unauthorized)
    (asserts! (get is-active listing) err-listing-inactive)
    
    (map-set listings listing-id (merge listing { is-active: false }))
    (ok true)
  )
)

;; Update listing price
(define-public (update-listing-price (listing-id uint) (new-price uint))
  (let
    (
      (listing (unwrap! (map-get? listings listing-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get seller listing)) err-unauthorized)
    (asserts! (get is-active listing) err-listing-inactive)
    (asserts! (> new-price u0) err-invalid-price)
    
    (map-set listings listing-id (merge listing { price: new-price }))
    (ok true)
  )
)

;; Verify user profile (admin only)
(define-public (verify-user (user principal))
  (let
    (
      (profile (get-or-create-profile user))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set user-profiles user (merge profile { is-verified: true }))
    (ok true)
  )
)

;; Transfer uniform directly (gift)
(define-public (transfer-uniform (uniform-id uint) (recipient principal))
  (let
    (
      (uniform (unwrap! (map-get? uniforms uniform-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner uniform)) err-unauthorized)
    (asserts! (not (is-eq tx-sender recipient)) err-self-exchange)
    (asserts! (get is-active uniform) err-not-available)
    
    (map-set uniforms uniform-id
      (merge uniform {
        owner: recipient,
        last-transfer-block: stacks-block-height,
        total-owners: (+ (get total-owners uniform) u1)
      })
    )
    
    (update-ownership-history uniform-id recipient u0)
    (ok true)
  )
)

;; Initialize or update user profile
(define-public (initialize-profile)
  (let
    (
      (existing-profile (map-get? user-profiles tx-sender))
    )
    (match existing-profile
      profile (ok false)
      (begin
        (map-set user-profiles tx-sender
          {
            total-sales: u0,
            total-purchases: u0,
            total-exchanges: u0,
            reputation-score: u50,
            joined-at-block: stacks-block-height,
            is-verified: false
          }
        )
        (ok true)
      )
    )
  )
)

;; title: uniform-exchange-platform
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

