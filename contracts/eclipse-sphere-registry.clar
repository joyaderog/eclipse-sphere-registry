;; eclipse-sphere-registry
;; Built for scalable community interaction and identity verification

;; ====================================
;; System Configuration Parameters
;; ====================================

;; Primary system controller address
(define-constant PROTOCOL-ADMIN tx-sender)

;; Status codes for transaction responses
(define-constant ERR-ACCESS-FORBIDDEN (err u500))
(define-constant ERR-ENTITY-MISSING (err u501))
(define-constant ERR-DUPLICATE-ENTRY (err u502))
(define-constant ERR-MALFORMED-DATA (err u503))
(define-constant ERR-RESTRICTED-OPERATION (err u504))

;; ====================================
;; Core Data Structures
;; ====================================

;; Global counter for registered personas
(define-data-var total-persona-count uint u0)

;; Persona interaction tracking for system analytics
(define-map persona-engagement-data
  { persona-index: uint }
  {
    last-seen-block: uint,
    session-counter: uint,
    recent-action-label: (string-ascii 50)
  }
)

;; Main persona information repository
(define-map digital-persona-vault
  { persona-index: uint }
  {
    display-handle: (string-ascii 50),
    owner-wallet: principal,
    genesis-block: uint,
    description-text: (string-ascii 160),
    tag-collection: (list 5 (string-ascii 30))
  }
)

;; Access control matrix for persona visibility
(define-map access-control-registry
  { persona-index: uint, accessor-wallet: principal }
  { access-authorized: bool }
)

;; ====================================
;; Internal Validation Logic
;; ====================================

;; Verify persona existence in system
(define-private (does-persona-exist? (persona-index uint))
  (is-some (map-get? digital-persona-vault { persona-index: persona-index }))
)

;; Validate individual tag format requirements
(define-private (is-tag-format-valid? (tag-item (string-ascii 30)))
  (and
    (> (len tag-item) u0)
    (< (len tag-item) u31)
  )
)

;; Comprehensive tag collection validation
(define-private (validate-tag-array (tag-list (list 5 (string-ascii 30))))
  (and
    (> (len tag-list) u0)
    (<= (len tag-list) u5)
    (is-eq (len (filter is-tag-format-valid? tag-list)) (len tag-list))
  )
)

;; Authentication check for persona ownership
(define-private (confirm-persona-ownership (persona-index uint) (caller-address principal))
  (match (map-get? digital-persona-vault { persona-index: persona-index })
    persona-record (is-eq (get owner-wallet persona-record) caller-address)
    false
  )
)

;; Additional integrity validation for system consistency
(define-private (execute-integrity-check (persona-index uint))
  (and
    (does-persona-exist? persona-index)
    (< persona-index (+ (var-get total-persona-count) u1))
  )
)

;; ====================================
;; Primary System Operations
;; ====================================

;; Establish new digital persona with comprehensive profile data
(define-public (establish-digital-persona
    (display-handle (string-ascii 50)) 
    (description-text (string-ascii 160)) 
    (tag-collection (list 5 (string-ascii 30))))
  (let
    (
      (next-persona-index (+ (var-get total-persona-count) u1))
    )
    ;; Input parameter validation sequence
    (asserts! (and (> (len display-handle) u0) (< (len display-handle) u51)) ERR-MALFORMED-DATA)
    (asserts! (and (> (len description-text) u0) (< (len description-text) u161)) ERR-MALFORMED-DATA)
    (asserts! (validate-tag-array tag-collection) ERR-MALFORMED-DATA)

    ;; Store persona data in primary vault
    (map-insert digital-persona-vault
      { persona-index: next-persona-index }
      {
        display-handle: display-handle,
        owner-wallet: tx-sender,
        genesis-block: block-height,
        description-text: description-text,
        tag-collection: tag-collection
      }
    )

    ;; Configure initial access permissions
    (map-insert access-control-registry
      { persona-index: next-persona-index, accessor-wallet: tx-sender }
      { access-authorized: true }
    )

    ;; Increment system persona counter
    (var-set total-persona-count next-persona-index)
    (ok next-persona-index)
  )
)

;; Register ecosystem participation event
(define-public (register-ecosystem-interaction (persona-index uint))
  (let
    (
      (current-engagement-stats (default-to 
        { last-seen-block: u0, session-counter: u0, recent-action-label: "None" }
        (map-get? persona-engagement-data { persona-index: persona-index })))
    )
    (asserts! (does-persona-exist? persona-index) ERR-ENTITY-MISSING)
    (map-set persona-engagement-data
      { persona-index: persona-index }
      {
        last-seen-block: block-height,
        session-counter: (+ (get session-counter current-engagement-stats) u1),
        recent-action-label: "interaction"
      }
    )
    (ok true)
  )
)

;; Modify persona tag configuration
(define-public (modify-persona-tags (persona-index uint) (revised-tags (list 5 (string-ascii 30))))
  (let
    (
      (persona-data (unwrap! (map-get? digital-persona-vault { persona-index: persona-index }) ERR-ENTITY-MISSING))
    )
    ;; Authorization and validation checks
    (asserts! (does-persona-exist? persona-index) ERR-ENTITY-MISSING)
    (asserts! (is-eq (get owner-wallet persona-data) tx-sender) ERR-RESTRICTED-OPERATION)
    (asserts! (validate-tag-array revised-tags) ERR-MALFORMED-DATA)

    ;; Apply tag configuration update
    (map-set digital-persona-vault
      { persona-index: persona-index }
      (merge persona-data { tag-collection: revised-tags })
    )
    (ok true)
  )
)

;; Onboard new ecosystem participant
(define-public (onboard-ecosystem-participant 
    (display-handle (string-ascii 50)) 
    (description-text (string-ascii 160)) 
    (tag-collection (list 5 (string-ascii 30))))
  (let
    (
      (allocated-index (+ (var-get total-persona-count) u1))
    )
    ;; Comprehensive input validation
    (asserts! (and (> (len display-handle) u0) (< (len display-handle) u51)) ERR-MALFORMED-DATA)
    (asserts! (and (> (len description-text) u0) (< (len description-text) u161)) ERR-MALFORMED-DATA)
    (asserts! (validate-tag-array tag-collection) ERR-MALFORMED-DATA)

    ;; Initialize persona record
    (map-insert digital-persona-vault
      { persona-index: allocated-index }
      {
        display-handle: display-handle,
        owner-wallet: tx-sender,
        genesis-block: block-height,
        description-text: description-text,
        tag-collection: tag-collection
      }
    )

    ;; Establish baseline access controls
    (map-insert access-control-registry
      { persona-index: allocated-index, accessor-wallet: tx-sender }
      { access-authorized: true }
    )

    ;; Update ecosystem participant tally
    (var-set total-persona-count allocated-index)
    (ok allocated-index)
  )
)

;; Update persona display identifier
(define-public (revise-display-identifier (persona-index uint) (updated-handle (string-ascii 50)))
  (let
    (
      (persona-data (unwrap! (map-get? digital-persona-vault { persona-index: persona-index }) ERR-ENTITY-MISSING))
    )
    ;; Security validation sequence
    (asserts! (does-persona-exist? persona-index) ERR-ENTITY-MISSING)
    (asserts! (is-eq (get owner-wallet persona-data) tx-sender) ERR-RESTRICTED-OPERATION)

    ;; Execute handle modification
    (map-set digital-persona-vault
      { persona-index: persona-index }
      (merge persona-data { display-handle: updated-handle })
    )
    (ok true)
  )
)

;; ====================================
;; Advanced Functionality Layer
;; ====================================

;; Expedited tag configuration update mechanism
(define-public (expedite-tag-modification (persona-index uint) (replacement-tags (list 5 (string-ascii 30))))
  (begin
    (asserts! (does-persona-exist? persona-index) ERR-ENTITY-MISSING)
    (asserts! (validate-tag-array replacement-tags) ERR-MALFORMED-DATA)
    (map-set digital-persona-vault
      { persona-index: persona-index }
      (merge (unwrap! (map-get? digital-persona-vault { persona-index: persona-index }) ERR-ENTITY-MISSING) 
             { tag-collection: replacement-tags })
    )
    (ok "Tag configuration successfully synchronized")
  )
)

;; Access restriction validation for persona data
(define-public (validate-persona-access (persona-index uint) (requesting-wallet principal))
  (let
    (
      (persona-data (unwrap! (map-get? digital-persona-vault { persona-index: persona-index }) ERR-ENTITY-MISSING))
    )
    ;; Confirm wallet authorization for persona access
    (asserts! (is-eq (get owner-wallet persona-data) requesting-wallet) ERR-RESTRICTED-OPERATION)
    (ok true)
  )
)

;; Comprehensive persona profile modification
(define-public (execute-comprehensive-update (persona-index uint) (updated-handle (string-ascii 50)) 
                                           (revised-description (string-ascii 160)) (new-tag-set (list 5 (string-ascii 30))))
  (let
    (
      (persona-data (unwrap! (map-get? digital-persona-vault { persona-index: persona-index }) ERR-ENTITY-MISSING))
    )
    ;; Complete validation for all modification parameters
    (asserts! (does-persona-exist? persona-index) ERR-ENTITY-MISSING)
    (asserts! (is-eq (get owner-wallet persona-data) tx-sender) ERR-RESTRICTED-OPERATION)
    (asserts! (> (len updated-handle) u0) ERR-MALFORMED-DATA)
    (asserts! (< (len updated-handle) u51) ERR-MALFORMED-DATA)
    (asserts! (validate-tag-array new-tag-set) ERR-MALFORMED-DATA)

    ;; Execute comprehensive profile synchronization
    (map-set digital-persona-vault
      { persona-index: persona-index }
      (merge persona-data { 
        display-handle: updated-handle, 
        description-text: revised-description, 
        tag-collection: new-tag-set 
      })
    )
    (ok true)
  )
)

;; Ownership verification for persona authentication
(define-public (authenticate-persona-ownership (persona-index uint) (claiming-address principal))
  (let
    (
      (persona-data (unwrap! (map-get? digital-persona-vault { persona-index: persona-index }) ERR-ENTITY-MISSING))
    )
    (ok (is-eq claiming-address (get owner-wallet persona-data)))
  )
)

;; Enhanced activity logging with categorization
(define-public (record-categorized-activity (persona-index uint) (activity-type (string-ascii 30)))
  (let
    (
      (existing-engagement-data (default-to 
        { last-seen-block: u0, session-counter: u0, recent-action-label: "None" }
        (map-get? persona-engagement-data { persona-index: persona-index })))
    )
    (asserts! (does-persona-exist? persona-index) ERR-ENTITY-MISSING)
    (asserts! (> (len activity-type) u0) ERR-MALFORMED-DATA)

    ;; Update engagement metrics with enhanced categorization
    (map-set persona-engagement-data
      { persona-index: persona-index }
      {
        last-seen-block: block-height,
        session-counter: (+ (get session-counter existing-engagement-data) u1),
        recent-action-label: activity-type
      }
    )
    (ok true)
  )
)

