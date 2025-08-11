;; Identus - Advanced Digital Identity Verification Platform
;; A comprehensive identity management system built on Stacks blockchain

(define-constant PROTOCOL-GUARDIAN tx-sender)
(define-constant MAX-TRUST-TIER u5)
(define-constant MIN-TRUST_TIER u1)
(define-constant MAX-CREDENTIAL-ARTIFACTS u10)
(define-constant ATTESTATION-VALIDITY-PERIOD u52560000) ;; ~1 year in blocks
(define-constant AGENT-PROBATION-PERIOD u5256) ;; ~1 month in blocks

;; Error constants with descriptive messaging
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-IDENTITY-NOT-FOUND (err u101))
(define-constant ERR-CREDENTIALS-ALREADY-ATTESTED (err u102))
(define-constant ERR-INVALID-ATTESTATION-DATA (err u103))
(define-constant ERR-ATTESTATION-PROCESS-FAILED (err u104))
(define-constant ERR-AGENT-NOT-AUTHORIZED (err u105))
(define-constant ERR-INSUFFICIENT-TRUST-TIER (err u106))
(define-constant ERR-ATTESTATION-EXPIRED (err u107))
(define-constant ERR-INVALID-CREDENTIAL-FORMAT (err u108))
(define-constant ERR-AGENT-SUSPENDED (err u109))
(define-constant ERR-REPUTATION-THRESHOLD-NOT-MET (err u110))

;; Enhanced event logging for comprehensive audit trails
(define-private (emit-identity-registered (identity-holder principal) (timestamp uint))
  (print {
    event: "identity-registered", 
    identity-holder: identity-holder,
    timestamp: timestamp,
    block-height: block-height
  })
)

(define-private (emit-credentials-submitted (identity-holder principal) (credential-count uint))
  (print {
    event: "credentials-submitted", 
    identity-holder: identity-holder,
    credential-count: credential-count,
    timestamp: block-height
  })
)

(define-private (emit-attestation-completed (identity-holder principal) (agent principal) (trust-tier uint))
  (print {
    event: "attestation-completed",
    identity-holder: identity-holder,
    attestation-agent: agent,
    trust-tier: trust-tier,
    timestamp: block-height
  })
)

(define-private (emit-agent-authorized (agent principal) (authorized-by principal))
  (print {
    event: "agent-authorized",
    agent: agent,
    authorized-by: authorized-by,
    timestamp: block-height
  })
)

;; Enhanced identity structure with comprehensive metadata
(define-map digital-identities
  principal
  {
    display-name: (string-ascii 100),
    contact-identifier: (string-ascii 100),
    credential-artifacts: (list 10 (string-ascii 255)),
    attestation-status: bool,
    trust-tier: uint,
    attestation-timestamp: uint,
    attestation-agent: (optional principal),
    reputation-score: uint,
    last-updated: uint,
    attestation-expiry: uint,
    metadata-hash: (optional (buff 32))
  }
)

;; Advanced attestation agent registry with performance tracking
(define-map attestation-agents 
  principal 
  {
    is-active: bool,
    authorization-timestamp: uint,
    attestations-completed: uint,
    reputation-score: uint,
    specialization-tiers: (list 5 uint),
    suspension-status: bool,
    last-activity: uint
  }
)

;; Reputation tracking for trust network integrity
(define-map identity-reputation-history
  {identity: principal, timestamp: uint}
  {
    previous-tier: uint,
    new-tier: uint,
    attestation-agent: principal,
    reputation-delta: int
  }
)

;; Agent performance metrics for network health
(define-map agent-performance-metrics
  principal
  {
    total-attestations: uint,
    successful-attestations: uint,
    disputed-attestations: uint,
    average-processing-time: uint,
    trust-network-rating: uint
  }
)

;; Protocol governance parameters
(define-data-var min-agent-reputation uint u75)
(define-data-var attestation-fee uint u1000)
(define-data-var max-attestations-per-agent uint u100)

;; Enhanced validation for attestation agent eligibility
(define-private (validate-attestation-agent (agent principal))
  (and 
    (not (is-eq agent PROTOCOL-GUARDIAN))
    (is-some (some agent))
  )
)

;; Comprehensive agent authorization with reputation requirements
(define-public (authorize-attestation-agent 
  (agent principal) 
  (initial-reputation uint)
  (specialization-tiers (list 5 uint))
)
  (begin
    (try! (validate-protocol-guardian))
    (asserts! (validate-attestation-agent agent) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (>= initial-reputation (var-get min-agent-reputation)) ERR-REPUTATION-THRESHOLD-NOT-MET)
    
    (map-set attestation-agents agent {
      is-active: true,
      authorization-timestamp: block-height,
      attestations-completed: u0,
      reputation-score: initial-reputation,
      specialization-tiers: specialization-tiers,
      suspension-status: false,
      last-activity: block-height
    })
    
    (map-set agent-performance-metrics agent {
      total-attestations: u0,
      successful-attestations: u0,
      disputed-attestations: u0,
      average-processing-time: u0,
      trust-network-rating: initial-reputation
    })
    
    (emit-agent-authorized agent PROTOCOL-GUARDIAN)
    (ok true)
  )
)

;; Agent management functions
(define-public (suspend-agent (agent principal))
  (begin
    (try! (validate-protocol-guardian))
    (match (map-get? attestation-agents agent)
      agent-record
        (begin
          (map-set attestation-agents agent 
            (merge agent-record { suspension-status: true })
          )
          (ok true)
        )
      ERR-IDENTITY-NOT-FOUND
    )
  )
)

(define-public (update-agent-reputation (agent principal) (new-reputation uint))
  (begin
    (try! (validate-protocol-guardian))
    (match (map-get? attestation-agents agent)
      agent-record
        (begin
          (map-set attestation-agents agent 
            (merge agent-record { reputation-score: new-reputation })
          )
          (ok true)
        )
      ERR-IDENTITY-NOT-FOUND
    )
  )
)

;; Guardian authorization with enhanced security
(define-private (validate-protocol-guardian)
  (if (is-eq tx-sender PROTOCOL-GUARDIAN)
      (ok true)
      ERR-UNAUTHORIZED-ACCESS)
)

;; Validate agent authorization and status
(define-private (validate-agent-authorization (agent principal))
  (match (map-get? attestation-agents agent)
    agent-record
      (and 
        (get is-active agent-record)
        (not (get suspension-status agent-record))
        (>= (get reputation-score agent-record) (var-get min-agent-reputation))
      )
    false
  )
)

;; Enhanced identity registration with metadata support
(define-public (establish-digital-identity 
  (display-name (string-ascii 100))
  (contact-identifier (string-ascii 100))
  (metadata-hash (optional (buff 32)))
)
  (let 
    (
      (identity-record {
        display-name: display-name,
        contact-identifier: contact-identifier,
        credential-artifacts: (list),
        attestation-status: false,
        trust-tier: u0,
        attestation-timestamp: u0,
        attestation-agent: none,
        reputation-score: u50,
        last-updated: block-height,
        attestation-expiry: u0,
        metadata-hash: metadata-hash
      })
    )
    (map-set digital-identities tx-sender identity-record)
    (emit-identity-registered tx-sender block-height)
    (ok true)
  )
)

;; Add credential artifacts with validation
(define-public (submit-credential-artifacts (artifacts (list 10 (string-ascii 255))))
  (match (map-get? digital-identities tx-sender)
    identity-record
      (begin
        (asserts! (<= (len artifacts) MAX-CREDENTIAL-ARTIFACTS) ERR-INVALID-CREDENTIAL-FORMAT)
        (map-set digital-identities tx-sender 
          (merge identity-record {
            credential-artifacts: artifacts,
            last-updated: block-height
          })
        )
        (emit-credentials-submitted tx-sender (len artifacts))
        (ok true)
      )
    ERR-IDENTITY-NOT-FOUND
  )
)

;; Enhanced attestation request validation
(define-private (validate-attestation-request 
  (identity-holder principal)
  (trust-tier uint)
  (agent principal)
)
  (and
    (is-some (some identity-holder))
    (>= trust-tier MIN-TRUST_TIER)
    (<= trust-tier MAX-TRUST-TIER)
    (validate-agent-authorization agent)
    (not (is-eq identity-holder agent))
  )
)

;; Check if attestation has expired
(define-private (is-attestation-valid (attestation-expiry uint))
  (> attestation-expiry block-height)
)

;; Advanced identity attestation with comprehensive validation
(define-public (attest-identity-credentials 
  (identity-holder principal) 
  (trust-tier uint)
  (reputation-adjustment int)
)
  (begin
    ;; Validate attestation agent authorization
    (asserts! (validate-agent-authorization tx-sender) ERR-AGENT-NOT-AUTHORIZED)
    
    ;; Validate attestation request parameters
    (asserts! 
      (validate-attestation-request identity-holder trust-tier tx-sender) 
      ERR-ATTESTATION-PROCESS-FAILED
    )
    
    (match (map-get? digital-identities identity-holder)
      identity-record 
        (let
          (
            (current-expiry (get attestation-expiry identity-record))
            (new-expiry (+ block-height ATTESTATION-VALIDITY-PERIOD))
            (new-reputation (+ (get reputation-score identity-record) (if (> reputation-adjustment 0) (to-uint reputation-adjustment) u0)))
          )
          ;; Check if current attestation is still valid
          (if (or 
                (not (get attestation-status identity-record))
                (not (is-attestation-valid current-expiry))
              )
              (begin
                ;; Update identity record
                (map-set digital-identities identity-holder 
                  (merge identity-record {
                    attestation-status: true,
                    trust-tier: trust-tier,
                    attestation-timestamp: block-height,
                    attestation-agent: (some tx-sender),
                    reputation-score: new-reputation,
                    last-updated: block-height,
                    attestation-expiry: new-expiry
                  })
                )
                
                ;; Update agent statistics
                (update-agent-stats tx-sender)
                
                ;; Record reputation history
                (map-set identity-reputation-history 
                  {identity: identity-holder, timestamp: block-height}
                  {
                    previous-tier: (get trust-tier identity-record),
                    new-tier: trust-tier,
                    attestation-agent: tx-sender,
                    reputation-delta: reputation-adjustment
                  }
                )
                
                (emit-attestation-completed identity-holder tx-sender trust-tier)
                (ok true)
              )
              ERR-CREDENTIALS-ALREADY-ATTESTED
          )
        )
      ERR-IDENTITY-NOT-FOUND
    )
  )
)

;; Update agent performance statistics
(define-private (update-agent-stats (agent principal))
  (match (map-get? attestation-agents agent)
    agent-record
      (let
        (
          (new-count (+ (get attestations-completed agent-record) u1))
        )
        (map-set attestation-agents agent 
          (merge agent-record {
            attestations-completed: new-count,
            last-activity: block-height
          })
        )
        
        (match (map-get? agent-performance-metrics agent)
          metrics
            (map-set agent-performance-metrics agent
              (merge metrics {
                total-attestations: (+ (get total-attestations metrics) u1),
                successful-attestations: (+ (get successful-attestations metrics) u1)
              })
            )
          ;; If no metrics exist, create new entry
          (map-set agent-performance-metrics agent {
            total-attestations: u1,
            successful-attestations: u1,
            disputed-attestations: u0,
            average-processing-time: u0,
            trust-network-rating: (get reputation-score agent-record)
          })
        )
      )
    false
  )
)

;; Enhanced attestation status query with comprehensive data
(define-read-only (get-attestation-status (identity-holder principal))
  (match (map-get? digital-identities identity-holder)
    identity-record 
      (some {
        attestation-status: (get attestation-status identity-record),
        trust-tier: (get trust-tier identity-record),
        attestation-timestamp: (get attestation-timestamp identity-record),
        attestation-agent: (get attestation-agent identity-record),
        reputation-score: (get reputation-score identity-record),
        attestation-expiry: (get attestation-expiry identity-record),
        is-expired: (not (is-attestation-valid (get attestation-expiry identity-record)))
      })
    none
  )
)

;; Get comprehensive identity profile
(define-read-only (get-identity-profile (identity-holder principal))
  (map-get? digital-identities identity-holder)
)

;; Get agent performance data
(define-read-only (get-agent-performance (agent principal))
  (map-get? agent-performance-metrics agent)
)

;; Get agent details
(define-read-only (get-agent-details (agent principal))
  (map-get? attestation-agents agent)
)

;; Protocol governance functions
(define-public (update-min-agent-reputation (new-minimum uint))
  (begin
    (try! (validate-protocol-guardian))
    (var-set min-agent-reputation new-minimum)
    (ok true)
  )
)

(define-public (update-attestation-fee (new-fee uint))
  (begin
    (try! (validate-protocol-guardian))
    (var-set attestation-fee new-fee)
    (ok true)
  )
)

;; Batch operations for efficiency
(define-public (batch-attest-identities 
  (attestation-requests (list 10 {identity: principal, trust-tier: uint, reputation-adjustment: int}))
)
  (begin
    (asserts! (validate-agent-authorization tx-sender) ERR-AGENT-NOT-AUTHORIZED)
    (fold process-batch-attestation attestation-requests (ok (list)))
  )
)

(define-private (process-batch-attestation 
  (request {identity: principal, trust-tier: uint, reputation-adjustment: int})
  (previous-result (response (list 10 bool) uint))
)
  (match previous-result
    success-list
      (match (attest-identity-credentials 
               (get identity request) 
               (get trust-tier request) 
               (get reputation-adjustment request))
        success (ok (unwrap-panic (as-max-len? (append success-list true) u10)))
        error (err error)
      )
    error (err error)
  )
)

;; Emergency functions for protocol security
(define-public (emergency-revoke-attestation (identity-holder principal))
  (begin
    (try! (validate-protocol-guardian))
    (match (map-get? digital-identities identity-holder)
      identity-record
        (begin
          (map-set digital-identities identity-holder 
            (merge identity-record {
              attestation-status: false,
              trust-tier: u0,
              attestation-expiry: u0
            })
          )
          (ok true)
        )
      ERR-IDENTITY-NOT-FOUND
    )
  )
)
