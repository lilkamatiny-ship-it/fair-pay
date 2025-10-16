;; Wage Registry Contract
;; Manages minimum wage standards and employer registry for the Fair Pay Token system

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-EMPLOYER-NOT-FOUND (err u101))
(define-constant ERR-INVALID-CATEGORY (err u102))
(define-constant ERR-INVALID-WAGE (err u103))
(define-constant ERR-EMPLOYER-EXISTS (err u104))
(define-constant ERR-CATEGORY-NOT-FOUND (err u105))

;; Data Variables
(define-data-var next-employer-id uint u1)
(define-data-var contract-admin principal CONTRACT-OWNER)

;; Data Maps
;; Store employer information
(define-map employers
  principal
  {
    id: uint,
    name: (string-ascii 50),
    category: (string-ascii 20),
    registered-at: uint,
    is-active: bool,
    total-payments: uint
  }
)

;; Store minimum wage standards by category
(define-map wage-standards
  (string-ascii 20)
  {
    hourly-rate: uint,
    description: (string-ascii 100),
    last-updated: uint,
    is-active: bool
  }
)

;; Store employer categories for validation
(define-map employer-categories
  (string-ascii 20)
  {
    description: (string-ascii 100),
    is-active: bool
  }
)

;; Initialize default wage categories and standards
(map-set wage-standards "technology" 
  {
    hourly-rate: u2500, ;; $25.00 per hour in cents
    description: "Technology and software development roles",
    last-updated: u0,
    is-active: true
  }
)

(map-set wage-standards "healthcare" 
  {
    hourly-rate: u2200, ;; $22.00 per hour in cents
    description: "Healthcare and medical support roles",
    last-updated: u0,
    is-active: true
  }
)

(map-set wage-standards "education" 
  {
    hourly-rate: u2000, ;; $20.00 per hour in cents
    description: "Education and training roles",
    last-updated: u0,
    is-active: true
  }
)

(map-set wage-standards "retail" 
  {
    hourly-rate: u1500, ;; $15.00 per hour in cents
    description: "Retail and customer service roles",
    last-updated: u0,
    is-active: true
  }
)

(map-set wage-standards "manufacturing" 
  {
    hourly-rate: u1800, ;; $18.00 per hour in cents
    description: "Manufacturing and production roles",
    last-updated: u0,
    is-active: true
  }
)

;; Initialize employer categories
(map-set employer-categories "technology" 
  {
    description: "Tech companies and software development",
    is-active: true
  }
)

(map-set employer-categories "healthcare" 
  {
    description: "Healthcare providers and medical facilities",
    is-active: true
  }
)

(map-set employer-categories "education" 
  {
    description: "Educational institutions and training centers",
    is-active: true
  }
)

(map-set employer-categories "retail" 
  {
    description: "Retail stores and customer service",
    is-active: true
  }
)

(map-set employer-categories "manufacturing" 
  {
    description: "Manufacturing and production companies",
    is-active: true
  }
)

;; Public Functions

;; Register a new employer
(define-public (register-employer (name (string-ascii 50)) (category (string-ascii 20)))
  (let
    (
      (employer-id (var-get next-employer-id))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? employers caller)) ERR-EMPLOYER-EXISTS)
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    
    (map-set employers caller
      {
        id: employer-id,
        name: name,
        category: category,
        registered-at: stacks-block-height,
        is-active: true,
        total-payments: u0
      }
    )
    
    (var-set next-employer-id (+ employer-id u1))
    (ok employer-id)
  )
)

;; Update employer category (only by employer themselves)
(define-public (update-employer-category (new-category (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (employer-info (unwrap! (map-get? employers caller) ERR-EMPLOYER-NOT-FOUND))
    )
    (asserts! (is-valid-category new-category) ERR-INVALID-CATEGORY)
    
    (map-set employers caller
      (merge employer-info { category: new-category })
    )
    (ok true)
  )
)

;; Set minimum wage for a category (admin only)
(define-public (set-minimum-wage (category (string-ascii 20)) (hourly-rate uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (> hourly-rate u0) ERR-INVALID-WAGE)
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    
    (map-set wage-standards category
      {
        hourly-rate: hourly-rate,
        description: (default-to "Custom wage standard" 
                     (get description (map-get? wage-standards category))),
        last-updated: stacks-block-height,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Register a new wage standard category (admin only)
(define-public (register-wage-standard (category (string-ascii 20)) (hourly-rate uint) (description (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (> hourly-rate u0) ERR-INVALID-WAGE)
    
    (map-set wage-standards category
      {
        hourly-rate: hourly-rate,
        description: description,
        last-updated: stacks-block-height,
        is-active: true
      }
    )
    
    (map-set employer-categories category
      {
        description: description,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Increment employer's total payments (called by fair-pay-token contract)
(define-public (increment-employer-payments (employer principal))
  (let
    (
      (employer-info (unwrap! (map-get? employers employer) ERR-EMPLOYER-NOT-FOUND))
    )
    (map-set employers employer
      (merge employer-info 
        { total-payments: (+ (get total-payments employer-info) u1) }
      )
    )
    (ok true)
  )
)

;; Update contract admin (admin only)
(define-public (update-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

;; Read-only Functions

;; Get minimum wage for a category
(define-read-only (get-minimum-wage (category (string-ascii 20)))
  (match (map-get? wage-standards category)
    wage-info (if (get is-active wage-info)
                (some (get hourly-rate wage-info))
                none)
    none
  )
)

;; Get wage standard details
(define-read-only (get-wage-standard (category (string-ascii 20)))
  (map-get? wage-standards category)
)

;; Get employer information
(define-read-only (get-employer-info (employer principal))
  (map-get? employers employer)
)

;; Check if employer is registered
(define-read-only (is-registered-employer (employer principal))
  (match (map-get? employers employer)
    employer-info (get is-active employer-info)
    false
  )
)

;; Get employer category
(define-read-only (get-employer-category (employer principal))
  (match (map-get? employers employer)
    employer-info (some (get category employer-info))
    none
  )
)

;; Check if category is valid
(define-read-only (is-valid-category (category (string-ascii 20)))
  (match (map-get? employer-categories category)
    category-info (get is-active category-info)
    false
  )
)

;; Get all employer categories (returns if category exists)
(define-read-only (get-category-info (category (string-ascii 20)))
  (map-get? employer-categories category)
)

;; Get contract admin
(define-read-only (get-contract-admin)
  (var-get contract-admin)
)

;; Get next employer ID
(define-read-only (get-next-employer-id)
  (var-get next-employer-id)
)


