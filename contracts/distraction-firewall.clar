;; title: distraction-firewall
;; version: 1.0.0
;; summary: Temporarily blocks apps and sites during focus windows
;; description: Manages blocklists and enforces distraction-free environments during focus sessions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-item (err u203))
(define-constant err-no-active-window (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-blocklist-full (err u206))
(define-constant err-invalid-duration (err u207))

;; Limits
(define-constant max-blocklist-items u100)
(define-constant max-item-length u256)
(define-constant min-focus-duration u300)    ;; 5 minutes
(define-constant max-focus-duration u14400)  ;; 4 hours

;; Data Variables
(define-data-var global-block-count uint u0)

;; Data Maps

;; User blocklists: stores items to block (apps/sites)
(define-map user-blocklists
  { user: principal, item-id: uint }
  {
    item-name: (string-ascii 256),
    added-at: uint,
    active: bool
  }
)

;; Blocklist item count per user
(define-map user-item-counts
  { user: principal }
  { count: uint }
)

;; Active focus windows: tracks when blocks are enforced
(define-map active-focus-windows
  { user: principal }
  {
    start-time: uint,
    end-time: uint,
    duration: uint,
    active: bool
  }
)

;; Active blocks: tracks which specific items are currently blocked
(define-map active-blocks
  { user: principal, item-name: (string-ascii 256) }
  {
    blocked-at: uint,
    expires-at: uint,
    is-blocked: bool
  }
)

;; Public Functions

;; Add an item to the user's blocklist
(define-public (add-to-blocklist (item-name (string-ascii 256)))
  (let
    (
      (user-count (get-user-item-count tx-sender))
      (item-id (+ user-count u1))
      (current-time stacks-block-height)
    )
    (asserts! (> (len item-name) u0) err-invalid-item)
    (asserts! (<= (len item-name) max-item-length) err-invalid-item)
    (asserts! (< user-count max-blocklist-items) err-blocklist-full)
    
    ;; Add item to blocklist
    (map-set user-blocklists
      { user: tx-sender, item-id: item-id }
      {
        item-name: item-name,
        added-at: current-time,
        active: true
      }
    )
    
    ;; Update count
    (map-set user-item-counts
      { user: tx-sender }
      { count: item-id }
    )
    
    (ok item-id)
  )
)

;; Remove an item from the blocklist
(define-public (remove-from-blocklist (item-id uint))
  (let
    (
      (item (unwrap! (map-get? user-blocklists { user: tx-sender, item-id: item-id }) err-not-found))
    )
    (map-set user-blocklists
      { user: tx-sender, item-id: item-id }
      (merge item { active: false })
    )
    (ok true)
  )
)

;; Activate a focus window with specified duration
(define-public (activate-focus-window (duration uint))
  (let
    (
      (current-time stacks-block-height)
      (end-time (+ current-time duration))
      (validated-duration (validate-focus-duration duration))
    )
    (asserts! (is-ok validated-duration) validated-duration)
    
    ;; Set active focus window
    (map-set active-focus-windows
      { user: tx-sender }
      {
        start-time: current-time,
        end-time: end-time,
        duration: duration,
        active: true
      }
    )
    
    (ok end-time)
  )
)

;; Deactivate the current focus window
(define-public (deactivate-focus-window)
  (let
    (
      (window (unwrap! (map-get? active-focus-windows { user: tx-sender }) err-no-active-window))
    )
    (asserts! (get active window) err-no-active-window)
    
    ;; Deactivate focus window
    (map-set active-focus-windows
      { user: tx-sender }
      (merge window { active: false })
    )
    
    (ok true)
  )
)

;; Manually block a specific item immediately
(define-public (block-item-now (item-name (string-ascii 256)) (duration uint))
  (let
    (
      (current-time stacks-block-height)
      (expires-at (+ current-time duration))
      (validated-duration (validate-focus-duration duration))
    )
    (asserts! (is-ok validated-duration) validated-duration)
    
    (map-set active-blocks
      { user: tx-sender, item-name: item-name }
      {
        blocked-at: current-time,
        expires-at: expires-at,
        is-blocked: true
      }
    )
    (ok expires-at)
  )
)

;; Unblock a specific item immediately
(define-public (unblock-item-now (item-name (string-ascii 256)))
  (let
    (
      (block-info (unwrap! (map-get? active-blocks { user: tx-sender, item-name: item-name }) err-not-found))
    )
    (map-set active-blocks
      { user: tx-sender, item-name: item-name }
      (merge block-info { is-blocked: false })
    )
    (ok true)
  )
)

;; Extend current focus window
(define-public (extend-focus-window (additional-duration uint))
  (let
    (
      (window (unwrap! (map-get? active-focus-windows { user: tx-sender }) err-no-active-window))
      (current-end-time (get end-time window))
      (new-end-time (+ current-end-time additional-duration))
      (new-total-duration (+ (get duration window) additional-duration))
    )
    (asserts! (get active window) err-no-active-window)
    (asserts! (<= new-total-duration max-focus-duration) err-invalid-duration)
    
    (map-set active-focus-windows
      { user: tx-sender }
      (merge window {
        end-time: new-end-time,
        duration: new-total-duration
      })
    )
    (ok new-end-time)
  )
)

;; Read-Only Functions

;; Get blocklist item by ID
(define-read-only (get-blocklist-item-by-id (user principal) (item-id uint))
  (map-get? user-blocklists { user: user, item-id: item-id })
)

;; Get user's item count
(define-read-only (get-user-item-count-info (user principal))
  (default-to { count: u0 } (map-get? user-item-counts { user: user }))
)

;; Get active focus window for a user
(define-read-only (get-active-focus-window (user principal))
  (map-get? active-focus-windows { user: user })
)

;; Check if a specific item is currently blocked
(define-read-only (is-item-blocked (user principal) (item-name (string-ascii 256)))
  (match (map-get? active-blocks { user: user, item-name: item-name })
    block-info 
      (if (get is-blocked block-info)
        (if (<= stacks-block-height (get expires-at block-info))
          (ok true)   ;; Still blocked
          (ok false)  ;; Expired
        )
        (ok false)    ;; Not blocked
      )
    (ok false)        ;; No block record
  )
)

;; Check if user has an active focus window
(define-read-only (has-active-focus-window (user principal))
  (match (map-get? active-focus-windows { user: user })
    window
      (if (get active window)
        (if (<= stacks-block-height (get end-time window))
          (ok true)   ;; Active and not expired
          (ok false)  ;; Expired
        )
        (ok false)    ;; Not active
      )
    (ok false)        ;; No window
  )
)

;; Get time remaining in focus window
(define-read-only (get-focus-window-time-remaining (user principal))
  (match (map-get? active-focus-windows { user: user })
    window
      (if (and (get active window) (<= stacks-block-height (get end-time window)))
        (ok (- (get end-time window) stacks-block-height))
        (ok u0)
      )
    (ok u0)
  )
)

;; Get block expiration time for a specific item
(define-read-only (get-block-expiration (user principal) (item-name (string-ascii 256)))
  (match (map-get? active-blocks { user: user, item-name: item-name })
    block-info
      (if (get is-blocked block-info)
        (ok (get expires-at block-info))
        err-not-found
      )
    err-not-found
  )
)

;; Get total blocked items count for user
(define-read-only (get-total-blocklist-items (user principal))
  (ok (get count (get-user-item-count-info user)))
)

;; Check if blocklist has capacity for more items
(define-read-only (can-add-more-items (user principal))
  (let
    (
      (count (get-user-item-count user))
    )
    (ok (< count max-blocklist-items))
  )
)

;; Private Functions

;; Validate focus window duration
(define-private (validate-focus-duration (duration uint))
  (if (and (>= duration min-focus-duration) (<= duration max-focus-duration))
    (ok duration)
    err-invalid-duration
  )
)

;; Get user item count (internal)
(define-private (get-user-item-count (user principal))
  (get count (default-to { count: u0 } (map-get? user-item-counts { user: user })))
)
