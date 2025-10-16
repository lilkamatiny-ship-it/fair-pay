;; Fair Pay Token Contract
;; Main contract for token management and fair wage verification
;; Provides FairPay tokens (FPT) as rewards for fair wage compliance

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant TOKEN-NAME "FairPay Token")
(define-constant TOKEN-SYMBOL "FPT")
(define-constant TOKEN-DECIMALS u6)
(define-constant TOKEN-URI u"https://fairpay.example.com/token-info")

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INSUFFICIENT-BALANCE (err u201))
(define-constant ERR-INVALID-AMOUNT (err u202))
(define-constant ERR-EMPLOYER-NOT-REGISTERED (err u203))
(define-constant ERR-PAYMENT-NOT-FOUND (err u204))
(define-constant ERR-PAYMENT-ALREADY-PROCESSED (err u205))
(define-constant ERR-UNFAIR-WAGE (err u206))
(define-constant ERR-INVALID-HOURS (err u207))
(define-constant ERR-CERTIFICATE-EXISTS (err u208))
(define-constant ERR-INVALID-EMPLOYEE (err u209))
(define-constant ERR-SELF-PAYMENT (err u210))

;; Token configuration
(define-fungible-token fairpay-token)

;; Data Variables
(define-data-var contract-admin principal CONTRACT-OWNER)
(define-data-var total-token-supply uint u0)
(define-data-var next-payment-id uint u1)
(define-data-var next-certificate-id uint u1)
(define-data-var base-reward-amount uint u1000) ;; 10.00 tokens (6 decimals)
(define-data-var reputation-multiplier uint u100)  ;; 1.00 multiplier (2 decimals)

;; Data Maps
;; Store wage payment records
(define-map wage-payments
  uint
  {
    employer: principal,
    employee: principal,
    amount: uint,
    hours-worked: uint,
    hourly-rate: uint,
    category: (string-ascii 20),
    timestamp: uint,
    is-fair: bool,
    is-processed: bool
  }
)

;; Store fair wage certificates
(define-map fair-wage-certificates
  uint
  {
    payment-id: uint,
    employer: principal,
    employee: principal,
    certificate-type: (string-ascii 20),
    issued-at: uint,
    valid-until: uint,
    reputation-boost: uint
  }
)

;; Store employer reputation scores
(define-map employer-reputation
  principal
  {
    total-score: uint,
    fair-payments: uint,
    total-payments: uint,
    last-updated: uint,
    bonus-multiplier: uint
  }
)

;; Store employee payment history
(define-map employee-payments
  principal
  {
    total-received: uint,
    fair-payments-count: uint,
    total-payments-count: uint,
    last-payment: uint
  }
)

;; Map payment IDs to employer for quick lookup
(define-map payment-employer-lookup uint principal)

;; Map certificate IDs to employer for ownership verification
(define-map certificate-employer-lookup uint principal)

;; Public Functions

;; Register as employer and mint initial token allocation
(define-public (register-employer (name (string-ascii 50)) (category (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (initial-tokens u5000000000) ;; 5,000 tokens with 6 decimals
    )
    ;; Register in wage-registry contract (assume it exists)
    (map-set employer-reputation caller
      {
        total-score: u100, ;; Starting reputation score
        fair-payments: u0,
        total-payments: u0,
        last-updated: u0,
        bonus-multiplier: u100 ;; 1.00x multiplier
      }
    )
    
    ;; Mint initial tokens for the new employer
    (try! (ft-mint? fairpay-token initial-tokens caller))
    (var-set total-token-supply (+ (var-get total-token-supply) initial-tokens))
    
    (ok true)
  )
)

;; Record a wage payment
(define-public (record-wage-payment (employee principal) (amount uint) (hours-worked uint))
  (let
    (
      (caller tx-sender)
      (payment-id (var-get next-payment-id))
      (hourly-rate (if (> hours-worked u0) (/ amount hours-worked) u0))
      ;; For this implementation, we'll use a default category
      ;; In a real system, this would come from the wage-registry
      (category "general")
      (minimum-wage u1500) ;; $15.00 per hour in cents
      (is-fair-payment (and (> hours-worked u0) (>= hourly-rate minimum-wage)))
    )
    
    ;; Validation
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> hours-worked u0) ERR-INVALID-HOURS)
    (asserts! (not (is-eq caller employee)) ERR-SELF-PAYMENT)
    
    ;; Record the payment
    (map-set wage-payments payment-id
      {
        employer: caller,
        employee: employee,
        amount: amount,
        hours-worked: hours-worked,
        hourly-rate: hourly-rate,
        category: category,
        timestamp: stacks-block-height,
        is-fair: is-fair-payment,
        is-processed: false
      }
    )
    
    ;; Store employer lookup
    (map-set payment-employer-lookup payment-id caller)
    
    ;; Update employer reputation
    (unwrap-panic (update-employer-reputation caller is-fair-payment))
    
    ;; Update employee payment history
    (unwrap-panic (update-employee-history employee amount is-fair-payment))
    
    ;; Increment payment ID
    (var-set next-payment-id (+ payment-id u1))
    
    (ok payment-id)
  )
)

;; Claim fair wage certificate for a payment
(define-public (claim-fair-wage-certificate (payment-id uint))
  (let
    (
      (caller tx-sender)
      (payment-info (unwrap! (map-get? wage-payments payment-id) ERR-PAYMENT-NOT-FOUND))
      (certificate-id (var-get next-certificate-id))
      (reputation-boost u10)
      (token-reward (calculate-token-reward caller))
    )
    
    ;; Validations
    (asserts! (is-eq caller (get employer payment-info)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-fair payment-info) ERR-UNFAIR-WAGE)
    (asserts! (not (get is-processed payment-info)) ERR-PAYMENT-ALREADY-PROCESSED)
    
    ;; Create certificate
    (map-set fair-wage-certificates certificate-id
      {
        payment-id: payment-id,
        employer: caller,
        employee: (get employee payment-info),
        certificate-type: "fair-wage-compliance",
        issued-at: stacks-block-height,
        valid-until: (+ stacks-block-height u52560), ;; Valid for ~1 year (assuming 10min blocks)
        reputation-boost: reputation-boost
      }
    )
    
    ;; Store certificate lookup
    (map-set certificate-employer-lookup certificate-id caller)
    
    ;; Mark payment as processed
    (map-set wage-payments payment-id
      (merge payment-info { is-processed: true })
    )
    
    ;; Mint reward tokens to employer
    (try! (ft-mint? fairpay-token token-reward caller))
    (var-set total-token-supply (+ (var-get total-token-supply) token-reward))
    
    ;; Update reputation with bonus
    (try! (boost-employer-reputation caller reputation-boost))
    
    ;; Increment certificate ID
    (var-set next-certificate-id (+ certificate-id u1))
    
    (ok certificate-id)
  )
)

;; Transfer tokens between users
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (or (is-eq tx-sender sender) (is-eq tx-sender (var-get contract-admin))) ERR-NOT-AUTHORIZED)
    (ft-transfer? fairpay-token amount sender recipient)
  )
)

;; Burn tokens (reduce supply)
(define-public (burn (amount uint))
  (let
    (
      (caller tx-sender)
    )
    (try! (ft-burn? fairpay-token amount caller))
    (var-set total-token-supply (- (var-get total-token-supply) amount))
    (ok true)
  )
)

;; Update base reward amount (admin only)
(define-public (set-base-reward (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (var-set base-reward-amount new-amount)
    (ok true)
  )
)

;; Update reputation multiplier (admin only)
(define-public (set-reputation-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (var-set reputation-multiplier new-multiplier)
    (ok true)
  )
)

;; Private Functions

;; Update employer reputation after a payment
(define-private (update-employer-reputation (employer principal) (is-fair bool))
  (let
    (
      (existing-rep (map-get? employer-reputation employer))
      (current-rep (match existing-rep
        rep rep
        {
          total-score: u100,
          fair-payments: u0,
          total-payments: u0,
          last-updated: stacks-block-height,
          bonus-multiplier: u100
        }
      ))
      (new-fair-count (if is-fair (+ (get fair-payments current-rep) u1) (get fair-payments current-rep)))
      (new-total-count (+ (get total-payments current-rep) u1))
      (new-score (calculate-reputation-score new-fair-count new-total-count))
    )
    
    (map-set employer-reputation employer
      {
        total-score: new-score,
        fair-payments: new-fair-count,
        total-payments: new-total-count,
        last-updated: stacks-block-height,
        bonus-multiplier: (calculate-bonus-multiplier new-score)
      }
    )
    (ok true)
  )
)

;; Update employee payment history
(define-private (update-employee-history (employee principal) (amount uint) (is-fair bool))
  (let
    (
      (current-history (default-to
        {
          total-received: u0,
          fair-payments-count: u0,
          total-payments-count: u0,
          last-payment: u0
        }
        (map-get? employee-payments employee)
      ))
      (new-fair-count (if is-fair 
                       (+ (get fair-payments-count current-history) u1) 
                       (get fair-payments-count current-history)))
      (new-total-count (+ (get total-payments-count current-history) u1))
    )
    
    (map-set employee-payments employee
      {
        total-received: (+ (get total-received current-history) amount),
        fair-payments-count: new-fair-count,
        total-payments-count: new-total-count,
        last-payment: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Boost employer reputation (for certificate claims)
(define-private (boost-employer-reputation (employer principal) (boost uint))
  (let
    (
      (current-rep (unwrap! (map-get? employer-reputation employer) ERR-EMPLOYER-NOT-REGISTERED))
      (new-score (+ (get total-score current-rep) boost))
    )
    
    (map-set employer-reputation employer
      (merge current-rep 
        {
          total-score: new-score,
          last-updated: stacks-block-height,
          bonus-multiplier: (calculate-bonus-multiplier new-score)
        }
      )
    )
    (ok true)
  )
)

;; Calculate reputation score based on fair payment ratio
(define-private (calculate-reputation-score (fair-payments uint) (total-payments uint))
  (if (is-eq total-payments u0)
    u100 ;; Default score
    (let
      (
        (ratio (* fair-payments u100))
        (percentage (/ ratio total-payments))
      )
      (+ u50 (/ (* percentage u150) u100)) ;; Score between 50-200
    )
  )
)

;; Calculate bonus multiplier based on reputation score
(define-private (calculate-bonus-multiplier (score uint))
  (if (>= score u150)
    u150 ;; 1.5x multiplier for high reputation
    (if (>= score u120)
      u125 ;; 1.25x multiplier for good reputation
      u100 ;; 1.0x base multiplier
    )
  )
)

;; Calculate token reward based on reputation
(define-private (calculate-token-reward (employer principal))
  (let
    (
      (base-reward (var-get base-reward-amount))
      (employer-rep (map-get? employer-reputation employer))
      (multiplier (match employer-rep
        rep (get bonus-multiplier rep)
        u100
      ))
    )
    (/ (* base-reward multiplier) u100)
  )
)

;; Read-only Functions

;; Get token balance
(define-read-only (get-token-balance (owner principal))
  (ft-get-balance fairpay-token owner)
)

;; Get total supply
(define-read-only (get-total-supply)
  (var-get total-token-supply)
)

;; Get token info
(define-read-only (get-token-info)
  {
    name: TOKEN-NAME,
    symbol: TOKEN-SYMBOL,
    decimals: TOKEN-DECIMALS,
    total-supply: (var-get total-token-supply)
  }
)

;; Get payment details
(define-read-only (get-payment-details (payment-id uint))
  (map-get? wage-payments payment-id)
)

;; Get certificate details
(define-read-only (get-certificate-details (certificate-id uint))
  (map-get? fair-wage-certificates certificate-id)
)

;; Get employer reputation
(define-read-only (get-employer-reputation (employer principal))
  (map-get? employer-reputation employer)
)

;; Get employee payment history
(define-read-only (get-employee-history (employee principal))
  (map-get? employee-payments employee)
)

;; Check if wage is fair (simple implementation)
(define-read-only (is-fair-wage (amount uint) (hours uint) (category (string-ascii 20)))
  (let
    (
      (hourly-rate (if (> hours u0) (/ amount hours) u0))
      (minimum-wage u1500) ;; $15.00 per hour - simplified, would normally check wage-registry
    )
    (>= hourly-rate minimum-wage)
  )
)

;; Get current reward settings
(define-read-only (get-reward-settings)
  {
    base-reward: (var-get base-reward-amount),
    reputation-multiplier: (var-get reputation-multiplier),
    next-payment-id: (var-get next-payment-id),
    next-certificate-id: (var-get next-certificate-id)
  }
)

;; Get contract admin
(define-read-only (get-contract-admin)
  (var-get contract-admin)
)

