;; Economic Development Coordinator Contract
;; Manages small business support, workforce development, economic indicators, and community planning

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-status (err u106))

;; Data Variables
(define-data-var total-businesses uint u0)
(define-data-var total-training-programs uint u0)
(define-data-var total-grants-distributed uint u0)
(define-data-var economic-development-fund uint u0)
(define-data-var next-indicator-id uint u1)

;; Data Maps

;; Business Registry
(define-map businesses
  { business-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    category: (string-ascii 50),
    registration-block: uint,
    total-support-received: uint,
    status: (string-ascii 20),
    employees: uint
  }
)

;; Business Grants
(define-map business-grants
  { business-id: uint, grant-id: uint }
  {
    amount: uint,
    purpose: (string-ascii 200),
    disbursed-block: uint,
    status: (string-ascii 20)
  }
)

;; Training Programs
(define-map training-programs
  { program-id: uint }
  {
    coordinator: principal,
    name: (string-ascii 100),
    category: (string-ascii 50),
    capacity: uint,
    enrolled: uint,
    start-block: uint,
    duration: uint,
    certification-offered: bool
  }
)

;; Training Enrollments
(define-map training-enrollments
  { program-id: uint, participant: principal }
  {
    enrollment-block: uint,
    completion-status: (string-ascii 20),
    certification-awarded: bool
  }
)

;; Economic Indicators
(define-map economic-indicators
  { indicator-id: uint }
  {
    name: (string-ascii 100),
    value: uint,
    recorded-block: uint,
    category: (string-ascii 50),
    recorder: principal
  }
)

;; Job Placements
(define-map job-placements
  { placement-id: uint }
  {
    worker: principal,
    business-id: uint,
    program-id: uint,
    placement-block: uint,
    job-title: (string-ascii 100),
    wage-level: uint
  }
)

;; Development Plans
(define-map development-plans
  { plan-id: uint }
  {
    title: (string-ascii 100),
    creator: principal,
    created-block: uint,
    target-completion: uint,
    budget: uint,
    status: (string-ascii 20),
    priority: uint
  }
)

;; Mentorship Matches
(define-map mentorship-matches
  { match-id: uint }
  {
    mentor: principal,
    business-id: uint,
    start-block: uint,
    status: (string-ascii 20),
    hours-committed: uint
  }
)

;; Read-only functions

(define-read-only (get-business (business-id uint))
  (map-get? businesses { business-id: business-id })
)

(define-read-only (get-training-program (program-id uint))
  (map-get? training-programs { program-id: program-id })
)

(define-read-only (get-enrollment-status (program-id uint) (participant principal))
  (map-get? training-enrollments { program-id: program-id, participant: participant })
)

(define-read-only (get-economic-indicator (indicator-id uint))
  (map-get? economic-indicators { indicator-id: indicator-id })
)

(define-read-only (get-development-plan (plan-id uint))
  (map-get? development-plans { plan-id: plan-id })
)

(define-read-only (get-business-grant (business-id uint) (grant-id uint))
  (map-get? business-grants { business-id: business-id, grant-id: grant-id })
)

(define-read-only (get-total-businesses)
  (ok (var-get total-businesses))
)

(define-read-only (get-total-training-programs)
  (ok (var-get total-training-programs))
)

(define-read-only (get-development-fund-balance)
  (ok (var-get economic-development-fund))
)

(define-read-only (get-total-grants-distributed)
  (ok (var-get total-grants-distributed))
)

;; Public functions

;; Business Registration
(define-public (register-business (name (string-ascii 100)) (category (string-ascii 50)) (employees uint))
  (let
    (
      (business-id (+ (var-get total-businesses) u1))
    )
    (asserts! (> (len name) u0) err-invalid-amount)
    (map-set businesses
      { business-id: business-id }
      {
        owner: tx-sender,
        name: name,
        category: category,
        registration-block: stacks-block-height,
        total-support-received: u0,
        status: "active",
        employees: employees
      }
    )
    (var-set total-businesses business-id)
    (ok business-id)
  )
)

;; Award Business Grant
(define-public (award-business-grant (business-id uint) (grant-id uint) (amount uint) (purpose (string-ascii 200)))
  (let
    (
      (business (unwrap! (get-business business-id) err-not-found))
      (current-fund (var-get economic-development-fund))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= current-fund amount) err-insufficient-funds)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set business-grants
      { business-id: business-id, grant-id: grant-id }
      {
        amount: amount,
        purpose: purpose,
        disbursed-block: stacks-block-height,
        status: "disbursed"
      }
    )
    
    (map-set businesses
      { business-id: business-id }
      (merge business { total-support-received: (+ (get total-support-received business) amount) })
    )
    
    (var-set economic-development-fund (- current-fund amount))
    (var-set total-grants-distributed (+ (var-get total-grants-distributed) amount))
    (ok true)
  )
)

;; Create Training Program
(define-public (create-training-program 
  (name (string-ascii 100)) 
  (category (string-ascii 50))
  (capacity uint)
  (duration uint)
  (certification-offered bool))
  (let
    (
      (program-id (+ (var-get total-training-programs) u1))
    )
    (asserts! (> capacity u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-amount)
    
    (map-set training-programs
      { program-id: program-id }
      {
        coordinator: tx-sender,
        name: name,
        category: category,
        capacity: capacity,
        enrolled: u0,
        start-block: stacks-block-height,
        duration: duration,
        certification-offered: certification-offered
      }
    )
    (var-set total-training-programs program-id)
    (ok program-id)
  )
)

;; Enroll in Training Program
(define-public (enroll-in-training (program-id uint))
  (let
    (
      (program (unwrap! (get-training-program program-id) err-not-found))
    )
    (asserts! (< (get enrolled program) (get capacity program)) err-invalid-amount)
    (asserts! (is-none (get-enrollment-status program-id tx-sender)) err-already-exists)
    
    (map-set training-enrollments
      { program-id: program-id, participant: tx-sender }
      {
        enrollment-block: stacks-block-height,
        completion-status: "enrolled",
        certification-awarded: false
      }
    )
    
    (map-set training-programs
      { program-id: program-id }
      (merge program { enrolled: (+ (get enrolled program) u1) })
    )
    (ok true)
  )
)

;; Complete Training Program
(define-public (complete-training (program-id uint) (participant principal))
  (let
    (
      (program (unwrap! (get-training-program program-id) err-not-found))
      (enrollment (unwrap! (get-enrollment-status program-id participant) err-not-found))
    )
    (asserts! (is-eq tx-sender (get coordinator program)) err-unauthorized)
    
    (map-set training-enrollments
      { program-id: program-id, participant: participant }
      (merge enrollment { 
        completion-status: "completed",
        certification-awarded: (get certification-offered program)
      })
    )
    (ok true)
  )
)

;; Record Job Placement
(define-public (record-job-placement 
  (placement-id uint)
  (worker principal)
  (business-id uint)
  (program-id uint)
  (job-title (string-ascii 100))
  (wage-level uint))
  (begin
    (asserts! (is-some (get-business business-id)) err-not-found)
    (asserts! (is-some (get-training-program program-id)) err-not-found)
    
    (map-set job-placements
      { placement-id: placement-id }
      {
        worker: worker,
        business-id: business-id,
        program-id: program-id,
        placement-block: stacks-block-height,
        job-title: job-title,
        wage-level: wage-level
      }
    )
    (ok true)
  )
)

;; Record Economic Indicator
(define-public (record-economic-indicator 
  (name (string-ascii 100))
  (value uint)
  (category (string-ascii 50)))
  (let
    (
      (indicator-id (var-get next-indicator-id))
    )
    (map-set economic-indicators
      { indicator-id: indicator-id }
      {
        name: name,
        value: value,
        recorded-block: stacks-block-height,
        category: category,
        recorder: tx-sender
      }
    )
    (var-set next-indicator-id (+ indicator-id u1))
    (ok indicator-id)
  )
)

;; Create Development Plan
(define-public (create-development-plan
  (plan-id uint)
  (title (string-ascii 100))
  (target-completion uint)
  (budget uint)
  (priority uint))
  (begin
    (asserts! (> budget u0) err-invalid-amount)
    (asserts! (> target-completion stacks-block-height) err-invalid-amount)
    
    (map-set development-plans
      { plan-id: plan-id }
      {
        title: title,
        creator: tx-sender,
        created-block: stacks-block-height,
        target-completion: target-completion,
        budget: budget,
        status: "planning",
        priority: priority
      }
    )
    (ok true)
  )
)

;; Update Development Plan Status
(define-public (update-plan-status (plan-id uint) (new-status (string-ascii 20)))
  (let
    (
      (plan (unwrap! (get-development-plan plan-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set development-plans
      { plan-id: plan-id }
      (merge plan { status: new-status })
    )
    (ok true)
  )
)

;; Create Mentorship Match
(define-public (create-mentorship-match
  (match-id uint)
  (business-id uint)
  (hours-committed uint))
  (begin
    (asserts! (is-some (get-business business-id)) err-not-found)
    (asserts! (> hours-committed u0) err-invalid-amount)
    
    (map-set mentorship-matches
      { match-id: match-id }
      {
        mentor: tx-sender,
        business-id: business-id,
        start-block: stacks-block-height,
        status: "active",
        hours-committed: hours-committed
      }
    )
    (ok true)
  )
)

;; Fund Development Account
(define-public (fund-development-account (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set economic-development-fund (+ (var-get economic-development-fund) amount))
    (ok true)
  )
)

;; Update Business Status
(define-public (update-business-status (business-id uint) (new-status (string-ascii 20)))
  (let
    (
      (business (unwrap! (get-business business-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner business)) err-unauthorized)
    
    (map-set businesses
      { business-id: business-id }
      (merge business { status: new-status })
    )
    (ok true)
  )
)

;; Update Business Employee Count
(define-public (update-employee-count (business-id uint) (new-count uint))
  (let
    (
      (business (unwrap! (get-business business-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner business)) err-unauthorized)
    
    (map-set businesses
      { business-id: business-id }
      (merge business { employees: new-count })
    )
    (ok true)
  )
)

