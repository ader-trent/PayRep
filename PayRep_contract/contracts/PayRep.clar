;; title: PayRep
;; version: 1.0.0
;; summary: On-chain reputation scoring protocol for payment processing addresses
;; description: Mints and manages reputation scores for payment processors using oracle data

;; traits
;;

;; token definitions
;; SIP-009 compliant NFT for reputation badges
(define-non-fungible-token reputation-badge uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-ORACLE (err u101))
(define-constant ERR-ALREADY-REGISTERED (err u102))
(define-constant ERR-NOT-REGISTERED (err u103))
(define-constant ERR-INVALID-SCORE (err u104))
(define-constant ERR-BADGE-NOT-FOUND (err u105))
(define-constant ERR-SCORE-TOO-LOW (err u106))

;; Score thresholds for reputation tiers
(define-constant BRONZE-THRESHOLD u50)
(define-constant SILVER-THRESHOLD u70)
(define-constant GOLD-THRESHOLD u85)
(define-constant PLATINUM-THRESHOLD u95)

;; data vars
(define-data-var badge-counter uint u0)
(define-data-var min-score-for-badge uint u50)

;; data maps
;; Authorized oracles that can submit reputation data
(define-map authorized-oracles principal bool)

;; Payment processor registration and reputation data
(define-map processor-data
    principal
    {
        registered-at: uint,
        total-transactions: uint,
        successful-transactions: uint,
        failed-transactions: uint,
        dispute-count: uint,
        current-score: uint,
        last-updated: uint,
        badge-id: (optional uint)
    }
)

;; Badge metadata
(define-map badge-metadata
    uint
    {
        processor: principal,
        tier: (string-ascii 10),
        minted-at: uint,
        score-at-mint: uint
    }
)

;; Oracle submission history
(define-map oracle-submissions
    { oracle: principal, processor: principal, block: uint }
    {
        transactions-reported: uint,
        successes-reported: uint,
        failures-reported: uint,
        disputes-reported: uint
    }
)

;; public functions

;; Contract owner functions
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-oracles oracle true))
    )
)

(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-delete authorized-oracles oracle))
    )
)

(define-public (set-min-badge-score (new-min uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-min u100) ERR-INVALID-SCORE)
        (ok (var-set min-score-for-badge new-min))
    )
)

;; Payment processor registration
(define-public (register-processor)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? processor-data caller)) ERR-ALREADY-REGISTERED)
        (ok (map-set processor-data caller {
            registered-at: stacks-block-height,
            total-transactions: u0,
            successful-transactions: u0,
            failed-transactions: u0,
            dispute-count: u0,
            current-score: u0,
            last-updated: stacks-block-height,
            badge-id: none
        }))
    )
)

;; Oracle data submission
(define-public (submit-processor-data
    (processor principal)
    (transactions uint)
    (successes uint)
    (failures uint)
    (disputes uint))
    (let
        (
            (oracle tx-sender)
            (existing-data (unwrap! (map-get? processor-data processor) ERR-NOT-REGISTERED))
        )
        ;; Verify oracle authorization
        (asserts! (is-oracle oracle) ERR-NOT-ORACLE)

        ;; Validate data consistency
        (asserts! (is-eq transactions (+ successes failures)) ERR-INVALID-SCORE)

        ;; Update processor data
        (let
            (
                (new-total (+ (get total-transactions existing-data) transactions))
                (new-successes (+ (get successful-transactions existing-data) successes))
                (new-failures (+ (get failed-transactions existing-data) failures))
                (new-disputes (+ (get dispute-count existing-data) disputes))
                (new-score (calculate-score new-successes new-total new-disputes))
            )
            ;; Record oracle submission
            (map-set oracle-submissions
                { oracle: oracle, processor: processor, block: stacks-block-height }
                {
                    transactions-reported: transactions,
                    successes-reported: successes,
                    failures-reported: failures,
                    disputes-reported: disputes
                }
            )

            ;; Update processor data
            (ok (map-set processor-data processor {
                registered-at: (get registered-at existing-data),
                total-transactions: new-total,
                successful-transactions: new-successes,
                failed-transactions: new-failures,
                dispute-count: new-disputes,
                current-score: new-score,
                last-updated: stacks-block-height,
                badge-id: (get badge-id existing-data)
            }))
        )
    )
)

;; Mint reputation badge for qualified processors
(define-public (mint-reputation-badge)
    (let
        (
            (caller tx-sender)
            (data (unwrap! (map-get? processor-data caller) ERR-NOT-REGISTERED))
            (score (get current-score data))
            (new-badge-id (+ (var-get badge-counter) u1))
        )
        ;; Check if processor already has a badge
        (asserts! (is-none (get badge-id data)) ERR-ALREADY-REGISTERED)

        ;; Check minimum score requirement
        (asserts! (>= score (var-get min-score-for-badge)) ERR-SCORE-TOO-LOW)

        ;; Mint the NFT badge
        (try! (nft-mint? reputation-badge new-badge-id caller))

        ;; Update badge counter
        (var-set badge-counter new-badge-id)

        ;; Store badge metadata
        (map-set badge-metadata new-badge-id {
            processor: caller,
            tier: (get-tier-name score),
            minted-at: stacks-block-height,
            score-at-mint: score
        })

        ;; Update processor data with badge ID
        (map-set processor-data caller (merge data { badge-id: (some new-badge-id) }))

        (ok new-badge-id)
    )
)

;; Upgrade badge tier based on improved score
(define-public (upgrade-badge-tier)
    (let
        (
            (caller tx-sender)
            (data (unwrap! (map-get? processor-data caller) ERR-NOT-REGISTERED))
            (badge-id (unwrap! (get badge-id data) ERR-BADGE-NOT-FOUND))
            (current-badge-data (unwrap! (map-get? badge-metadata badge-id) ERR-BADGE-NOT-FOUND))
            (current-score (get current-score data))
            (new-tier (get-tier-name current-score))
        )
        ;; Update badge metadata with new tier
        (ok (map-set badge-metadata badge-id (merge current-badge-data {
            tier: new-tier,
            score-at-mint: current-score
        })))
    )
)

;; read only functions

(define-read-only (get-processor-data (processor principal))
    (map-get? processor-data processor)
)

(define-read-only (get-processor-score (processor principal))
    (match (map-get? processor-data processor)
        data (some (get current-score data))
        none
    )
)

(define-read-only (get-badge-metadata (badge-id uint))
    (map-get? badge-metadata badge-id)
)

(define-read-only (is-oracle (account principal))
    (default-to false (map-get? authorized-oracles account))
)

(define-read-only (get-processor-tier (processor principal))
    (match (map-get? processor-data processor)
        data (some (get-tier-name (get current-score data)))
        none
    )
)

(define-read-only (get-badge-owner (badge-id uint))
    (nft-get-owner? reputation-badge badge-id)
)

(define-read-only (get-total-badges)
    (var-get badge-counter)
)

(define-read-only (get-min-badge-score)
    (var-get min-score-for-badge)
)

(define-read-only (is-processor-registered (processor principal))
    (is-some (map-get? processor-data processor))
)

;; private functions

;; Calculate reputation score based on transaction success rate and disputes
(define-private (calculate-score (successes uint) (total uint) (disputes uint))
    (if (is-eq total u0)
        u0
        (let
            (
                ;; Base score from success rate (0-100)
                (success-rate (/ (* successes u100) total))
                ;; Penalty for disputes (each dispute reduces score by 2 points, max 20 point reduction)
                (dispute-penalty (if (> (* disputes u2) u20) u20 (* disputes u2)))
            )
            ;; Final score (minimum 0)
            (if (> dispute-penalty success-rate)
                u0
                (- success-rate dispute-penalty)
            )
        )
    )
)

;; Get tier name based on score
(define-private (get-tier-name (score uint))
    (if (>= score PLATINUM-THRESHOLD)
        "PLATINUM"
        (if (>= score GOLD-THRESHOLD)
            "GOLD"
            (if (>= score SILVER-THRESHOLD)
                "SILVER"
                (if (>= score BRONZE-THRESHOLD)
                    "BRONZE"
                    "UNRANKED"
                )
            )
        )
    )
)
