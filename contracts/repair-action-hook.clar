;; repair-action-hook
;; Automatically pairs critical thoughts with constructive actions
;; Every problem logged must include a repair action, creating an unbreakable
;; link between criticism and forward momentum

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-completed (err u203))
(define-constant err-invalid-state (err u204))

;; Reward configuration
(define-constant completion-reward u100)
(define-constant streak-bonus u50)
(define-constant streak-threshold u5)

;; Data Variables
(define-data-var total-actions-logged uint u0)
(define-data-var total-actions-completed uint u0)
(define-data-var total-rewards-distributed uint u0)

;; Data Maps

;; Action registry - links problems to repair actions
(define-map action-registry
  { user: principal, action-id: uint }
  {
    problem: (string-ascii 256),
    repair-action: (string-ascii 256),
    created-at: uint,
    completed-at: (optional uint),
    status: (string-ascii 20),
    reward-claimed: bool
  }
)

;; User action statistics
(define-map user-action-stats
  principal
  {
    total-logged: uint,
    total-completed: uint,
    current-streak: uint,
    longest-streak: uint,
    total-rewards: uint
  }
)

;; Problem-solution patterns (learning from history)
(define-map problem-patterns
  { user: principal, pattern-id: uint }
  {
    problem-type: (string-ascii 128),
    successful-action: (string-ascii 256),
    success-count: uint
  }
)

;; Completion verification
(define-map completion-verification
  { user: principal, action-id: uint }
  {
    verified: bool,
    verified-at: uint,
    notes: (string-ascii 256)
  }
)

;; Private Functions

;; Get or initialize user stats
(define-private (get-or-init-stats (user principal))
  (default-to
    {
      total-logged: u0,
      total-completed: u0,
      current-streak: u0,
      longest-streak: u0,
      total-rewards: u0
    }
    (map-get? user-action-stats user)
  )
)

;; Calculate completion reward based on streak
(define-private (calculate-reward (streak uint))
  (if (>= streak streak-threshold)
    (+ completion-reward (* streak-bonus (/ streak streak-threshold)))
    completion-reward
  )
)

;; Update streak information
(define-private (update-streak (current-streak uint) (longest-streak uint))
  (let
    (
      (new-streak (+ current-streak u1))
    )
    {
      current-streak: new-streak,
      longest-streak: (if (> new-streak longest-streak) new-streak longest-streak)
    }
  )
)

;; Public Functions

;; Log a problem with required repair action
(define-public (log-problem-with-action (problem (string-ascii 256)) (repair-action (string-ascii 256)))
  (let
    (
      (user tx-sender)
      (stats (get-or-init-stats user))
      (action-id (get total-logged stats))
    )
    ;; Validate inputs
    (asserts! (> (len problem) u0) err-invalid-input)
    (asserts! (> (len repair-action) u0) err-invalid-input)
    
    ;; Create action record
    (map-set action-registry
      { user: user, action-id: action-id }
      {
        problem: problem,
        repair-action: repair-action,
        created-at: stacks-block-height,
        completed-at: none,
        status: "pending",
        reward-claimed: false
      }
    )
    
    ;; Update user stats
    (map-set user-action-stats user
      (merge stats {
        total-logged: (+ (get total-logged stats) u1)
      })
    )
    
    ;; Update global counter
    (var-set total-actions-logged (+ (var-get total-actions-logged) u1))
    
    (ok action-id)
  )
)

;; Mark action as completed
(define-public (complete-action (action-id uint))
  (let
    (
      (user tx-sender)
      (action-key { user: user, action-id: action-id })
      (action (unwrap! (map-get? action-registry action-key) err-not-found))
      (stats (get-or-init-stats user))
      (streak-update (update-streak (get current-streak stats) (get longest-streak stats)))
      (reward (calculate-reward (get current-streak streak-update)))
    )
    ;; Verify action exists and is not already completed
    (asserts! (is-eq (get status action) "pending") err-already-completed)
    
    ;; Update action status
    (map-set action-registry action-key
      (merge action {
        completed-at: (some stacks-block-height),
        status: "completed"
      })
    )
    
    ;; Update user stats with streak
    (map-set user-action-stats user
      (merge stats {
        total-completed: (+ (get total-completed stats) u1),
        current-streak: (get current-streak streak-update),
        longest-streak: (get longest-streak streak-update),
        total-rewards: (+ (get total-rewards stats) reward)
      })
    )
    
    ;; Update global counters
    (var-set total-actions-completed (+ (var-get total-actions-completed) u1))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward))
    
    (ok reward)
  )
)

;; Verify completion with notes
(define-public (verify-completion (action-id uint) (notes (string-ascii 256)))
  (let
    (
      (user tx-sender)
      (action-key { user: user, action-id: action-id })
      (action (unwrap! (map-get? action-registry action-key) err-not-found))
    )
    ;; Verify action is completed
    (asserts! (is-eq (get status action) "completed") err-invalid-state)
    
    ;; Record verification
    (map-set completion-verification action-key
      {
        verified: true,
        verified-at: stacks-block-height,
        notes: notes
      }
    )
    
    (ok true)
  )
)

;; Break streak (for accountability)
(define-public (break-streak)
  (let
    (
      (user tx-sender)
      (stats (get-or-init-stats user))
    )
    (map-set user-action-stats user
      (merge stats { current-streak: u0 })
    )
    (ok true)
  )
)

;; Log a successful problem-solution pattern
(define-public (log-pattern (problem-type (string-ascii 128)) (successful-action (string-ascii 256)))
  (let
    (
      (user tx-sender)
      (stats (get-or-init-stats user))
      (pattern-id (get total-completed stats))
      (pattern-key { user: user, pattern-id: pattern-id })
    )
    (asserts! (> (len problem-type) u0) err-invalid-input)
    (asserts! (> (len successful-action) u0) err-invalid-input)
    
    (map-set problem-patterns pattern-key
      {
        problem-type: problem-type,
        successful-action: successful-action,
        success-count: u1
      }
    )
    
    (ok pattern-id)
  )
)

;; Increment pattern success count
(define-public (increment-pattern-success (pattern-id uint))
  (let
    (
      (user tx-sender)
      (pattern-key { user: user, pattern-id: pattern-id })
      (pattern (unwrap! (map-get? problem-patterns pattern-key) err-not-found))
    )
    (map-set problem-patterns pattern-key
      (merge pattern {
        success-count: (+ (get success-count pattern) u1)
      })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get action details
(define-read-only (get-action (user principal) (action-id uint))
  (ok (map-get? action-registry { user: user, action-id: action-id }))
)

;; Get user action statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-action-stats user))
)

;; Get completion verification
(define-read-only (get-verification (user principal) (action-id uint))
  (ok (map-get? completion-verification { user: user, action-id: action-id }))
)

;; Get problem pattern
(define-read-only (get-pattern (user principal) (pattern-id uint))
  (ok (map-get? problem-patterns { user: user, pattern-id: pattern-id }))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-logged: (var-get total-actions-logged),
    total-completed: (var-get total-actions-completed),
    total-rewards: (var-get total-rewards-distributed),
    completion-rate: (if (> (var-get total-actions-logged) u0)
                       (/ (* (var-get total-actions-completed) u100) (var-get total-actions-logged))
                       u0)
  })
)

;; Get user completion rate
(define-read-only (get-completion-rate (user principal))
  (let
    (
      (stats (get-or-init-stats user))
      (logged (get total-logged stats))
      (completed (get total-completed stats))
    )
    (ok (if (> logged u0)
          (/ (* completed u100) logged)
          u0))
  )
)

;; Check if action is completed
(define-read-only (is-action-completed (user principal) (action-id uint))
  (match (map-get? action-registry { user: user, action-id: action-id })
    action (ok (is-eq (get status action) "completed"))
    (ok false)
  )
)

;; Get current reward for completion
(define-read-only (get-current-reward (user principal))
  (let
    (
      (stats (get-or-init-stats user))
      (streak (get current-streak stats))
    )
    (ok (calculate-reward streak))
  )
)

;; title: repair-action-hook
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

