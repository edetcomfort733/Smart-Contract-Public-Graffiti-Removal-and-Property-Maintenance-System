;; Abandoned Property Maintenance Contract
;; Coordinates cleanup and maintenance of vacant lots and buildings

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-INPUT (err u201))
(define-constant ERR-NOT-FOUND (err u202))
(define-constant ERR-ALREADY-EXISTS (err u203))
(define-constant ERR-INVALID-STATUS (err u204))

;; Data Variables
(define-data-var next-property-id uint u1)
(define-data-var next-maintenance-id uint u1)

;; Data Maps
(define-map abandoned-properties
  uint
  {
    address: (string-ascii 100),
    property-type: uint,
    condition-score: uint,
    last-inspection: uint,
    owner: (optional principal),
    status: uint,
    registered-by: principal,
    registered-at: uint
  }
)

(define-map maintenance-requests
  uint
  {
    property-id: uint,
    request-type: uint,
    description: (string-ascii 200),
    priority: uint,
    status: uint,
    assigned-contractor: (optional principal),
    requested-by: principal,
    requested-at: uint,
    completed-at: (optional uint),
    cost-estimate: uint
  }
)

(define-map contractors
  principal
  {
    name: (string-ascii 50),
    specialties: (list 5 uint),
    active: bool,
    total-jobs: uint,
    completed-jobs: uint,
    rating: uint
  }
)

(define-map property-inspections
  { property-id: uint, inspection-date: uint }
  {
    inspector: principal,
    condition-score: uint,
    notes: (string-ascii 300),
    recommended-actions: (list 5 uint)
  }
)

(define-map authorized-inspectors principal bool)

;; Authorization Functions
(define-private (is-authorized (user principal))
  (or
    (is-eq user CONTRACT-OWNER)
    (default-to false (map-get? authorized-inspectors user))
  )
)

;; Admin Functions
(define-public (add-inspector (inspector principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-inspectors inspector true))
  )
)

(define-public (remove-inspector (inspector principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-delete authorized-inspectors inspector))
  )
)

;; Property Registration Functions
(define-public (register-property (address (string-ascii 100)) (property-type uint) (initial-condition uint))
  (let ((property-id (var-get next-property-id)))
    (asserts! (> (len address) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= property-type u1) (<= property-type u3)) ERR-INVALID-INPUT)
    (asserts! (and (>= initial-condition u1) (<= initial-condition u10)) ERR-INVALID-INPUT)
    (map-set abandoned-properties property-id {
      address: address,
      property-type: property-type,
      condition-score: initial-condition,
      last-inspection: block-height,
      owner: none,
      status: u0,
      registered-by: tx-sender,
      registered-at: block-height
    })
    (var-set next-property-id (+ property-id u1))
    (ok property-id)
  )
)

(define-public (update-property-owner (property-id uint) (owner principal))
  (let ((property (unwrap! (map-get? abandoned-properties property-id) ERR-NOT-FOUND)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (ok (map-set abandoned-properties property-id (merge property { owner: (some owner) })))
  )
)

;; Contractor Management Functions
(define-public (register-contractor (name (string-ascii 50)) (specialties (list 5 uint)))
  (begin
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len specialties) u0) ERR-INVALID-INPUT)
    (map-set contractors tx-sender {
      name: name,
      specialties: specialties,
      active: true,
      total-jobs: u0,
      completed-jobs: u0,
      rating: u5
    })
    (ok true)
  )
)

(define-public (update-contractor-status (contractor principal) (active bool))
  (let ((contractor-data (unwrap! (map-get? contractors contractor) ERR-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender contractor) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    (ok (map-set contractors contractor (merge contractor-data { active: active })))
  )
)

;; Maintenance Request Functions
(define-public (create-maintenance-request (property-id uint) (request-type uint) (description (string-ascii 200)) (priority uint))
  (let ((maintenance-id (var-get next-maintenance-id)))
    (asserts! (is-some (map-get? abandoned-properties property-id)) ERR-NOT-FOUND)
    (asserts! (and (>= request-type u1) (<= request-type u5)) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= priority u1) (<= priority u3)) ERR-INVALID-INPUT)
    (map-set maintenance-requests maintenance-id {
      property-id: property-id,
      request-type: request-type,
      description: description,
      priority: priority,
      status: u0,
      assigned-contractor: none,
      requested-by: tx-sender,
      requested-at: block-height,
      completed-at: none,
      cost-estimate: u0
    })
    (var-set next-maintenance-id (+ maintenance-id u1))
    (ok maintenance-id)
  )
)

(define-public (assign-contractor (maintenance-id uint) (contractor principal) (cost-estimate uint))
  (let (
    (request (unwrap! (map-get? maintenance-requests maintenance-id) ERR-NOT-FOUND))
    (contractor-data (unwrap! (map-get? contractors contractor) ERR-NOT-FOUND))
  )
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get active contractor-data) ERR-INVALID-INPUT)
    (asserts! (is-eq (get status request) u0) ERR-INVALID-STATUS)
    (map-set maintenance-requests maintenance-id (merge request {
      status: u1,
      assigned-contractor: (some contractor),
      cost-estimate: cost-estimate
    }))
    (map-set contractors contractor (merge contractor-data {
      total-jobs: (+ (get total-jobs contractor-data) u1)
    }))
    (ok true)
  )
)

(define-public (complete-maintenance (maintenance-id uint))
  (let (
    (request (unwrap! (map-get? maintenance-requests maintenance-id) ERR-NOT-FOUND))
    (contractor (unwrap! (get assigned-contractor request) ERR-NOT-FOUND))
    (contractor-data (unwrap! (map-get? contractors contractor) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender contractor) (is-authorized tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status request) u1) ERR-INVALID-STATUS)
    (map-set maintenance-requests maintenance-id (merge request {
      status: u2,
      completed-at: (some block-height)
    }))
    (map-set contractors contractor (merge contractor-data {
      completed-jobs: (+ (get completed-jobs contractor-data) u1)
    }))
    (ok true)
  )
)

;; Inspection Functions
(define-public (conduct-inspection (property-id uint) (condition-score uint) (notes (string-ascii 300)) (recommended-actions (list 5 uint)))
  (let ((property (unwrap! (map-get? abandoned-properties property-id) ERR-NOT-FOUND)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= condition-score u1) (<= condition-score u10)) ERR-INVALID-INPUT)
    (map-set property-inspections { property-id: property-id, inspection-date: block-height } {
      inspector: tx-sender,
      condition-score: condition-score,
      notes: notes,
      recommended-actions: recommended-actions
    })
    (map-set abandoned-properties property-id (merge property {
      condition-score: condition-score,
      last-inspection: block-height
    }))
    (ok true)
  )
)

;; Query Functions
(define-read-only (get-property (property-id uint))
  (map-get? abandoned-properties property-id)
)

(define-read-only (get-maintenance-request (maintenance-id uint))
  (map-get? maintenance-requests maintenance-id)
)

(define-read-only (get-contractor (contractor principal))
  (map-get? contractors contractor)
)

(define-read-only (get-inspection (property-id uint) (inspection-date uint))
  (map-get? property-inspections { property-id: property-id, inspection-date: inspection-date })
)

(define-read-only (get-contractor-performance (contractor principal))
  (let ((contractor-data (unwrap! (map-get? contractors contractor) ERR-NOT-FOUND)))
    (ok {
      total-jobs: (get total-jobs contractor-data),
      completed-jobs: (get completed-jobs contractor-data),
      completion-rate: (if (> (get total-jobs contractor-data) u0)
        (/ (* (get completed-jobs contractor-data) u100) (get total-jobs contractor-data))
        u0
      ),
      rating: (get rating contractor-data)
    })
  )
)
