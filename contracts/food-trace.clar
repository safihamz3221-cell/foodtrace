;; title: food-trace
;; version: 1.0.0
;; summary: Food Supply Chain Transparency System
;; description: Complete food traceability from farm to table with immutable record keeping

;; ===================================
;; CONSTANTS AND ERROR CODES
;; ===================================

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-participant (err u103))
(define-constant err-product-exists (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-invalid-transfer (err u106))
(define-constant err-recall-not-allowed (err u107))

;; Status constants
(define-constant status-created "created")
(define-constant status-in-transit "in-transit")
(define-constant status-delivered "delivered")
(define-constant status-recalled "recalled")
(define-constant status-consumed "consumed")

;; Participant role constants
(define-constant role-producer "producer")
(define-constant role-processor "processor")
(define-constant role-distributor "distributor")
(define-constant role-retailer "retailer")

;; ===================================
;; DATA VARIABLES
;; ===================================

(define-data-var next-product-id uint u1)
(define-data-var next-event-id uint u1)
(define-data-var contract-active bool true)

;; ===================================
;; DATA MAPS
;; ===================================

;; Participant registry
(define-map participants
  principal
  {
    name: (string-ascii 100),
    role: (string-ascii 20),
    location: (string-ascii 100),
    certifications: (list 5 (string-ascii 50)),
    active: bool,
    registered-at: uint
  }
)

;; Product information
(define-map products
  uint
  {
    name: (string-ascii 100),
    producer: principal,
    batch-id: (string-ascii 50),
    origin-location: (string-ascii 100),
    harvest-date: uint,
    product-type: (string-ascii 50),
    certifications: (list 10 (string-ascii 50)),
    current-owner: principal,
    status: (string-ascii 20),
    created-at: uint
  }
)

;; Supply chain events
(define-map events
  uint
  {
    product-id: uint,
    event-type: (string-ascii 50),
    participant: principal,
    location: (string-ascii 100),
    timestamp: uint,
    details: (string-ascii 500),
    temperature: (optional int),
    quality-score: (optional uint)
  }
)

;; Quality checks
(define-map quality-checks
  { product-id: uint, check-id: uint }
  {
    inspector: principal,
    check-type: (string-ascii 30),
    result: (string-ascii 20),
    notes: (string-ascii 300),
    timestamp: uint,
    temperature: (optional int),
    humidity: (optional uint)
  }
)

;; Product ownership history
(define-map ownership-history
  { product-id: uint, sequence: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transfer-date: uint,
    location: (string-ascii 100)
  }
)

;; Batch information for recalls
(define-map batches
  (string-ascii 50)
  {
    producer: principal,
    production-date: uint,
    expiry-date: uint,
    total-quantity: uint,
    product-type: (string-ascii 50),
    recall-status: bool
  }
)

;; ===================================
;; PARTICIPANT MANAGEMENT FUNCTIONS
;; ===================================

;; Register a new participant in the supply chain
(define-public (register-participant 
    (name (string-ascii 100))
    (role (string-ascii 20))
    (location (string-ascii 100))
    (certifications (list 5 (string-ascii 50))))
  (let 
    (
      (participant tx-sender)
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (is-none (map-get? participants participant)) err-invalid-participant)
    (ok (map-set participants participant
      {
        name: name,
        role: role,
        location: location,
        certifications: certifications,
        active: true,
        registered-at: stacks-block-height
      }
    ))
  )
)

;; Update participant information
(define-public (update-participant-info 
    (name (string-ascii 100))
    (location (string-ascii 100))
    (certifications (list 5 (string-ascii 50))))
  (let 
    (
      (participant tx-sender)
      (existing (unwrap! (map-get? participants participant) err-not-found))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (ok (map-set participants participant
      (merge existing {
        name: name,
        location: location,
        certifications: certifications
      })
    ))
  )
)

;; ===================================
;; PRODUCT MANAGEMENT FUNCTIONS
;; ===================================

;; Create a new food product
(define-public (create-product
    (name (string-ascii 100))
    (batch-id (string-ascii 50))
    (origin-location (string-ascii 100))
    (harvest-date uint)
    (product-type (string-ascii 50))
    (certifications (list 10 (string-ascii 50))))
  (let 
    (
      (product-id (var-get next-product-id))
      (producer tx-sender)
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (is-some (map-get? participants producer)) err-invalid-participant)
    
    ;; Create the product
    (map-set products product-id
      {
        name: name,
        producer: producer,
        batch-id: batch-id,
        origin-location: origin-location,
        harvest-date: harvest-date,
        product-type: product-type,
        certifications: certifications,
        current-owner: producer,
        status: status-created,
        created-at: stacks-block-height
      }
    )
    
    ;; Record initial event
    (unwrap! (record-supply-chain-event 
        product-id 
        "created" 
        origin-location 
        (some "Product created and registered") 
        none 
        none) 
      err-not-found)
    
    ;; Update next product ID
    (var-set next-product-id (+ product-id u1))
    (ok product-id)
  )
)

;; Transfer product ownership
(define-public (transfer-product 
    (product-id uint)
    (new-owner principal)
    (location (string-ascii 100))
    (notes (string-ascii 500)))
  (let 
    (
      (product (unwrap! (map-get? products product-id) err-not-found))
      (current-owner (get current-owner product))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (is-some (map-get? participants new-owner)) err-invalid-participant)
    (asserts! (not (is-eq (get status product) status-recalled)) err-invalid-transfer)
    
    ;; Update product ownership
    (map-set products product-id
      (merge product {
        current-owner: new-owner,
        status: status-in-transit
      })
    )
    
    ;; Record transfer event
    (unwrap! (record-supply-chain-event 
        product-id 
        "transferred" 
        location 
        (some notes) 
        none 
        none) 
      err-not-found)
    
    (ok true)
  )
)

;; ===================================
;; SUPPLY CHAIN EVENT FUNCTIONS
;; ===================================

;; Record a supply chain event
(define-public (record-supply-chain-event
    (product-id uint)
    (event-type (string-ascii 50))
    (location (string-ascii 100))
    (details (optional (string-ascii 500)))
    (temperature (optional int))
    (quality-score (optional uint)))
  (let 
    (
      (event-id (var-get next-event-id))
      (product (unwrap! (map-get? products product-id) err-not-found))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (is-some (map-get? participants tx-sender)) err-invalid-participant)
    
    ;; Create event record
    (map-set events event-id
      {
        product-id: product-id,
        event-type: event-type,
        participant: tx-sender,
        location: location,
        timestamp: stacks-block-height,
        details: (default-to "" details),
        temperature: temperature,
        quality-score: quality-score
      }
    )
    
    ;; Update next event ID
    (var-set next-event-id (+ event-id u1))
    (ok event-id)
  )
)

;; Add quality check record
(define-public (add-quality-check
    (product-id uint)
    (check-id uint)
    (check-type (string-ascii 30))
    (result (string-ascii 20))
    (notes (string-ascii 300))
    (temperature (optional int))
    (humidity (optional uint)))
  (let 
    (
      (product (unwrap! (map-get? products product-id) err-not-found))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (is-some (map-get? participants tx-sender)) err-invalid-participant)
    
    ;; Record quality check
    (map-set quality-checks { product-id: product-id, check-id: check-id }
      {
        inspector: tx-sender,
        check-type: check-type,
        result: result,
        notes: notes,
        timestamp: stacks-block-height,
        temperature: temperature,
        humidity: humidity
      }
    )
    (ok true)
  )
)

;; ===================================
;; RECALL MANAGEMENT FUNCTIONS
;; ===================================

;; Initiate product recall
(define-public (initiate-recall 
    (product-id uint)
    (reason (string-ascii 500)))
  (let 
    (
      (product (unwrap! (map-get? products product-id) err-not-found))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-eq tx-sender (get producer product))) err-unauthorized)
    
    ;; Update product status
    (map-set products product-id
      (merge product { status: status-recalled })
    )
    
    ;; Record recall event
    (unwrap! (record-supply-chain-event 
        product-id 
        "recalled" 
        "various" 
        (some reason) 
        none 
        none) 
      err-not-found)
    
    (ok true)
  )
)

;; ===================================
;; READ-ONLY QUERY FUNCTIONS
;; ===================================

;; Get participant information
(define-read-only (get-participant-info (participant principal))
  (map-get? participants participant)
)

;; Get product information by ID
(define-read-only (get-product-by-id (product-id uint))
  (map-get? products product-id)
)

;; Get event information
(define-read-only (get-event-by-id (event-id uint))
  (map-get? events event-id)
)

;; Get quality check information
(define-read-only (get-quality-check (product-id uint) (check-id uint))
  (map-get? quality-checks { product-id: product-id, check-id: check-id })
)

;; Check if participant is registered
(define-read-only (is-registered-participant (participant principal))
  (is-some (map-get? participants participant))
)

;; Get product status
(define-read-only (get-product-status (product-id uint))
  (match (map-get? products product-id)
    product (some (get status product))
    none
  )
)

;; Get current product owner
(define-read-only (get-current-owner (product-id uint))
  (match (map-get? products product-id)
    product (some (get current-owner product))
    none
  )
)

;; Verify product certifications
(define-read-only (get-product-certifications (product-id uint))
  (match (map-get? products product-id)
    product (some (get certifications product))
    none
  )
)

;; Get batch information
(define-read-only (get-batch-info (batch-id (string-ascii 50)))
  (map-get? batches batch-id)
)

;; Check contract status
(define-read-only (is-contract-active)
  (var-get contract-active)
)

;; ===================================
;; ADMIN FUNCTIONS
;; ===================================

;; Emergency contract pause (owner only)
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active false)
    (ok true)
  )
)

;; Resume contract operations (owner only)
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active true)
    (ok true)
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-products: (- (var-get next-product-id) u1),
    total-events: (- (var-get next-event-id) u1),
    contract-active: (var-get contract-active),
    contract-owner: contract-owner
  }
)
