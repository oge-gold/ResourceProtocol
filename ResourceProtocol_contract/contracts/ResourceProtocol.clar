;; title: ResourceProtocol
;; version: 1.0.0
;; summary: Natural resource governance contract for preservation capital determinations
;; description: Manages habitat initiatives with oracle-fed sustainability metrics and participatory voting

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-voting-closed (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-insufficient-metrics (err u108))

;; Initiative status types
(define-constant status-proposed u1)
(define-constant status-voting u2)
(define-constant status-approved u3)
(define-constant status-rejected u4)
(define-constant status-active u5)
(define-constant status-completed u6)

;; Minimum thresholds
(define-constant min-sustainability-score u60)
(define-constant min-voting-participation u20)

;; data vars
;;
(define-data-var initiative-nonce uint u0)
(define-data-var total-preservation-capital uint u0)
(define-data-var oracle-address (optional principal) none)

;; data maps
;;
;; Habitat initiatives tracking
(define-map initiatives
    { initiative-id: uint }
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        proposer: principal,
        requested-capital: uint,
        allocated-capital: uint,
        status: uint,
        sustainability-score: uint,
        biodiversity-index: uint,
        carbon-offset: uint,
        votes-for: uint,
        votes-against: uint,
        total-voters: uint,
        created-at: uint,
        voting-ends-at: uint
    }
)

;; Voter tracking for each initiative
(define-map initiative-votes
    { initiative-id: uint, voter: principal }
    {
        vote-for: bool,
        vote-weight: uint,
        voted-at: uint
    }
)

;; Sustainability metrics from oracle
(define-map sustainability-metrics
    { initiative-id: uint }
    {
        biodiversity-score: uint,
        water-quality: uint,
        soil-health: uint,
        carbon-sequestration: uint,
        habitat-coverage: uint,
        last-updated: uint,
        oracle-verified: bool
    }
)

;; Capital allocations tracking
(define-map capital-allocations
    { initiative-id: uint }
    {
        allocated-amount: uint,
        disbursed-amount: uint,
        remaining-amount: uint,
        allocation-date: uint
    }
)

;; Voter reputation (based on participation)
(define-map voter-reputation
    { voter: principal }
    {
        total-votes: uint,
        successful-votes: uint,
        reputation-score: uint
    }
)

;; public functions
;;

;; Propose a new habitat initiative
(define-public (propose-initiative
    (name (string-ascii 100))
    (description (string-ascii 500))
    (requested-capital uint)
    (voting-duration uint))
    (let
        (
            (initiative-id (+ (var-get initiative-nonce) u1))
        )
        (asserts! (> requested-capital u0) err-invalid-amount)
        (asserts! (> voting-duration u0) err-invalid-amount)

        (map-set initiatives
            { initiative-id: initiative-id }
            {
                name: name,
                description: description,
                proposer: tx-sender,
                requested-capital: requested-capital,
                allocated-capital: u0,
                status: status-proposed,
                sustainability-score: u0,
                biodiversity-index: u0,
                carbon-offset: u0,
                votes-for: u0,
                votes-against: u0,
                total-voters: u0,
                created-at: stacks-block-height,
                voting-ends-at: (+ stacks-block-height voting-duration)
            }
        )

        (var-set initiative-nonce initiative-id)
        (ok initiative-id)
    )
)

;; Oracle submits sustainability metrics
(define-public (submit-sustainability-metrics
    (initiative-id uint)
    (biodiversity-score uint)
    (water-quality uint)
    (soil-health uint)
    (carbon-sequestration uint)
    (habitat-coverage uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) err-not-found))
            (oracle (var-get oracle-address))
        )
        ;; Only authorized oracle can submit metrics
        (asserts! (is-eq (some tx-sender) oracle) err-unauthorized)

        (map-set sustainability-metrics
            { initiative-id: initiative-id }
            {
                biodiversity-score: biodiversity-score,
                water-quality: water-quality,
                soil-health: soil-health,
                carbon-sequestration: carbon-sequestration,
                habitat-coverage: habitat-coverage,
                last-updated: stacks-block-height,
                oracle-verified: true
            }
        )

        ;; Calculate overall sustainability score (average of metrics)
        (let
            (
                (total-score (+ biodiversity-score (+ water-quality (+ soil-health (+ carbon-sequestration habitat-coverage)))))
                (avg-score (/ total-score u5))
            )
            (map-set initiatives
                { initiative-id: initiative-id }
                (merge initiative {
                    sustainability-score: avg-score,
                    biodiversity-index: biodiversity-score,
                    carbon-offset: carbon-sequestration
                })
            )
            (ok avg-score)
        )
    )
)

;; Open initiative for voting (after metrics are submitted)
(define-public (open-voting (initiative-id uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) err-not-found))
            (metrics (map-get? sustainability-metrics { initiative-id: initiative-id }))
        )
        ;; Only proposer or contract owner can open voting
        (asserts! (or (is-eq tx-sender (get proposer initiative))
                     (is-eq tx-sender contract-owner)) err-unauthorized)

        ;; Ensure initiative is in proposed status
        (asserts! (is-eq (get status initiative) status-proposed) err-invalid-status)

        ;; Verify sustainability metrics exist
        (asserts! (is-some metrics) err-insufficient-metrics)

        ;; Update status to voting
        (map-set initiatives
            { initiative-id: initiative-id }
            (merge initiative { status: status-voting })
        )
        (ok true)
    )
)

;; Cast vote on an initiative
(define-public (cast-vote (initiative-id uint) (vote-for bool) (vote-weight uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) err-not-found))
            (existing-vote (map-get? initiative-votes { initiative-id: initiative-id, voter: tx-sender }))
            (voter-rep (default-to
                { total-votes: u0, successful-votes: u0, reputation-score: u100 }
                (map-get? voter-reputation { voter: tx-sender })))
        )
        ;; Verify voting is open
        (asserts! (is-eq (get status initiative) status-voting) err-invalid-status)

        ;; Verify voting period hasn't ended
        (asserts! (<= stacks-block-height (get voting-ends-at initiative)) err-voting-closed)

        ;; Verify voter hasn't already voted
        (asserts! (is-none existing-vote) err-already-voted)

        ;; Weight can be adjusted based on reputation
        (let
            (
                (adjusted-weight (/ (* vote-weight (get reputation-score voter-rep)) u100))
            )
            ;; Record vote
            (map-set initiative-votes
                { initiative-id: initiative-id, voter: tx-sender }
                {
                    vote-for: vote-for,
                    vote-weight: adjusted-weight,
                    voted-at: stacks-block-height
                }
            )

            ;; Update initiative vote counts
            (map-set initiatives
                { initiative-id: initiative-id }
                (merge initiative {
                    votes-for: (if vote-for (+ (get votes-for initiative) adjusted-weight) (get votes-for initiative)),
                    votes-against: (if vote-for (get votes-against initiative) (+ (get votes-against initiative) adjusted-weight)),
                    total-voters: (+ (get total-voters initiative) u1)
                })
            )

            ;; Update voter reputation
            (map-set voter-reputation
                { voter: tx-sender }
                (merge voter-rep {
                    total-votes: (+ (get total-votes voter-rep) u1)
                })
            )

            (ok true)
        )
    )
)

;; Finalize voting and determine outcome
(define-public (finalize-voting (initiative-id uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) err-not-found))
            (metrics (unwrap! (map-get? sustainability-metrics { initiative-id: initiative-id }) err-insufficient-metrics))
        )
        ;; Verify voting period has ended
        (asserts! (> stacks-block-height (get voting-ends-at initiative)) err-voting-closed)

        ;; Verify initiative is in voting status
        (asserts! (is-eq (get status initiative) status-voting) err-invalid-status)

        ;; Determine if initiative is approved
        (let
            (
                (total-votes (+ (get votes-for initiative) (get votes-against initiative)))
                (approval-rate (if (> total-votes u0)
                    (/ (* (get votes-for initiative) u100) total-votes)
                    u0))
                (sustainability-meets-threshold (>= (get sustainability-score initiative) min-sustainability-score))
                (is-approved (and (>= approval-rate u50) sustainability-meets-threshold))
            )
            ;; Update initiative status
            (map-set initiatives
                { initiative-id: initiative-id }
                (merge initiative {
                    status: (if is-approved status-approved status-rejected)
                })
            )

            ;; If approved, allocate capital
            (if is-approved
                (begin
                    (try! (allocate-capital initiative-id (get requested-capital initiative)))
                    (ok { approved: true, allocated: (get requested-capital initiative) })
                )
                (ok { approved: false, allocated: u0 })
            )
        )
    )
)

;; Allocate preservation capital to approved initiative
(define-public (allocate-capital (initiative-id uint) (amount uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) err-not-found))
        )
        ;; Only contract owner can allocate capital
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        ;; Verify initiative is approved
        (asserts! (is-eq (get status initiative) status-approved) err-invalid-status)

        ;; Record allocation
        (map-set capital-allocations
            { initiative-id: initiative-id }
            {
                allocated-amount: amount,
                disbursed-amount: u0,
                remaining-amount: amount,
                allocation-date: stacks-block-height
            }
        )

        ;; Update initiative with allocated capital
        (map-set initiatives
            { initiative-id: initiative-id }
            (merge initiative {
                allocated-capital: amount,
                status: status-active
            })
        )

        ;; Update total preservation capital
        (var-set total-preservation-capital (+ (var-get total-preservation-capital) amount))

        (ok true)
    )
)

;; Disburse capital to initiative
(define-public (disburse-capital (initiative-id uint) (amount uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) err-not-found))
            (allocation (unwrap! (map-get? capital-allocations { initiative-id: initiative-id }) err-not-found))
        )
        ;; Only contract owner can disburse
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        ;; Verify sufficient remaining capital
        (asserts! (<= amount (get remaining-amount allocation)) err-invalid-amount)

        ;; Update allocation
        (map-set capital-allocations
            { initiative-id: initiative-id }
            (merge allocation {
                disbursed-amount: (+ (get disbursed-amount allocation) amount),
                remaining-amount: (- (get remaining-amount allocation) amount)
            })
        )

        (ok true)
    )
)

;; Set oracle address (only owner)
(define-public (set-oracle (new-oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set oracle-address (some new-oracle))
        (ok true)
    )
)

;; read only functions
;;

;; Get initiative details
(define-read-only (get-initiative (initiative-id uint))
    (map-get? initiatives { initiative-id: initiative-id })
)

;; Get sustainability metrics for initiative
(define-read-only (get-metrics (initiative-id uint))
    (map-get? sustainability-metrics { initiative-id: initiative-id })
)

;; Get capital allocation details
(define-read-only (get-allocation (initiative-id uint))
    (map-get? capital-allocations { initiative-id: initiative-id })
)

;; Get voter's vote on initiative
(define-read-only (get-vote (initiative-id uint) (voter principal))
    (map-get? initiative-votes { initiative-id: initiative-id, voter: voter })
)

;; Get voter reputation
(define-read-only (get-voter-reputation (voter principal))
    (map-get? voter-reputation { voter: voter })
)

;; Get total preservation capital
(define-read-only (get-total-capital)
    (ok (var-get total-preservation-capital))
)

;; Get current oracle address
(define-read-only (get-oracle)
    (ok (var-get oracle-address))
)

;; Get initiative count
(define-read-only (get-initiative-count)
    (ok (var-get initiative-nonce))
)

;; Check if initiative voting is active
(define-read-only (is-voting-active (initiative-id uint))
    (match (map-get? initiatives { initiative-id: initiative-id })
        initiative (ok (and
            (is-eq (get status initiative) status-voting)
            (<= stacks-block-height (get voting-ends-at initiative))
        ))
        (err err-not-found)
    )
)

;; Get initiative voting results
(define-read-only (get-voting-results (initiative-id uint))
    (match (map-get? initiatives { initiative-id: initiative-id })
        initiative (ok {
            votes-for: (get votes-for initiative),
            votes-against: (get votes-against initiative),
            total-voters: (get total-voters initiative),
            approval-rate: (if (> (+ (get votes-for initiative) (get votes-against initiative)) u0)
                (/ (* (get votes-for initiative) u100)
                   (+ (get votes-for initiative) (get votes-against initiative)))
                u0)
        })
        (err err-not-found)
    )
)

;; private functions
;;
