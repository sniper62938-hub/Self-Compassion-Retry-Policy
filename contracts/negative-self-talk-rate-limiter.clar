;; negative-self-talk-rate-limiter
;; Implements token bucket rate limiting for internal criticism
;; Users can submit negative thoughts, but the contract enforces cooling-off periods
;; that increase exponentially with repeated submissions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-rate-limited (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-not-found (err u103))

;; Token bucket configuration
(define-constant max-tokens u10)
(define-constant refill-rate u1) ;; tokens per block
(define-constant base-backoff-blocks u10)
(define-constant max-backoff-blocks u1000)

;; Data Variables
(define-data-var total-thoughts-submitted uint u0)
(define-data-var total-rate-limit-violations uint u0)

;; Data Maps
;; Token bucket state for each user
(define-map token-buckets
  principal
  {
    tokens: uint,
    last-refill-block: uint,
    consecutive-violations: uint,
    last-submission-block: uint
  }
)

;; Thought history
(define-map thought-history
  { user: principal, thought-id: uint }
  {
    content: (string-ascii 256),
    submitted-at: uint,
    backoff-applied: uint
  }
)

;; User statistics
(define-map user-stats
  principal
  {
    total-thoughts: uint,
    total-violations: uint,
    current-streak: uint
  }
)

;; Private Functions

;; Calculate exponential backoff based on consecutive violations
(define-private (calculate-backoff (violations uint))
  (let
    (
      (exponent (if (> violations u5) u5 violations))
      (backoff (* base-backoff-blocks (pow u2 exponent)))
    )
    (if (> backoff max-backoff-blocks)
      max-backoff-blocks
      backoff
    )
  )
)

;; Refill tokens based on blocks elapsed
(define-private (refill-tokens (current-tokens uint) (blocks-elapsed uint))
  (let
    (
      (tokens-to-add (* blocks-elapsed refill-rate))
      (new-tokens (+ current-tokens tokens-to-add))
    )
    (if (> new-tokens max-tokens)
      max-tokens
      new-tokens
    )
  )
)

;; Get or initialize bucket for user
(define-private (get-or-init-bucket (user principal))
  (match (map-get? token-buckets user)
    bucket bucket
    {
      tokens: max-tokens,
      last-refill-block: stacks-block-height,
      consecutive-violations: u0,
      last-submission-block: u0
    }
  )
)

;; Update bucket state after refill
(define-private (update-bucket-refill (user principal) (bucket {tokens: uint, last-refill-block: uint, consecutive-violations: uint, last-submission-block: uint}))
  (let
    (
      (blocks-elapsed (- stacks-block-height (get last-refill-block bucket)))
      (new-tokens (refill-tokens (get tokens bucket) blocks-elapsed))
    )
    {
      tokens: new-tokens,
      last-refill-block: stacks-block-height,
      consecutive-violations: (get consecutive-violations bucket),
      last-submission-block: (get last-submission-block bucket)
    }
  )
)

;; Public Functions

;; Submit a negative thought (subject to rate limiting)
(define-public (submit-thought (content (string-ascii 256)))
  (let
    (
      (user tx-sender)
      (bucket (get-or-init-bucket user))
      (updated-bucket (update-bucket-refill user bucket))
      (current-tokens (get tokens updated-bucket))
      (violations (get consecutive-violations updated-bucket))
      (required-backoff (calculate-backoff violations))
      (blocks-since-last (- stacks-block-height (get last-submission-block updated-bucket)))
      (user-stat (default-to {total-thoughts: u0, total-violations: u0, current-streak: u0}
                             (map-get? user-stats user)))
      (thought-id (get total-thoughts user-stat))
    )
    ;; Check if user is in backoff period
    (asserts! (or (is-eq (get last-submission-block updated-bucket) u0)
                  (>= blocks-since-last required-backoff))
              err-rate-limited)
    
    ;; Check if user has tokens available
    (if (> current-tokens u0)
      (begin
        ;; Consume token and record thought
        (map-set token-buckets user
          (merge updated-bucket {
            tokens: (- current-tokens u1),
            consecutive-violations: u0,
            last-submission-block: stacks-block-height
          })
        )
        
        ;; Record thought
        (map-set thought-history
          { user: user, thought-id: thought-id }
          {
            content: content,
            submitted-at: stacks-block-height,
            backoff-applied: u0
          }
        )
        
        ;; Update user stats
        (map-set user-stats user
          (merge user-stat {
            total-thoughts: (+ (get total-thoughts user-stat) u1),
            current-streak: (+ (get current-streak user-stat) u1)
          })
        )
        
        ;; Update global counter
        (var-set total-thoughts-submitted (+ (var-get total-thoughts-submitted) u1))
        
        (ok thought-id)
      )
      ;; Rate limited - increment violations
      (begin
        (map-set token-buckets user
          (merge updated-bucket {
            consecutive-violations: (+ violations u1)
          })
        )
        
        ;; Update violation stats
        (map-set user-stats user
          (merge user-stat {
            total-violations: (+ (get total-violations user-stat) u1),
            current-streak: u0
          })
        )
        
        (var-set total-rate-limit-violations (+ (var-get total-rate-limit-violations) u1))
        
        err-rate-limited
      )
    )
  )
)

;; Reset user's consecutive violations (compassionate reset)
(define-public (reset-violations)
  (let
    (
      (user tx-sender)
      (bucket (get-or-init-bucket user))
    )
    (map-set token-buckets user
      (merge bucket { consecutive-violations: u0 })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get available tokens for user
(define-read-only (get-available-tokens (user principal))
  (let
    (
      (bucket (get-or-init-bucket user))
      (updated-bucket (update-bucket-refill user bucket))
    )
    (ok (get tokens updated-bucket))
  )
)

;; Get current backoff period for user
(define-read-only (get-backoff-period (user principal))
  (let
    (
      (bucket (get-or-init-bucket user))
      (violations (get consecutive-violations bucket))
    )
    (ok (calculate-backoff violations))
  )
)

;; Get blocks until user can submit again
(define-read-only (get-blocks-until-ready (user principal))
  (let
    (
      (bucket (get-or-init-bucket user))
      (violations (get consecutive-violations bucket))
      (required-backoff (calculate-backoff violations))
      (blocks-since-last (- stacks-block-height (get last-submission-block bucket)))
    )
    (if (>= blocks-since-last required-backoff)
      (ok u0)
      (ok (- required-backoff blocks-since-last))
    )
  )
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats user))
)

;; Get thought by ID
(define-read-only (get-thought (user principal) (thought-id uint))
  (ok (map-get? thought-history { user: user, thought-id: thought-id }))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-thoughts: (var-get total-thoughts-submitted),
    total-violations: (var-get total-rate-limit-violations)
  })
)

;; Get bucket state for user
(define-read-only (get-bucket-state (user principal))
  (let
    (
      (bucket (get-or-init-bucket user))
      (updated-bucket (update-bucket-refill user bucket))
    )
    (ok updated-bucket)
  )
)

;; title: negative-self-talk-rate-limiter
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

