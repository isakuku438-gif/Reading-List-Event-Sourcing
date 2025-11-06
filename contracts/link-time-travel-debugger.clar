;; title: link-time-travel-debugger
;; version: 1.0.0
;; summary: Event sourcing system for tracking saved links with temporal queries
;; description: Steps through the moment you decided this was important

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-LINK-NOT-FOUND (err u101))
(define-constant ERR-INVALID-TIMESTAMP (err u102))
(define-constant ERR-ALREADY-OPENED (err u103))
(define-constant ERR-INVALID-INPUT (err u104))
(define-constant MAX-URL-LENGTH u256)
(define-constant MAX-TITLE-LENGTH u128)
(define-constant MAX-CONTEXT-LENGTH u256)

;; Data Variables
(define-data-var link-counter uint u0)
(define-data-var event-counter uint u0)

;; Data Maps

;; Stores saved link events with complete metadata
(define-map saved-links
  { link-id: uint }
  {
    user: principal,
    url: (string-ascii 256),
    title: (string-utf8 128),
    saved-at: uint,
    saved-at-block: uint,
    context: (optional (string-utf8 256)),
    opened: bool,
    opened-at: (optional uint)
  }
)

;; Maps user to their link IDs for efficient querying
(define-map user-links
  { user: principal, link-index: uint }
  { link-id: uint }
)

;; Tracks total links per user
(define-map user-link-count
  { user: principal }
  { count: uint }
)

;; Event log for complete history replay
(define-map event-log
  { event-id: uint }
  {
    event-type: (string-ascii 20),
    link-id: uint,
    user: principal,
    timestamp: uint,
    block-height: uint,
    metadata: (optional (string-utf8 256))
  }
)

;; Temporal snapshots for time-travel queries
(define-map link-snapshots
  { link-id: uint, block-height: uint }
  {
    opened: bool,
    snapshot-data: (string-utf8 256)
  }
)

;; Public Functions

;; Save a new link with context
(define-public (save-link (url (string-ascii 256)) (title (string-utf8 128)) (context (optional (string-utf8 256))))
  (let
    (
      (new-link-id (+ (var-get link-counter) u1))
      (caller tx-sender)
      (current-block stacks-block-height)
      (user-count (default-to u0 (get count (map-get? user-link-count { user: caller }))))
    )
    ;; Validate inputs
    (asserts! (> (len url) u0) ERR-INVALID-INPUT)
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    
    ;; Store link data
    (map-set saved-links
      { link-id: new-link-id }
      {
        user: caller,
        url: url,
        title: title,
        saved-at: current-block,
        saved-at-block: current-block,
        context: context,
        opened: false,
        opened-at: none
      }
    )
    
    ;; Update user's link index
    (map-set user-links
      { user: caller, link-index: user-count }
      { link-id: new-link-id }
    )
    
    ;; Update user link count
    (map-set user-link-count
      { user: caller }
      { count: (+ user-count u1) }
    )
    
    ;; Log the event
    (log-event "LINK_SAVED" new-link-id caller (some (default-to u"" context)))
    
    ;; Create initial snapshot
    (create-snapshot new-link-id current-block false)
    
    ;; Increment counter
    (var-set link-counter new-link-id)
    
    (ok new-link-id)
  )
)

;; Mark a link as opened
(define-public (mark-as-opened (link-id uint))
  (let
    (
      (link (unwrap! (map-get? saved-links { link-id: link-id }) ERR-LINK-NOT-FOUND))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    ;; Verify caller is the owner
    (asserts! (is-eq caller (get user link)) ERR-NOT-AUTHORIZED)
    
    ;; Verify not already opened
    (asserts! (not (get opened link)) ERR-ALREADY-OPENED)
    
    ;; Update link status
    (map-set saved-links
      { link-id: link-id }
      (merge link {
        opened: true,
        opened-at: (some current-height)
      })
    )
    
    ;; Log the event
    (log-event "LINK_OPENED" link-id caller none)
    
    ;; Create snapshot
    (create-snapshot link-id current-height true)
    
    (ok true)
  )
)

;; Delete a saved link
(define-public (delete-link (link-id uint))
  (let
    (
      (link (unwrap! (map-get? saved-links { link-id: link-id }) ERR-LINK-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Verify caller is the owner
    (asserts! (is-eq caller (get user link)) ERR-NOT-AUTHORIZED)
    
    ;; Log deletion event before removing
    (log-event "LINK_DELETED" link-id caller none)
    
    ;; Note: In production, you might want to soft-delete for event sourcing
    ;; For this implementation, we keep the link but mark it in the event log
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get link details
(define-read-only (get-link (link-id uint))
  (ok (map-get? saved-links { link-id: link-id }))
)

;; Get link at specific block height (time travel)
(define-read-only (get-link-at-time (link-id uint) (target-height uint))
  (ok (map-get? link-snapshots { link-id: link-id, block-height: target-height }))
)

;; Get all links for a user
(define-read-only (get-user-link-count (user principal))
  (ok (default-to u0 (get count (map-get? user-link-count { user: user }))))
)

;; Get user's link by index
(define-read-only (get-user-link-by-index (user principal) (index uint))
  (let
    (
      (link-id-data (map-get? user-links { user: user, link-index: index }))
    )
    (match link-id-data
      link-data (get-link (get link-id link-data))
      (ok none)
    )
  )
)

;; Get save context for a link
(define-read-only (get-save-context (link-id uint))
  (let
    (
      (link (map-get? saved-links { link-id: link-id }))
    )
    (match link
      link-data (ok (get context link-data))
      ERR-LINK-NOT-FOUND
    )
  )
)

;; Check if link is opened
(define-read-only (is-link-opened (link-id uint))
  (let
    (
      (link (map-get? saved-links { link-id: link-id }))
    )
    (match link
      link-data (ok (get opened link-data))
      ERR-LINK-NOT-FOUND
    )
  )
)

;; Get event by ID
(define-read-only (get-event (event-id uint))
  (ok (map-get? event-log { event-id: event-id }))
)

;; Get total link count
(define-read-only (get-total-links)
  (ok (var-get link-counter))
)

;; Get total event count
(define-read-only (get-total-events)
  (ok (var-get event-counter))
)

;; Private Functions

;; Log an event to the event log
(define-private (log-event (event-type (string-ascii 20)) (link-id uint) (user principal) (metadata (optional (string-utf8 256))))
  (let
    (
      (new-event-id (+ (var-get event-counter) u1))
      (current-height stacks-block-height)
    )
    (map-set event-log
      { event-id: new-event-id }
      {
        event-type: event-type,
        link-id: link-id,
        user: user,
        timestamp: current-height,
        block-height: current-height,
        metadata: metadata
      }
    )
    (var-set event-counter new-event-id)
    true
  )
)

;; Create a snapshot for time-travel queries
(define-private (create-snapshot (link-id uint) (snapshot-height uint) (opened-status bool))
  (begin
    (map-set link-snapshots
      { link-id: link-id, block-height: snapshot-height }
      {
        opened: opened-status,
        snapshot-data: u"snapshot-created"
      }
    )
    true
  )
)

