;; Supply Chain Advisory Platform Contract
;; A Clarity smart contract for managing logistics consulting services

;; Define constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PARAMETER (err u103))

;; Data variables
(define-data-var next-project-id uint u1)
(define-data-var platform-fee uint u50)

;; Data maps
(define-map consulting-projects
  { project-id: uint }
  {
    client: principal,
    consultant: principal,
    project-type: (string-ascii 50),
    status: (string-ascii 20),
    budget: uint,
    completion-score: uint,
    created-at: uint
  }
)

(define-map consultant-profiles
  { consultant: principal }
  {
    expertise: (string-ascii 100),
    rating: uint,
    completed-projects: uint,
    is-verified: bool
  }
)

(define-map project-assessments
  { project-id: uint }
  {
    network-optimization: uint,
    process-improvement: uint,
    technology-implementation: uint,
    performance-measurement: uint,
    final-score: uint
  }
)

;; Public functions
(define-public (register-consultant (expertise (string-ascii 100)))
  (begin
    (asserts! (is-none (map-get? consultant-profiles { consultant: tx-sender })) ERR_ALREADY_EXISTS)
    (map-set consultant-profiles
      { consultant: tx-sender }
      {
        expertise: expertise,
        rating: u0,
        completed-projects: u0,
        is-verified: false
      }
    )
    (ok true)
  )
)

(define-public (create-project (consultant principal) (project-type (string-ascii 50)) (budget uint))
  (let
    (
      (project-id (var-get next-project-id))
    )
    (asserts! (> budget u0) ERR_INVALID_PARAMETER)
    (asserts! (is-some (map-get? consultant-profiles { consultant: consultant })) ERR_NOT_FOUND)
    
    (map-set consulting-projects
      { project-id: project-id }
      {
        client: tx-sender,
        consultant: consultant,
        project-type: project-type,
        status: "active",
        budget: budget,
        completion-score: u0,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-project-id (+ project-id u1))
    (ok project-id)
  )
)

(define-public (submit-assessment 
  (project-id uint) 
  (network-opt uint) 
  (process-imp uint) 
  (tech-impl uint) 
  (perf-measure uint)
)
  (let
    (
      (project (unwrap! (map-get? consulting-projects { project-id: project-id }) ERR_NOT_FOUND))
      (final-score (/ (+ network-opt process-imp tech-impl perf-measure) u4))
    )
    (asserts! (is-eq (get consultant project) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status project) "active") ERR_INVALID_PARAMETER)
    
    (map-set project-assessments
      { project-id: project-id }
      {
        network-optimization: network-opt,
        process-improvement: process-imp,
        technology-implementation: tech-impl,
        performance-measurement: perf-measure,
        final-score: final-score
      }
    )
    
    (map-set consulting-projects
      { project-id: project-id }
      (merge project { completion-score: final-score })
    )
    
    (ok final-score)
  )
)

(define-public (complete-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? consulting-projects { project-id: project-id }) ERR_NOT_FOUND))
      (consultant-data (unwrap! (map-get? consultant-profiles { consultant: (get consultant project) }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq (get client project) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status project) "active") ERR_INVALID_PARAMETER)
    
    (map-set consulting-projects
      { project-id: project-id }
      (merge project { status: "completed" })
    )
    
    (map-set consultant-profiles
      { consultant: (get consultant project) }
      (merge consultant-data 
        { 
          completed-projects: (+ (get completed-projects consultant-data) u1),
          rating: (/ (+ (get rating consultant-data) (get completion-score project)) u2)
        }
      )
    )
    
    (ok true)
  )
)

(define-public (verify-consultant (consultant principal))
  (let
    (
      (consultant-data (unwrap! (map-get? consultant-profiles { consultant: consultant }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set consultant-profiles
      { consultant: consultant }
      (merge consultant-data { is-verified: true })
    )
    
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= new-fee u100) ERR_INVALID_PARAMETER)
    (var-set platform-fee new-fee)
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-project (project-id uint))
  (map-get? consulting-projects { project-id: project-id })
)

(define-read-only (get-consultant-profile (consultant principal))
  (map-get? consultant-profiles { consultant: consultant })
)

(define-read-only (get-project-assessment (project-id uint))
  (map-get? project-assessments { project-id: project-id })
)

(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

(define-read-only (get-next-project-id)
  (var-get next-project-id)
)


;; title: supply-chain-advisor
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

