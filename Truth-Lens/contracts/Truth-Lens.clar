;; Truth Lens - AI-Powered Fact-Checking with Consensus Mechanisms
;; A decentralized fact-checking platform with reputation system

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VERIFIED (err u102))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u103))
(define-constant ERR-INVALID-VOTE (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-CLAIM-NOT-ACTIVE (err u106))

;; Minimum reputation required to participate in fact-checking
(define-constant MIN-REPUTATION u10)

;; Voting thresholds
(define-constant CONSENSUS-THRESHOLD u5) ;; Minimum votes needed for consensus
(define-constant REPUTATION-THRESHOLD u100) ;; Minimum total reputation for consensus

;; Data Variables
(define-data-var next-claim-id uint u1)
(define-data-var platform-fee uint u100) ;; Fee in microSTX

;; Data Maps

;; User reputation scores
(define-map user-reputation principal uint)

;; Fact-checking claims
(define-map claims uint {
    content-hash: (buff 32),
    submitter: principal,
    ai-confidence: uint, ;; AI confidence score (0-100)
    status: (string-ascii 20), ;; "pending", "verified", "false", "disputed"
    total-votes: uint,
    true-votes: uint,
    false-votes: uint,
    total-reputation-weight: uint,
    true-reputation-weight: uint,
    false-reputation-weight: uint,
    created-at: uint,
    resolved-at: (optional uint)
})

;; User votes on claims
(define-map votes {claim-id: uint, voter: principal} {
    vote: bool, ;; true = claim is true, false = claim is false
    reputation-weight: uint,
    timestamp: uint
})

;; User statistics for reputation calculation
(define-map user-stats principal {
    total-votes: uint,
    correct-votes: uint,
    claims-submitted: uint,
    verified-claims: uint
})

;; Public Functions

;; Initialize user reputation (can only be called once per user)
(define-public (initialize-reputation)
    (begin
        (asserts! (is-none (map-get? user-reputation tx-sender)) (err u107))
        (map-set user-reputation tx-sender u50) ;; Starting reputation
        (map-set user-stats tx-sender {
            total-votes: u0,
            correct-votes: u0,
            claims-submitted: u0,
            verified-claims: u0
        })
        (ok u50)
    )
)

;; Submit a new fact-checking claim
(define-public (submit-claim (content-hash (buff 32)) (ai-confidence uint))
    (let (
        (claim-id (var-get next-claim-id))
        (current-reputation (default-to u0 (map-get? user-reputation tx-sender)))
    )
        (asserts! (>= current-reputation MIN-REPUTATION) ERR-INSUFFICIENT-REPUTATION)
        (asserts! (<= ai-confidence u100) (err u108))
        
        ;; Create new claim
        (map-set claims claim-id {
            content-hash: content-hash,
            submitter: tx-sender,
            ai-confidence: ai-confidence,
            status: "pending",
            total-votes: u0,
            true-votes: u0,
            false-votes: u0,
            total-reputation-weight: u0,
            true-reputation-weight: u0,
            false-reputation-weight: u0,
            created-at: stacks-block-height,
            resolved-at: none
        })
        
        ;; Update user stats
        (update-user-claims-submitted tx-sender)
        
        ;; Increment claim ID
        (var-set next-claim-id (+ claim-id u1))
        
        (ok claim-id)
    )
)

;; Vote on a claim
(define-public (vote-on-claim (claim-id uint) (vote bool))
    (let (
        (voter-reputation (default-to u0 (map-get? user-reputation tx-sender)))
        (claim-data (unwrap! (map-get? claims claim-id) ERR-NOT-FOUND))
        (vote-key {claim-id: claim-id, voter: tx-sender})
    )
        ;; Validation checks
        (asserts! (>= voter-reputation MIN-REPUTATION) ERR-INSUFFICIENT-REPUTATION)
        (asserts! (is-eq (get status claim-data) "pending") ERR-CLAIM-NOT-ACTIVE)
        (asserts! (is-none (map-get? votes vote-key)) ERR-ALREADY-VOTED)
        
        ;; Record the vote
        (map-set votes vote-key {
            vote: vote,
            reputation-weight: voter-reputation,
            timestamp: stacks-block-height
        })
        
        ;; Update claim vote counts
        (let (
            (new-total-votes (+ (get total-votes claim-data) u1))
            (new-total-reputation (+ (get total-reputation-weight claim-data) voter-reputation))
            (new-true-votes (if vote (+ (get true-votes claim-data) u1) (get true-votes claim-data)))
            (new-true-reputation (if vote 
                (+ (get true-reputation-weight claim-data) voter-reputation) 
                (get true-reputation-weight claim-data)))
            (new-false-votes (if vote (get false-votes claim-data) (+ (get false-votes claim-data) u1)))
            (new-false-reputation (if vote 
                (get false-reputation-weight claim-data)
                (+ (get false-reputation-weight claim-data) voter-reputation)))
        )
            (map-set claims claim-id (merge claim-data {
                total-votes: new-total-votes,
                true-votes: new-true-votes,
                false-votes: new-false-votes,
                total-reputation-weight: new-total-reputation,
                true-reputation-weight: new-true-reputation,
                false-reputation-weight: new-false-reputation
            }))
            
            ;; Update voter stats
            (update-user-total-votes tx-sender)
            
            ;; Check if consensus is reached
            (try! (check-and-resolve-consensus claim-id))
            
            (ok true)
        )
    )
)

;; Read-only Functions

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
    (default-to u0 (map-get? user-reputation user))
)

;; Get claim details
(define-read-only (get-claim (claim-id uint))
    (map-get? claims claim-id)
)

;; Get user vote on a claim
(define-read-only (get-user-vote (claim-id uint) (user principal))
    (map-get? votes {claim-id: claim-id, voter: user})
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
    (map-get? user-stats user)
)

;; Get current claim ID counter
(define-read-only (get-next-claim-id)
    (var-get next-claim-id)
)

;; Check if consensus requirements are met
(define-read-only (check-consensus-requirements (claim-id uint))
    (match (map-get? claims claim-id)
        claim-data (let (
            (total-votes (get total-votes claim-data))
            (total-reputation (get total-reputation-weight claim-data))
        )
            {
                votes-threshold-met: (>= total-votes CONSENSUS-THRESHOLD),
                reputation-threshold-met: (>= total-reputation REPUTATION-THRESHOLD),
                consensus-ready: (and 
                    (>= total-votes CONSENSUS-THRESHOLD)
                    (>= total-reputation REPUTATION-THRESHOLD)
                )
            }
        )
        {votes-threshold-met: false, reputation-threshold-met: false, consensus-ready: false}
    )
)

;; Private Functions

;; Check and resolve consensus if requirements are met
(define-private (check-and-resolve-consensus (claim-id uint))
    (let (
        (claim-data (unwrap! (map-get? claims claim-id) ERR-NOT-FOUND))
        (consensus-check (check-consensus-requirements claim-id))
    )
        (if (get consensus-ready consensus-check)
            (let (
                (true-weight (get true-reputation-weight claim-data))
                (false-weight (get false-reputation-weight claim-data))
                (final-status (if (> true-weight false-weight) "verified" "false"))
                (is-verified (is-eq final-status "verified"))
            )
                ;; Update claim status
                (map-set claims claim-id (merge claim-data {
                    status: final-status,
                    resolved-at: (some stacks-block-height)
                }))
                
                ;; Update reputation for all voters
                (update-voter-reputations claim-id is-verified)
                
                ;; Update submitter stats if claim is verified
                (if is-verified
                    (update-user-verified-claims (get submitter claim-data))
                    true
                )
                (ok true)
            )
            (ok true)
        )
    )
)

;; Update voter reputations based on consensus result
(define-private (update-voter-reputations (claim-id uint) (claim-is-true bool))
    ;; Note: In a full implementation, this would iterate through all voters
    ;; For simplicity, this is a placeholder that would need to be called
    ;; externally for each voter or implemented with a different pattern
    true
)

;; Update user statistics - total votes
(define-private (update-user-total-votes (user principal))
    (match (map-get? user-stats user)
        current-stats (map-set user-stats user 
            (merge current-stats {total-votes: (+ (get total-votes current-stats) u1)}))
        (map-set user-stats user {total-votes: u1, correct-votes: u0, claims-submitted: u0, verified-claims: u0})
    )
)

;; Update user statistics - claims submitted
(define-private (update-user-claims-submitted (user principal))
    (match (map-get? user-stats user)
        current-stats (map-set user-stats user 
            (merge current-stats {claims-submitted: (+ (get claims-submitted current-stats) u1)}))
        (map-set user-stats user {total-votes: u0, correct-votes: u0, claims-submitted: u1, verified-claims: u0})
    )
)

;; Update user statistics - verified claims
(define-private (update-user-verified-claims (user principal))
    (match (map-get? user-stats user)
        current-stats (begin
            (map-set user-stats user 
                (merge current-stats {verified-claims: (+ (get verified-claims current-stats) u1)}))
            ;; Increase reputation for successful claim submission
            (map-set user-reputation user 
                (+ (default-to u0 (map-get? user-reputation user)) u5))
        )
        false
    )
)

;; Admin function to adjust user reputation (emergency use)
(define-public (admin-adjust-reputation (user principal) (new-reputation uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set user-reputation user new-reputation)
        (ok true)
    )
)