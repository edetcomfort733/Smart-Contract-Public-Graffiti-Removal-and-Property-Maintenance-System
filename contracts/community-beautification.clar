;; Community Beautification Contract
;; Coordinates volunteer cleanup events and neighborhood improvement projects

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-INVALID-INPUT (err u501))
(define-constant ERR-NOT-FOUND (err u502))
(define-constant ERR-ALREADY-EXISTS (err u503))
(define-constant ERR-INVALID-STATUS (err u504))
(define-constant ERR-EVENT-FULL (err u505))

;; Data Variables
(define-data-var next-event-id uint u1)
(define-data-var next-project-id uint u1)

;; Data Maps
(define-map beautification-events
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 300),
    location: (string-ascii 100),
    organizer: principal,
    scheduled-date: uint,
    duration-hours: uint,
    max-participants: uint,
    current-participants: uint,
    status: uint,
    event-type: uint,
    supplies-needed: (list 10 uint),
    created-at: uint
  }
)

(define-map improvement-projects
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 300),
    location: (string-ascii 100),
    project-type: uint,
    status: uint,
    budget: uint,
    spent: uint,
    start-date: uint,
    target-completion: uint,
    actual-completion: (optional uint),
    coordinator: principal,
    volunteer-hours: uint
  }
)

(define-map event-participants
  { event-id: uint, participant: principal }
  {
    registered-at: uint,
    attended: bool,
    hours-contributed: uint,
    tasks-completed: (list 5 uint)
  }
)

(define-map project-volunteers
  { project-id: uint, volunteer: principal }
  {
    role: uint,
    hours-contributed: uint,
    tasks-assigned: (list 10 uint),
    tasks-completed: (list 10 uint),
    joined-at: uint
  }
)

(define-map volunteers
  principal
  {
    name: (string-ascii 50),
    contact-info: (string-ascii 100),
    skills: (list 10 uint),
    total-hours: uint,
    events-attended: uint,
    projects-joined: uint,
    recognition-points: uint,
    active: bool
  }
)

(define-map recognition-awards
  uint
  {
    recipient: principal,
    award-type: uint,
    points-awarded: uint,
    reason: (string-ascii 200),
    awarded-by: principal,
    awarded-at: uint
  }
)

(define-map authorized-coordinators principal bool)

;; Authorization Functions
(define-private (is-authorized (user principal))
  (or
    (is-eq user CONTRACT-OWNER)
    (default-to false (map-get? authorized-coordinators user))
  )
)

;; Admin Functions
(define-public (add-coordinator (coordinator principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-coordinators coordinator true))
  )
)

(define-public (remove-coordinator (coordinator principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-delete authorized-coordinators coordinator))
  )
)

;; Volunteer Registration
(define-public (register-volunteer (name (string-ascii 50)) (contact-info (string-ascii 100)) (skills (list 10 uint)))
  (begin
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len contact-info) u0) ERR-INVALID-INPUT)
    (map-set volunteers tx-sender {
      name: name,
      contact-info: contact-info,
      skills: skills,
      total-hours: u0,
      events-attended: u0,
      projects-joined: u0,
      recognition-points: u0,
      active: true
    })
    (ok true)
  )
)

(define-public (update-volunteer-status (volunteer principal) (active bool))
  (let ((volunteer-data (unwrap! (map-get? volunteers volunteer) ERR-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender volunteer) (is-authorized tx-sender)) ERR-NOT-AUTHORIZED)
    (ok (map-set volunteers volunteer (merge volunteer-data { active: active })))
  )
)

;; Event Management Functions
(define-public (create-event (title (string-ascii 100)) (description (string-ascii 300)) (location (string-ascii 100)) (scheduled-date uint) (duration-hours uint) (max-participants uint) (event-type uint) (supplies-needed (list 10 uint)))
  (let ((event-id (var-get next-event-id)))
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len location) u0) ERR-INVALID-INPUT)
    (asserts! (> scheduled-date block-height) ERR-INVALID-INPUT)
    (asserts! (and (> duration-hours u0) (<= duration-hours u12)) ERR-INVALID-INPUT)
    (asserts! (and (> max-participants u0) (<= max-participants u100)) ERR-INVALID-INPUT)
    (asserts! (and (>= event-type u1) (<= event-type u5)) ERR-INVALID-INPUT)
    (map-set beautification-events event-id {
      title: title,
      description: description,
      location: location,
      organizer: tx-sender,
      scheduled-date: scheduled-date,
      duration-hours: duration-hours,
      max-participants: max-participants,
      current-participants: u0,
      status: u0,
      event-type: event-type,
      supplies-needed: supplies-needed,
      created-at: block-height
    })
    (var-set next-event-id (+ event-id u1))
    (ok event-id)
  )
)

(define-public (register-for-event (event-id uint))
  (let (
    (event (unwrap! (map-get? beautification-events event-id) ERR-NOT-FOUND))
    (volunteer-data (unwrap! (map-get? volunteers tx-sender) ERR-NOT-FOUND))
  )
    (asserts! (get active volunteer-data) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status event) u0) ERR-INVALID-STATUS)
    (asserts! (< (get current-participants event) (get max-participants event)) ERR-EVENT-FULL)
    (asserts! (is-none (map-get? event-participants { event-id: event-id, participant: tx-sender })) ERR-ALREADY-EXISTS)
    (map-set event-participants { event-id: event-id, participant: tx-sender } {
      registered-at: block-height,
      attended: false,
      hours-contributed: u0,
      tasks-completed: (list)
    })
    (map-set beautification-events event-id (merge event {
      current-participants: (+ (get current-participants event) u1)
    }))
    (ok true)
  )
)

(define-public (mark-attendance (event-id uint) (participant principal) (hours-contributed uint) (tasks-completed (list 5 uint)))
  (let (
    (event (unwrap! (map-get? beautification-events event-id) ERR-NOT-FOUND))
    (participation (unwrap! (map-get? event-participants { event-id: event-id, participant: participant }) ERR-NOT-FOUND))
    (volunteer-data (unwrap! (map-get? volunteers participant) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender (get organizer event)) (is-authorized tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (and (> hours-contributed u0) (<= hours-contributed (get duration-hours event))) ERR-INVALID-INPUT)
    (map-set event-participants { event-id: event-id, participant: participant } (merge participation {
      attended: true,
      hours-contributed: hours-contributed,
      tasks-completed: tasks-completed
    }))
    (map-set volunteers participant (merge volunteer-data {
      total-hours: (+ (get total-hours volunteer-data) hours-contributed),
      events-attended: (+ (get events-attended volunteer-data) u1),
      recognition-points: (+ (get recognition-points volunteer-data) hours-contributed)
    }))
    (ok true)
  )
)

;; Project Management Functions
(define-public (create-project (title (string-ascii 100)) (description (string-ascii 300)) (location (string-ascii 100)) (project-type uint) (budget uint) (target-completion uint))
  (let ((project-id (var-get next-project-id)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len location) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= project-type u1) (<= project-type u5)) ERR-INVALID-INPUT)
    (asserts! (> target-completion block-height) ERR-INVALID-INPUT)
    (map-set improvement-projects project-id {
      title: title,
      description: description,
      location: location,
      project-type: project-type,
      status: u0,
      budget: budget,
      spent: u0,
      start-date: block-height,
      target-completion: target-completion,
      actual-completion: none,
      coordinator: tx-sender,
      volunteer-hours: u0
    })
    (var-set next-project-id (+ project-id u1))
    (ok project-id)
  )
)

(define-public (join-project (project-id uint) (role uint))
  (let (
    (project (unwrap! (map-get? improvement-projects project-id) ERR-NOT-FOUND))
    (volunteer-data (unwrap! (map-get? volunteers tx-sender) ERR-NOT-FOUND))
  )
    (asserts! (get active volunteer-data) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status project) u0) ERR-INVALID-STATUS)
    (asserts! (and (>= role u1) (<= role u3)) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? project-volunteers { project-id: project-id, volunteer: tx-sender })) ERR-ALREADY-EXISTS)
    (map-set project-volunteers { project-id: project-id, volunteer: tx-sender } {
      role: role,
      hours-contributed: u0,
      tasks-assigned: (list),
      tasks-completed: (list),
      joined-at: block-height
    })
    (map-set volunteers tx-sender (merge volunteer-data {
      projects-joined: (+ (get projects-joined volunteer-data) u1)
    }))
    (ok true)
  )
)

(define-public (log-project-hours (project-id uint) (volunteer principal) (hours uint) (tasks-completed (list 10 uint)))
  (let (
    (project (unwrap! (map-get? improvement-projects project-id) ERR-NOT-FOUND))
    (volunteer-participation (unwrap! (map-get? project-volunteers { project-id: project-id, volunteer: volunteer }) ERR-NOT-FOUND))
    (volunteer-data (unwrap! (map-get? volunteers volunteer) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender (get coordinator project)) (is-eq tx-sender volunteer)) ERR-NOT-AUTHORIZED)
    (asserts! (> hours u0) ERR-INVALID-INPUT)
    (map-set project-volunteers { project-id: project-id, volunteer: volunteer } (merge volunteer-participation {
      hours-contributed: (+ (get hours-contributed volunteer-participation) hours),
      tasks-completed: tasks-completed
    }))
    (map-set improvement-projects project-id (merge project {
      volunteer-hours: (+ (get volunteer-hours project) hours)
    }))
    (map-set volunteers volunteer (merge volunteer-data {
      total-hours: (+ (get total-hours volunteer-data) hours),
      recognition-points: (+ (get recognition-points volunteer-data) hours)
    }))
    (ok true)
  )
)

(define-public (complete-project (project-id uint))
  (let ((project (unwrap! (map-get? improvement-projects project-id) ERR-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get coordinator project)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status project) u0) ERR-INVALID-STATUS)
    (map-set improvement-projects project-id (merge project {
      status: u1,
      actual-completion: (some block-height)
    }))
    (ok true)
  )
)

;; Recognition Functions
(define-public (award-recognition (recipient principal) (award-type uint) (points uint) (reason (string-ascii 200)))
  (let (
    (volunteer-data (unwrap! (map-get? volunteers recipient) ERR-NOT-FOUND))
    (award-id (+ (var-get next-event-id) (var-get next-project-id)))
  )
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= award-type u1) (<= award-type u5)) ERR-INVALID-INPUT)
    (asserts! (and (> points u0) (<= points u100)) ERR-INVALID-INPUT)
    (asserts! (> (len reason) u0) ERR-INVALID-INPUT)
    (map-set recognition-awards award-id {
      recipient: recipient,
      award-type: award-type,
      points-awarded: points,
      reason: reason,
      awarded-by: tx-sender,
      awarded-at: block-height
    })
    (map-set volunteers recipient (merge volunteer-data {
      recognition-points: (+ (get recognition-points volunteer-data) points)
    }))
    (ok award-id)
  )
)

;; Query Functions
(define-read-only (get-event (event-id uint))
  (map-get? beautification-events event-id)
)

(define-read-only (get-project (project-id uint))
  (map-get? improvement-projects project-id)
)

(define-read-only (get-volunteer (volunteer principal))
  (map-get? volunteers volunteer)
)

(define-read-only (get-event-participation (event-id uint) (participant principal))
  (map-get? event-participants { event-id: event-id, participant: participant })
)

(define-read-only (get-project-participation (project-id uint) (volunteer principal))
  (map-get? project-volunteers { project-id: project-id, volunteer: volunteer })
)

(define-read-only (get-recognition-award (award-id uint))
  (map-get? recognition-awards award-id)
)

(define-read-only (get-volunteer-stats (volunteer principal))
  (let ((volunteer-data (unwrap! (map-get? volunteers volunteer) ERR-NOT-FOUND)))
    (ok {
      total-hours: (get total-hours volunteer-data),
      events-attended: (get events-attended volunteer-data),
      projects-joined: (get projects-joined volunteer-data),
      recognition-points: (get recognition-points volunteer-data),
      active: (get active volunteer-data)
    })
  )
)

(define-read-only (get-project-stats (project-id uint))
  (let ((project (unwrap! (map-get? improvement-projects project-id) ERR-NOT-FOUND)))
    (ok {
      status: (get status project),
      budget-utilization: (if (> (get budget project) u0)
        (/ (* (get spent project) u100) (get budget project))
        u0
      ),
      volunteer-hours: (get volunteer-hours project),
      completion-percentage: (if (and (is-some (get actual-completion project)) (is-eq (get status project) u1))
        u100
        (if (> (get target-completion project) (get start-date project))
          (/ (* (- block-height (get start-date project)) u100) (- (get target-completion project) (get start-date project)))
          u0
        )
      )
    })
  )
)
