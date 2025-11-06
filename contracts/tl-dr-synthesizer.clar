;; title: tl-dr-synthesizer
;; version: 1.0.0
;; summary: Smart summary generation system for saved content
;; description: Generates summaries of summaries you'll skim

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-CONTENT-NOT-FOUND (err u201))
(define-constant ERR-SUMMARY-EXISTS (err u202))
(define-constant ERR-INVALID-PRIORITY (err u203))
(define-constant ERR-INVALID-INPUT (err u204))
(define-constant ERR-NO-SUMMARY-FOUND (err u205))
(define-constant MAX-CONTENT-LENGTH u1024)
(define-constant MAX-SUMMARY-LENGTH u512)
(define-constant MAX-META-SUMMARY-LENGTH u256)
(define-constant MIN-PRIORITY-SCORE u0)
(define-constant MAX-PRIORITY-SCORE u100)

;; Data Variables
(define-data-var content-counter uint u0)
(define-data-var summary-counter uint u0)
(define-data-var digest-counter uint u0)

;; Data Maps

;; Stores original content submitted for summarization
(define-map content-store
  { content-id: uint }
  {
    user: principal,
    title: (string-utf8 128),
    content: (string-utf8 1024),
    url: (string-ascii 256),
    submitted-at: uint,
    word-count: uint,
    has-summary: bool
  }
)

;; Stores generated summaries
(define-map summaries
  { summary-id: uint }
  {
    content-id: uint,
    user: principal,
    summary: (string-utf8 512),
    generated-at: uint,
    compression-ratio: uint,
    has-meta-summary: bool
  }
)

;; Stores meta-summaries (summaries of summaries)
(define-map meta-summaries
  { summary-id: uint }
  {
    meta-summary: (string-utf8 256),
    generated-at: uint,
    final-compression: uint
  }
)

;; Priority scoring for content
(define-map priority-scores
  { content-id: uint }
  {
    relevance-score: uint,
    age-penalty: uint,
    final-priority: uint,
    last-updated: uint
  }
)

;; User's unread digest
(define-map user-digest
  { user: principal, digest-index: uint }
  {
    content-id: uint,
    priority: uint,
    added-at: uint
  }
)

;; User digest count
(define-map user-digest-count
  { user: principal }
  { count: uint }
)

;; Content to summary mapping
(define-map content-summary-map
  { content-id: uint }
  { summary-id: uint }
)

;; Public Functions

;; Submit content for summarization
(define-public (submit-content (title (string-utf8 128)) (content (string-utf8 1024)) (url (string-ascii 256)))
  (let
    (
      (new-content-id (+ (var-get content-counter) u1))
      (caller tx-sender)
      (word-count (calculate-word-count content))
      (current-height stacks-block-height)
    )
    ;; Validate input
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len content) u0) ERR-INVALID-INPUT)
    
    ;; Store content
    (map-set content-store
      { content-id: new-content-id }
      {
        user: caller,
        title: title,
        content: content,
        url: url,
        submitted-at: current-height,
        word-count: word-count,
        has-summary: false
      }
    )
    
    ;; Initialize priority score
    (map-set priority-scores
      { content-id: new-content-id }
      {
        relevance-score: u50,
        age-penalty: u0,
        final-priority: u50,
        last-updated: current-height
      }
    )
    
    ;; Add to user's digest
    (add-to-digest caller new-content-id u50)
    
    ;; Increment counter
    (var-set content-counter new-content-id)
    
    (ok new-content-id)
  )
)

;; Generate summary for content
(define-public (generate-summary (content-id uint) (summary-text (string-utf8 512)))
  (let
    (
      (content (unwrap! (map-get? content-store { content-id: content-id }) ERR-CONTENT-NOT-FOUND))
      (caller tx-sender)
      (new-summary-id (+ (var-get summary-counter) u1))
      (original-length (get word-count content))
      (summary-length (calculate-word-count summary-text))
      (compression (/ (* summary-length u100) original-length))
      (current-height stacks-block-height)
    )
    ;; Verify caller is the owner
    (asserts! (is-eq caller (get user content)) ERR-NOT-AUTHORIZED)
    
    ;; Check if summary already exists
    (asserts! (not (get has-summary content)) ERR-SUMMARY-EXISTS)
    
    ;; Store summary
    (map-set summaries
      { summary-id: new-summary-id }
      {
        content-id: content-id,
        user: caller,
        summary: summary-text,
        generated-at: current-height,
        compression-ratio: compression,
        has-meta-summary: false
      }
    )
    
    ;; Update content status
    (map-set content-store
      { content-id: content-id }
      (merge content { has-summary: true })
    )
    
    ;; Map content to summary
    (map-set content-summary-map
      { content-id: content-id }
      { summary-id: new-summary-id }
    )
    
    ;; Increment counter
    (var-set summary-counter new-summary-id)
    
    (ok new-summary-id)
  )
)

;; Generate meta-summary (summary of summary)
(define-public (generate-meta-summary (summary-id uint) (meta-text (string-utf8 256)))
  (let
    (
      (summary (unwrap! (map-get? summaries { summary-id: summary-id }) ERR-NO-SUMMARY-FOUND))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    ;; Verify caller is the owner
    (asserts! (is-eq caller (get user summary)) ERR-NOT-AUTHORIZED)
    
    ;; Check if meta-summary already exists
    (asserts! (not (get has-meta-summary summary)) ERR-SUMMARY-EXISTS)
    
    ;; Store meta-summary
    (map-set meta-summaries
      { summary-id: summary-id }
      {
        meta-summary: meta-text,
        generated-at: current-height,
        final-compression: u90
      }
    )
    
    ;; Update summary status
    (map-set summaries
      { summary-id: summary-id }
      (merge summary { has-meta-summary: true })
    )
    
    (ok true)
  )
)

;; Update priority score for content
(define-public (calculate-priority (content-id uint) (relevance uint))
  (let
    (
      (content (unwrap! (map-get? content-store { content-id: content-id }) ERR-CONTENT-NOT-FOUND))
      (caller tx-sender)
      (current-score (unwrap! (map-get? priority-scores { content-id: content-id }) ERR-CONTENT-NOT-FOUND))
      (current-height stacks-block-height)
      (age (- current-height (get submitted-at content)))
      (age-penalty (/ age u10))
      (final-score (if (> relevance age-penalty) (- relevance age-penalty) u0))
    )
    ;; Verify caller is the owner
    (asserts! (is-eq caller (get user content)) ERR-NOT-AUTHORIZED)
    
    ;; Validate relevance score
    (asserts! (<= relevance MAX-PRIORITY-SCORE) ERR-INVALID-PRIORITY)
    
    ;; Update priority
    (map-set priority-scores
      { content-id: content-id }
      {
        relevance-score: relevance,
        age-penalty: age-penalty,
        final-priority: final-score,
        last-updated: current-height
      }
    )
    
    (ok final-score)
  )
)

;; Mark content as read
(define-public (mark-as-read (content-id uint))
  (let
    (
      (content (unwrap! (map-get? content-store { content-id: content-id }) ERR-CONTENT-NOT-FOUND))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    ;; Verify caller is the owner
    (asserts! (is-eq caller (get user content)) ERR-NOT-AUTHORIZED)
    
    ;; Update priority to zero (read items have no priority)
    (map-set priority-scores
      { content-id: content-id }
      {
        relevance-score: u0,
        age-penalty: u0,
        final-priority: u0,
        last-updated: current-height
      }
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get content by ID
(define-read-only (get-content (content-id uint))
  (ok (map-get? content-store { content-id: content-id }))
)

;; Get summary by ID
(define-read-only (get-summary (summary-id uint))
  (ok (map-get? summaries { summary-id: summary-id }))
)

;; Get meta-summary by summary ID
(define-read-only (get-meta-summary (summary-id uint))
  (ok (map-get? meta-summaries { summary-id: summary-id }))
)

;; Get priority score for content
(define-read-only (get-priority (content-id uint))
  (ok (map-get? priority-scores { content-id: content-id }))
)

;; Get summary for content
(define-read-only (get-content-summary (content-id uint))
  (let
    (
      (summary-map (map-get? content-summary-map { content-id: content-id }))
    )
    (match summary-map
      data (get-summary (get summary-id data))
      (ok none)
    )
  )
)

;; Get digest item for user
(define-read-only (get-digest-item (user principal) (index uint))
  (ok (map-get? user-digest { user: user, digest-index: index }))
)

;; Get user's digest count
(define-read-only (get-user-digest-count (user principal))
  (ok (default-to u0 (get count (map-get? user-digest-count { user: user }))))
)

;; Get total content count
(define-read-only (get-total-content)
  (ok (var-get content-counter))
)

;; Get total summary count
(define-read-only (get-total-summaries)
  (ok (var-get summary-counter))
)

;; Check if content has summary
(define-read-only (has-summary (content-id uint))
  (let
    (
      (content (map-get? content-store { content-id: content-id }))
    )
    (match content
      data (ok (get has-summary data))
      ERR-CONTENT-NOT-FOUND
    )
  )
)

;; Private Functions

;; Calculate word count (simplified)
(define-private (calculate-word-count (text (string-utf8 1024)))
  ;; Simplified word count based on length
  ;; In reality, would count spaces/words
  (/ (len text) u5)
)

;; Add content to user's digest
(define-private (add-to-digest (user principal) (content-id uint) (priority uint))
  (let
    (
      (user-count (default-to u0 (get count (map-get? user-digest-count { user: user }))))
      (current-height stacks-block-height)
    )
    (map-set user-digest
      { user: user, digest-index: user-count }
      {
        content-id: content-id,
        priority: priority,
        added-at: current-height
      }
    )
    (map-set user-digest-count
      { user: user }
      { count: (+ user-count u1) }
    )
    true
  )
)

