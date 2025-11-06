;; title: pomodoro-adaptive
;; version: 1.0.0
;; summary: Adaptive Pomodoro timer that tunes session lengths based on weekly performance
;; description: Manages focus sessions with performance tracking and adaptive recommendations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-completed (err u102))
(define-constant err-already-abandoned (err u103))
(define-constant err-invalid-duration (err u104))
(define-constant err-session-not-started (err u105))
(define-constant err-unauthorized (err u106))

;; Minimum and maximum session durations (in seconds)
(define-constant min-session-duration u300)   ;; 5 minutes
(define-constant max-session-duration u7200)  ;; 2 hours
(define-constant default-session-duration u1500) ;; 25 minutes

;; Break calculation ratios
(define-constant short-break-ratio u5)  ;; 1:5 ratio (5 min break per 25 min work)
(define-constant long-break-ratio u3)   ;; 1:3 ratio for longer sessions

;; Performance thresholds
(define-constant excellent-completion-rate u80)  ;; 80% or above
(define-constant good-completion-rate u60)       ;; 60-79%
(define-constant poor-completion-rate u40)       ;; Below 40%

;; Data Variables
(define-data-var session-nonce uint u0)

;; Data Maps

;; Session tracking: stores individual focus session data
(define-map sessions
  { session-id: uint }
  {
    user: principal,
    start-time: uint,
    duration: uint,
    completed: bool,
    abandoned: bool,
    end-time: (optional uint)
  }
)

;; User statistics: aggregates weekly performance metrics
(define-map user-stats
  { user: principal }
  {
    total-sessions: uint,
    completed-sessions: uint,
    abandoned-sessions: uint,
    total-focus-time: uint,
    last-updated: uint,
    recommended-duration: uint
  }
)

;; Public Functions

;; Create a new focus session
(define-public (create-session (duration uint))
  (let
    (
      (session-id (+ (var-get session-nonce) u1))
      (current-time stacks-block-height)
      (validated-duration (validate-duration duration))
    )
    (asserts! (is-ok validated-duration) validated-duration)
    (map-set sessions
      { session-id: session-id }
      {
        user: tx-sender,
        start-time: current-time,
        duration: (unwrap-panic validated-duration),
        completed: false,
        abandoned: false,
        end-time: none
      }
    )
    (var-set session-nonce session-id)
    (initialize-user-stats-if-needed tx-sender)
    (ok session-id)
  )
)

;; Mark a session as completed
(define-public (complete-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? sessions { session-id: session-id }) err-not-found))
      (user (get user session))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq user tx-sender) err-unauthorized)
    (asserts! (not (get completed session)) err-already-completed)
    (asserts! (not (get abandoned session)) err-already-abandoned)
    
    ;; Update session
    (map-set sessions
      { session-id: session-id }
      (merge session {
        completed: true,
        end-time: (some current-time)
      })
    )
    
    ;; Update user statistics
    (update-user-stats-on-completion tx-sender (get duration session))
    (ok true)
  )
)

;; Mark a session as abandoned
(define-public (abandon-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? sessions { session-id: session-id }) err-not-found))
      (user (get user session))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq user tx-sender) err-unauthorized)
    (asserts! (not (get completed session)) err-already-completed)
    (asserts! (not (get abandoned session)) err-already-abandoned)
    
    ;; Update session
    (map-set sessions
      { session-id: session-id }
      (merge session {
        abandoned: true,
        end-time: (some current-time)
      })
    )
    
    ;; Update user statistics
    (update-user-stats-on-abandonment tx-sender)
    (ok true)
  )
)

;; Reset weekly statistics (can be called by user)
(define-public (reset-weekly-stats)
  (let
    (
      (stats (get-user-stats-or-default tx-sender))
    )
    (map-set user-stats
      { user: tx-sender }
      {
        total-sessions: u0,
        completed-sessions: u0,
        abandoned-sessions: u0,
        total-focus-time: u0,
        last-updated: stacks-block-height,
        recommended-duration: (get recommended-duration stats)
      }
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get session details
(define-read-only (get-session (session-id uint))
  (map-get? sessions { session-id: session-id })
)

;; Get user statistics
(define-read-only (get-user-statistics (user principal))
  (map-get? user-stats { user: user })
)

;; Calculate completion rate percentage
(define-read-only (get-completion-rate (user principal))
  (let
    (
      (stats (get-user-stats-or-default user))
      (total (get total-sessions stats))
      (completed (get completed-sessions stats))
    )
    (if (is-eq total u0)
      u0
      (/ (* completed u100) total)
    )
  )
)

;; Get recommended session duration based on performance
(define-read-only (get-recommended-duration (user principal))
  (let
    (
      (stats (get-user-stats-or-default user))
      (completion-rate (get-completion-rate user))
      (current-duration (get recommended-duration stats))
      (increased-duration (+ current-duration (/ current-duration u10)))
      (decreased-duration (- current-duration (/ current-duration u7)))
    )
    (if (>= completion-rate excellent-completion-rate)
      ;; Excellent performance: suggest increasing duration by 10%
      (if (<= increased-duration max-session-duration) increased-duration max-session-duration)
      (if (>= completion-rate good-completion-rate)
        ;; Good performance: keep current duration
        current-duration
        ;; Poor performance: suggest decreasing duration by 15%
        (if (>= decreased-duration min-session-duration) decreased-duration min-session-duration)
      )
    )
  )
)

;; Calculate appropriate break duration
(define-read-only (calculate-break-duration (session-duration uint))
  (if (> session-duration u3000)  ;; If session > 50 minutes
    (/ session-duration long-break-ratio)  ;; Longer break ratio
    (/ session-duration short-break-ratio) ;; Standard break ratio
  )
)

;; Get current session nonce
(define-read-only (get-session-count)
  (ok (var-get session-nonce))
)

;; Check if session is active
(define-read-only (is-session-active (session-id uint))
  (match (map-get? sessions { session-id: session-id })
    session (ok (and 
      (not (get completed session)) 
      (not (get abandoned session))
    ))
    err-not-found
  )
)

;; Private Functions

;; Validate session duration
(define-private (validate-duration (duration uint))
  (if (and (>= duration min-session-duration) (<= duration max-session-duration))
    (ok duration)
    err-invalid-duration
  )
)

;; Initialize user stats if they don't exist
(define-private (initialize-user-stats-if-needed (user principal))
  (match (map-get? user-stats { user: user })
    stats true
    (map-set user-stats
      { user: user }
      {
        total-sessions: u0,
        completed-sessions: u0,
        abandoned-sessions: u0,
        total-focus-time: u0,
        last-updated: stacks-block-height,
        recommended-duration: default-session-duration
      }
    )
  )
)

;; Get user stats or return defaults
(define-private (get-user-stats-or-default (user principal))
  (default-to
    {
      total-sessions: u0,
      completed-sessions: u0,
      abandoned-sessions: u0,
      total-focus-time: u0,
      last-updated: u0,
      recommended-duration: default-session-duration
    }
    (map-get? user-stats { user: user })
  )
)

;; Update statistics when session is completed
(define-private (update-user-stats-on-completion (user principal) (duration uint))
  (let
    (
      (stats (get-user-stats-or-default user))
      (new-total (+ (get total-sessions stats) u1))
      (new-completed (+ (get completed-sessions stats) u1))
      (new-focus-time (+ (get total-focus-time stats) duration))
    )
    (map-set user-stats
      { user: user }
      {
        total-sessions: new-total,
        completed-sessions: new-completed,
        abandoned-sessions: (get abandoned-sessions stats),
        total-focus-time: new-focus-time,
        last-updated: stacks-block-height,
        recommended-duration: (get recommended-duration stats)
      }
    )
  )
)

;; Update statistics when session is abandoned
(define-private (update-user-stats-on-abandonment (user principal))
  (let
    (
      (stats (get-user-stats-or-default user))
      (new-total (+ (get total-sessions stats) u1))
      (new-abandoned (+ (get abandoned-sessions stats) u1))
    )
    (map-set user-stats
      { user: user }
      {
        total-sessions: new-total,
        completed-sessions: (get completed-sessions stats),
        abandoned-sessions: new-abandoned,
        total-focus-time: (get total-focus-time stats),
        last-updated: stacks-block-height,
        recommended-duration: (get recommended-duration stats)
      }
    )
  )
)
