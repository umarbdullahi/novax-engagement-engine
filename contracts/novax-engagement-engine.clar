;; Novax Engagement Engine
;; Distributed participant registry for digital ecosystem management
;; Handles creation, maintenance, and coordination of user credentials
;; within a transparent blockchain-based infrastructure

;; ====================================
;; System Configuration Parameters
;; ====================================

;; Primary system administrator identifier
(define-constant ENGINE-ADMIN tx-sender)

;; Error handling response mechanisms
(define-constant ERR-ACCESS-VIOLATION (err u500))
(define-constant ERR-PARTICIPANT-MISSING (err u501))
(define-constant ERR-DUPLICATE-ENTRY (err u502))
(define-constant ERR-DATA-FORMAT-INVALID (err u503))
(define-constant ERR-OPERATION-FORBIDDEN (err u504))

;; ====================================
;; Information Repository Structure
;; ====================================

;; Comprehensive tracking for individual engagement patterns
(define-map participant-interaction-data
  { participant-id: uint }
  {
    last-interaction-block: uint,
    total-interactions: uint,
    recent-action-category: (string-ascii 50)
  }
)

;; Global counter for registered ecosystem participants
(define-data-var total-registered-participants uint u0)

;; Core repository for participant credential information
(define-map digital-participant-records
  { participant-id: uint }
  {
    display-identifier: (string-ascii 50),
    owner-principal: principal,
    registration-block: uint,
    description-content: (string-ascii 160),
    interest-categories: (list 5 (string-ascii 30))
  }
)

;; Access control mechanism for sensitive participant data
(define-map data-access-controls
  { participant-id: uint, accessor-principal: principal }
  { access-authorized: bool }
)

;; ====================================
;; Validation and Utility Operations
;; ====================================

;; Confirms participant registration status within system
(define-private (participant-exists-check (participant-id uint))
  (is-some (map-get? digital-participant-records { participant-id: participant-id }))
)

;; Validates individual interest category format requirements
(define-private (interest-format-validator (category (string-ascii 30)))
  (and
    (> (len category) u0)
    (< (len category) u31)
  )
)

;; Comprehensive validation for interest category collections
(define-private (interest-collection-validator (categories (list 5 (string-ascii 30))))
  (and
    (> (len categories) u0)
    (<= (len categories) u5)
    (is-eq (len (filter interest-format-validator categories)) (len categories))
  )
)

;; Authorization verification for participant record ownership
(define-private (ownership-verification-check (participant-id uint) (caller-principal principal))
  (match (map-get? digital-participant-records { participant-id: participant-id })
    record-data (is-eq (get owner-principal record-data) caller-principal)
    false
  )
)

;; ====================================
;; Primary Ecosystem Operations
;; ====================================

;; Establishes new participant credentials with complete profile data
(define-public (establish-digital-presence
    (display-identifier (string-ascii 50)) 
    (description-content (string-ascii 160)) 
    (interest-categories (list 5 (string-ascii 30))))
  (let
    (
      (next-participant-id (+ (var-get total-registered-participants) u1))
    )
    ;; Data integrity validation procedures
    (asserts! (and (> (len display-identifier) u0) (< (len display-identifier) u51)) ERR-DATA-FORMAT-INVALID)
    (asserts! (and (> (len description-content) u0) (< (len description-content) u161)) ERR-DATA-FORMAT-INVALID)
    (asserts! (interest-collection-validator interest-categories) ERR-DATA-FORMAT-INVALID)

    ;; Participant record creation in primary storage
    (map-insert digital-participant-records
      { participant-id: next-participant-id }
      {
        display-identifier: display-identifier,
        owner-principal: tx-sender,
        registration-block: block-height,
        description-content: description-content,
        interest-categories: interest-categories
      }
    )

    ;; Default access permission configuration
    (map-insert data-access-controls
      { participant-id: next-participant-id, accessor-principal: tx-sender }
      { access-authorized: true }
    )

    ;; Registry population counter maintenance
    (var-set total-registered-participants next-participant-id)
    (ok next-participant-id)
  )
)

;; Interaction tracking for participant analytics
(define-public (track-participant-interaction (participant-id uint))
  (let
    (
      (current-interaction-data (default-to 
        { last-interaction-block: u0, total-interactions: u0, recent-action-category: "None" }
        (map-get? participant-interaction-data { participant-id: participant-id })))
    )
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (map-set participant-interaction-data
      { participant-id: participant-id }
      {
        last-interaction-block: block-height,
        total-interactions: (+ (get total-interactions current-interaction-data) u1),
        recent-action-category: "interaction"
      }
    )
    (ok true)
  )
)

;; Interest category modification for existing participants
(define-public (modify-interest-preferences (participant-id uint) (updated-categories (list 5 (string-ascii 30))))
  (let
    (
      (participant-record (unwrap! (map-get? digital-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    ;; Authorization and validation enforcement
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (is-eq (get owner-principal participant-record) tx-sender) ERR-OPERATION-FORBIDDEN)
    (asserts! (interest-collection-validator updated-categories) ERR-DATA-FORMAT-INVALID)

    ;; Interest category data update
    (map-set digital-participant-records
      { participant-id: participant-id }
      (merge participant-record { interest-categories: updated-categories })
    )
    (ok true)
  )
)

;; Ecosystem registration for new participants
(define-public (register-ecosystem-participant 
    (display-identifier (string-ascii 50)) 
    (description-content (string-ascii 160)) 
    (interest-categories (list 5 (string-ascii 30))))
  (let
    (
      (assigned-participant-id (+ (var-get total-registered-participants) u1))
    )
    ;; Input validation and format verification
    (asserts! (and (> (len display-identifier) u0) (< (len display-identifier) u51)) ERR-DATA-FORMAT-INVALID)
    (asserts! (and (> (len description-content) u0) (< (len description-content) u161)) ERR-DATA-FORMAT-INVALID)
    (asserts! (interest-collection-validator interest-categories) ERR-DATA-FORMAT-INVALID)

    ;; Participant record establishment
    (map-insert digital-participant-records
      { participant-id: assigned-participant-id }
      {
        display-identifier: display-identifier,
        owner-principal: tx-sender,
        registration-block: block-height,
        description-content: description-content,
        interest-categories: interest-categories
      }
    )

    ;; Access control initialization
    (map-insert data-access-controls
      { participant-id: assigned-participant-id, accessor-principal: tx-sender }
      { access-authorized: true }
    )

    ;; Ecosystem size counter adjustment
    (var-set total-registered-participants assigned-participant-id)
    (ok assigned-participant-id)
  )
)

;; Display identifier modification functionality
(define-public (update-display-name (participant-id uint) (revised-identifier (string-ascii 50)))
  (let
    (
      (participant-record (unwrap! (map-get? digital-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    ;; Authorization validation procedures
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (is-eq (get owner-principal participant-record) tx-sender) ERR-OPERATION-FORBIDDEN)

    ;; Display identifier record update
    (map-set digital-participant-records
      { participant-id: participant-id }
      (merge participant-record { display-identifier: revised-identifier })
    )
    (ok true)
  )
)

;; ====================================
;; Enhanced System Operations
;; ====================================

;; Optimized interest category update mechanism
(define-public (streamlined-category-adjustment (participant-id uint) (revised-categories (list 5 (string-ascii 30))))
  (begin
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (interest-collection-validator revised-categories) ERR-DATA-FORMAT-INVALID)
    (map-set digital-participant-records
      { participant-id: participant-id }
      (merge (unwrap! (map-get? digital-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING) 
             { interest-categories: revised-categories })
    )
    (ok "Interest categories successfully modified")
  )
)

;; Principal-based access verification for participant records
(define-public (verify-record-access (participant-id uint) (requesting-principal principal))
  (let
    (
      (participant-record (unwrap! (map-get? digital-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    ;; Principal authorization confirmation
    (asserts! (is-eq (get owner-principal participant-record) requesting-principal) ERR-OPERATION-FORBIDDEN)
    (ok true)
  )
)

;; Comprehensive participant profile modification system
(define-public (complete-profile-revision (participant-id uint) (revised-identifier (string-ascii 50)) 
                                      (revised-description (string-ascii 160)) (revised-categories (list 5 (string-ascii 30))))
  (let
    (
      (participant-record (unwrap! (map-get? digital-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    ;; Comprehensive validation for modification parameters
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (is-eq (get owner-principal participant-record) tx-sender) ERR-OPERATION-FORBIDDEN)
    (asserts! (> (len revised-identifier) u0) ERR-DATA-FORMAT-INVALID)
    (asserts! (< (len revised-identifier) u51) ERR-DATA-FORMAT-INVALID)
    (asserts! (interest-collection-validator revised-categories) ERR-DATA-FORMAT-INVALID)

    ;; Complete profile data modification
    (map-set digital-participant-records
      { participant-id: participant-id }
      (merge participant-record { 
        display-identifier: revised-identifier, 
        description-content: revised-description, 
        interest-categories: revised-categories 
      })
    )
    (ok true)
  )
)

;; Principal ownership verification for participant records
(define-public (confirm-record-ownership (participant-id uint) (candidate-principal principal))
  (let
    (
      (participant-record (unwrap! (map-get? digital-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    (ok (is-eq candidate-principal (get owner-principal participant-record)))
  )
)

;; Enhanced validation procedures for data integrity
(define-private (comprehensive-validation-check (participant-id uint))
  (and
    (participant-exists-check participant-id)
    (< participant-id (+ (var-get total-registered-participants) u1))
  )
)

;; Granular interaction logging with categorization
(define-public (record-categorized-interaction (participant-id uint) (interaction-type (string-ascii 30)))
  (let
    (
      (existing-interaction-data (default-to 
        { last-interaction-block: u0, total-interactions: u0, recent-action-category: "None" }
        (map-get? participant-interaction-data { participant-id: participant-id })))
    )
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (> (len interaction-type) u0) ERR-DATA-FORMAT-INVALID)

    ;; Enhanced interaction metrics update
    (map-set participant-interaction-data
      { participant-id: participant-id }
      {
        last-interaction-block: block-height,
        total-interactions: (+ (get total-interactions existing-interaction-data) u1),
        recent-action-category: interaction-type
      }
    )
    (ok true)
  )
)

