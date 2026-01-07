;; Art Crowdfunding Platform Smart Contract
;; Enables transparent community funding for public art projects

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-project-not-active (err u104))
(define-constant err-already-funded (err u105))
(define-constant err-deadline-passed (err u106))
(define-constant err-goal-not-reached (err u107))
(define-constant err-already-refunded (err u108))
(define-constant err-cannot-refund (err u109))
(define-constant err-invalid-status (err u110))
(define-constant err-milestone-incomplete (err u111))
(define-constant err-insufficient-balance (err u112))
(define-constant err-invalid-milestone (err u113))
(define-constant err-already-completed (err u114))

;; Project status types
(define-constant status-draft u0)
(define-constant status-active u1)
(define-constant status-funded u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)
(define-constant status-failed u6)

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var milestone-counter uint u0)

;; Data Maps
(define-map projects
  { project-id: uint }
  {
    artist: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-goal: uint,
    current-funding: uint,
    deadline: uint,
    status: uint,
    created-at: uint,
    total-milestones: uint,
    completed-milestones: uint,
    withdrawn-amount: uint
  }
)

(define-map project-contributions
  { project-id: uint, contributor: principal }
  { amount: uint, refunded: bool }
)

(define-map contributor-list
  { project-id: uint, index: uint }
  { contributor: principal }
)

(define-map contributor-count
  { project-id: uint }
  { count: uint }
)

(define-map milestones
  { milestone-id: uint }
  {
    project-id: uint,
    description: (string-ascii 300),
    funding-percentage: uint,
    completed: bool,
    completed-at: uint
  }
)

(define-map project-milestones
  { project-id: uint, index: uint }
  { milestone-id: uint }
)

(define-map artist-projects
  { artist: principal, index: uint }
  { project-id: uint }
)

(define-map artist-project-count
  { artist: principal }
  { count: uint }
)

(define-map artist-stats
  { artist: principal }
  {
    total-projects: uint,
    completed-projects: uint,
    total-raised: uint
  }
)

;; Private Functions
(define-private (get-next-project-id)
  (let ((current-id (var-get project-counter)))
    (var-set project-counter (+ current-id u1))
    current-id
  )
)

(define-private (get-next-milestone-id)
  (let ((current-id (var-get milestone-counter)))
    (var-set milestone-counter (+ current-id u1))
    current-id
  )
)

(define-private (add-contributor-to-list (project-id uint) (contributor principal))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? contributor-count { project-id: project-id })))
      (count-value (get count current-count))
    )
    (map-set contributor-list { project-id: project-id, index: count-value } { contributor: contributor })
    (map-set contributor-count { project-id: project-id } { count: (+ count-value u1) })
    true
  )
)

(define-private (add-project-to-artist (artist principal) (project-id uint))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? artist-project-count { artist: artist })))
      (count-value (get count current-count))
    )
    (map-set artist-projects { artist: artist, index: count-value } { project-id: project-id })
    (map-set artist-project-count { artist: artist } { count: (+ count-value u1) })
    true
  )
)

(define-private (update-artist-stats (artist principal) (amount uint) (completed bool))
  (let
    (
      (current-stats (default-to { total-projects: u0, completed-projects: u0, total-raised: u0 }
                                  (map-get? artist-stats { artist: artist })))
    )
    (map-set artist-stats { artist: artist }
      {
        total-projects: (get total-projects current-stats),
        completed-projects: (if completed (+ (get completed-projects current-stats) u1) (get completed-projects current-stats)),
        total-raised: (+ (get total-raised current-stats) amount)
      }
    )
    true
  )
)

;; Public Functions

;; Create a new art project proposal
(define-public (create-project (title (string-ascii 100)) (description (string-ascii 500)) (funding-goal uint) (deadline uint))
  (let
    (
      (project-id (get-next-project-id))
      (artist tx-sender)
    )
    (asserts! (> funding-goal u0) err-invalid-amount)
    (asserts! (> deadline stacks-block-height) err-deadline-passed)
    (map-set projects { project-id: project-id }
      {
        artist: artist,
        title: title,
        description: description,
        funding-goal: funding-goal,
        current-funding: u0,
        deadline: deadline,
        status: status-active,
        created-at: stacks-block-height,
        total-milestones: u0,
        completed-milestones: u0,
        withdrawn-amount: u0
      }
    )
    (add-project-to-artist artist project-id)
    (let
      (
        (current-stats (default-to { total-projects: u0, completed-projects: u0, total-raised: u0 }
                                    (map-get? artist-stats { artist: artist })))
      )
      (map-set artist-stats { artist: artist }
        {
          total-projects: (+ (get total-projects current-stats) u1),
          completed-projects: (get completed-projects current-stats),
          total-raised: (get total-raised current-stats)
        }
      )
    )
    (ok project-id)
  )
)

;; Fund an active art project
(define-public (fund-project (project-id uint) (amount uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (contributor tx-sender)
      (existing-contribution (map-get? project-contributions { project-id: project-id, contributor: contributor }))
    )
    (asserts! (is-eq (get status project) status-active) err-project-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= stacks-block-height (get deadline project)) err-deadline-passed)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (let
      (
        (new-current-funding (+ (get current-funding project) amount))
        (previous-amount (if (is-some existing-contribution) (get amount (unwrap-panic existing-contribution)) u0))
        (new-contribution-amount (+ previous-amount amount))
      )
      (map-set projects { project-id: project-id }
        (merge project { current-funding: new-current-funding })
      )
      (map-set project-contributions { project-id: project-id, contributor: contributor }
        { amount: new-contribution-amount, refunded: false }
      )
      (if (is-none existing-contribution)
        (add-contributor-to-list project-id contributor)
        true
      )
      (if (>= new-current-funding (get funding-goal project))
        (begin
          (map-set projects { project-id: project-id }
            (merge project { current-funding: new-current-funding, status: status-funded })
          )
          (ok true)
        )
        (ok true)
      )
    )
  )
)

;; Add a milestone to a project
(define-public (add-milestone (project-id uint) (description (string-ascii 300)) (funding-percentage uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (milestone-id (get-next-milestone-id))
    )
    (asserts! (is-eq tx-sender (get artist project)) err-unauthorized)
    (asserts! (<= funding-percentage u100) err-invalid-amount)
    (map-set milestones { milestone-id: milestone-id }
      {
        project-id: project-id,
        description: description,
        funding-percentage: funding-percentage,
        completed: false,
        completed-at: u0
      }
    )
    (let
      (
        (current-milestone-count (get total-milestones project))
      )
      (map-set project-milestones { project-id: project-id, index: current-milestone-count } { milestone-id: milestone-id })
      (map-set projects { project-id: project-id }
        (merge project { total-milestones: (+ current-milestone-count u1) })
      )
    )
    (ok milestone-id)
  )
)

;; Complete a milestone
(define-public (complete-milestone (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (project (unwrap! (map-get? projects { project-id: (get project-id milestone) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get artist project)) err-unauthorized)
    (asserts! (not (get completed milestone)) err-already-completed)
    (asserts! (or (is-eq (get status project) status-funded) (is-eq (get status project) status-in-progress)) err-invalid-status)
    (map-set milestones { milestone-id: milestone-id }
      (merge milestone { completed: true, completed-at: stacks-block-height })
    )
    (let
      (
        (new-completed-count (+ (get completed-milestones project) u1))
      )
      (map-set projects { project-id: (get project-id milestone) }
        (merge project { completed-milestones: new-completed-count, status: status-in-progress })
      )
    )
    (ok true)
  )
)

;; Withdraw funds after milestone completion
(define-public (withdraw-funds (project-id uint) (milestone-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get artist project)) err-unauthorized)
    (asserts! (is-eq (get project-id milestone) project-id) err-invalid-milestone)
    (asserts! (get completed milestone) err-milestone-incomplete)
    (let
      (
        (withdrawal-amount (/ (* (get current-funding project) (get funding-percentage milestone)) u100))
        (available-balance (- (get current-funding project) (get withdrawn-amount project)))
      )
      (asserts! (<= withdrawal-amount available-balance) err-insufficient-balance)
      (try! (as-contract (stx-transfer? withdrawal-amount tx-sender (get artist project))))
      (map-set projects { project-id: project-id }
        (merge project { withdrawn-amount: (+ (get withdrawn-amount project) withdrawal-amount) })
      )
      (update-artist-stats (get artist project) withdrawal-amount false)
      (ok withdrawal-amount)
    )
  )
)

;; Request refund for failed or cancelled project
(define-public (request-refund (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (contribution (unwrap! (map-get? project-contributions { project-id: project-id, contributor: tx-sender }) err-not-found))
    )
    (asserts! (not (get refunded contribution)) err-already-refunded)
    (asserts! (or (is-eq (get status project) status-cancelled) 
                  (and (is-eq (get status project) status-active) (> stacks-block-height (get deadline project)) (< (get current-funding project) (get funding-goal project))))
              err-cannot-refund)
    (let
      (
        (refund-amount (get amount contribution))
      )
      (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))
      (map-set project-contributions { project-id: project-id, contributor: tx-sender }
        (merge contribution { refunded: true })
      )
      (ok refund-amount)
    )
  )
)

;; Update project status
(define-public (update-project-status (project-id uint) (new-status uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get artist project)) err-unauthorized)
    (map-set projects { project-id: project-id }
      (merge project { status: new-status })
    )
    (if (is-eq new-status status-completed)
      (update-artist-stats (get artist project) u0 true)
      true
    )
    (ok true)
  )
)

;; Read-only functions

;; Get project details
(define-read-only (get-project-details (project-id uint))
  (map-get? projects { project-id: project-id })
)

;; Get contribution amount for a contributor
(define-read-only (get-contribution-amount (project-id uint) (contributor principal))
  (map-get? project-contributions { project-id: project-id, contributor: contributor })
)

;; Get milestone information
(define-read-only (get-milestone-info (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

;; Get project funding status
(define-read-only (get-project-funding-status (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok {
      current-funding: (get current-funding project),
      funding-goal: (get funding-goal project),
      percentage-funded: (/ (* (get current-funding project) u100) (get funding-goal project)),
      status: (get status project)
    })
    err-not-found
  )
)

;; Get artist statistics
(define-read-only (get-artist-stats (artist principal))
  (map-get? artist-stats { artist: artist })
)

;; Get artist project by index
(define-read-only (get-artist-project (artist principal) (index uint))
  (map-get? artist-projects { artist: artist, index: index })
)

;; Get artist project count
(define-read-only (get-artist-project-count (artist principal))
  (map-get? artist-project-count { artist: artist })
)

;; Get contributor by index for a project
(define-read-only (get-contributor (project-id uint) (index uint))
  (map-get? contributor-list { project-id: project-id, index: index })
)

;; Get total contributor count for a project
(define-read-only (get-contributor-count (project-id uint))
  (map-get? contributor-count { project-id: project-id })
)

;; Get project milestone by index
(define-read-only (get-project-milestone (project-id uint) (index uint))
  (map-get? project-milestones { project-id: project-id, index: index })
)

;; Get current project counter
(define-read-only (get-project-counter)
  (ok (var-get project-counter))
)

;; Get current milestone counter
(define-read-only (get-milestone-counter)
  (ok (var-get milestone-counter))
)

;; title: art-funding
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

