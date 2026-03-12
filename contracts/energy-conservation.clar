;; Energy Conservation Challenge Platform
;; A gamified system for rewarding households that reduce their energy consumption

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-challenge-inactive (err u104))
(define-constant err-challenge-ended (err u105))
(define-constant err-already-joined (err u106))
(define-constant err-not-participant (err u107))
(define-constant err-insufficient-balance (err u108))
(define-constant err-invalid-reading (err u109))
(define-constant err-no-rewards (err u110))
(define-constant err-challenge-active (err u111))

;; Data Variables
(define-data-var next-challenge-id uint u1)
(define-data-var platform-fee-percentage uint u5)
(define-data-var total-tokens-distributed uint u0)

;; Data Maps
(define-map challenges
    uint
    {
        creator: principal,
        name: (string-ascii 50),
        start-block: uint,
        end-block: uint,
        target-reduction-percentage: uint,
        reward-pool: uint,
        total-participants: uint,
        is-active: bool,
        is-finalized: bool
    }
)

(define-map participants
    { challenge-id: uint, user: principal }
    {
        baseline-usage: uint,
        total-readings: uint,
        total-consumption: uint,
        energy-saved: uint,
        tokens-earned: uint,
        has-claimed: bool,
        joined-at: uint
    }
)

(define-map user-profiles
    principal
    {
        total-challenges-joined: uint,
        total-energy-saved: uint,
        total-tokens-earned: uint,
        reputation-score: uint,
        last-active-block: uint
    }
)

(define-map energy-readings
    { challenge-id: uint, user: principal, reading-id: uint }
    {
        consumption: uint,
        timestamp: uint,
        block-height: uint,
        is-verified: bool
    }
)

(define-map leaderboard
    { challenge-id: uint, rank: uint }
    {
        user: principal,
        energy-saved: uint,
        reduction-percentage: uint
    }
)

(define-map user-token-balance
    principal
    uint
)

;; Read-only functions
(define-read-only (get-challenge (challenge-id uint))
    (map-get? challenges challenge-id)
)

(define-read-only (get-participant-info (challenge-id uint) (user principal))
    (map-get? participants { challenge-id: challenge-id, user: user })
)

(define-read-only (get-user-profile (user principal))
    (default-to 
        { 
            total-challenges-joined: u0,
            total-energy-saved: u0,
            total-tokens-earned: u0,
            reputation-score: u0,
            last-active-block: u0
        }
        (map-get? user-profiles user)
    )
)

(define-read-only (get-energy-reading (challenge-id uint) (user principal) (reading-id uint))
    (map-get? energy-readings { challenge-id: challenge-id, user: user, reading-id: reading-id })
)

(define-read-only (get-leaderboard-entry (challenge-id uint) (rank uint))
    (map-get? leaderboard { challenge-id: challenge-id, rank: rank })
)

(define-read-only (get-user-token-balance (user principal))
    (default-to u0 (map-get? user-token-balance user))
)

(define-read-only (calculate-reduction-percentage (baseline uint) (current uint))
    (if (>= current baseline)
        u0
        (/ (* (- baseline current) u100) baseline)
    )
)

(define-read-only (get-next-challenge-id)
    (var-get next-challenge-id)
)

(define-read-only (get-platform-stats)
    {
        total-challenges: (- (var-get next-challenge-id) u1),
        total-tokens-distributed: (var-get total-tokens-distributed),
        platform-fee: (var-get platform-fee-percentage)
    }
)

;; Public functions
(define-public (create-challenge 
    (name (string-ascii 50))
    (duration-blocks uint)
    (target-reduction uint)
    (reward-pool uint))
    (let
        (
            (challenge-id (var-get next-challenge-id))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration-blocks))
        )
        (asserts! (> duration-blocks u0) err-invalid-input)
        (asserts! (> target-reduction u0) err-invalid-input)
        (asserts! (<= target-reduction u100) err-invalid-input)
        (asserts! (> reward-pool u0) err-invalid-input)
        
        (map-set challenges challenge-id
            {
                creator: tx-sender,
                name: name,
                start-block: start-block,
                end-block: end-block,
                target-reduction-percentage: target-reduction,
                reward-pool: reward-pool,
                total-participants: u0,
                is-active: true,
                is-finalized: false
            }
        )
        
        (var-set next-challenge-id (+ challenge-id u1))
        (ok challenge-id)
    )
)

(define-public (join-challenge (challenge-id uint) (baseline-usage uint))
    (let
        (
            (challenge (unwrap! (map-get? challenges challenge-id) err-not-found))
            (participant-key { challenge-id: challenge-id, user: tx-sender })
        )
        (asserts! (get is-active challenge) err-challenge-inactive)
        (asserts! (< stacks-block-height (get end-block challenge)) err-challenge-ended)
        (asserts! (> baseline-usage u0) err-invalid-input)
        (asserts! (is-none (map-get? participants participant-key)) err-already-joined)
        
        (map-set participants participant-key
            {
                baseline-usage: baseline-usage,
                total-readings: u0,
                total-consumption: u0,
                energy-saved: u0,
                tokens-earned: u0,
                has-claimed: false,
                joined-at: stacks-block-height
            }
        )
        
        (map-set challenges challenge-id
            (merge challenge { total-participants: (+ (get total-participants challenge) u1) })
        )
        
        (update-user-profile tx-sender u1 u0 u0)
        (ok true)
    )
)

(define-public (submit-energy-reading (challenge-id uint) (consumption uint))
    (let
        (
            (challenge (unwrap! (map-get? challenges challenge-id) err-not-found))
            (participant-key { challenge-id: challenge-id, user: tx-sender })
            (participant (unwrap! (map-get? participants participant-key) err-not-participant))
            (reading-id (+ (get total-readings participant) u1))
        )
        (asserts! (get is-active challenge) err-challenge-inactive)
        (asserts! (< stacks-block-height (get end-block challenge)) err-challenge-ended)
        (asserts! (> consumption u0) err-invalid-reading)
        
        (map-set energy-readings
            { challenge-id: challenge-id, user: tx-sender, reading-id: reading-id }
            {
                consumption: consumption,
                timestamp: stacks-block-height,
                block-height: stacks-block-height,
                is-verified: true
            }
        )
        
        (map-set participants participant-key
            (merge participant 
                { 
                    total-readings: reading-id,
                    total-consumption: (+ (get total-consumption participant) consumption)
                }
            )
        )
        
        (update-user-profile tx-sender u0 u0 u0)
        (ok reading-id)
    )
)

(define-public (calculate-and-update-savings (challenge-id uint) (user principal))
    (let
        (
            (participant-key { challenge-id: challenge-id, user: user })
            (participant (unwrap! (map-get? participants participant-key) err-not-participant))
            (baseline (get baseline-usage participant))
            (total-consumption (get total-consumption participant))
            (reading-count (get total-readings participant))
            (average-consumption (if (> reading-count u0) (/ total-consumption reading-count) u0))
            (energy-saved (if (> baseline average-consumption) (- baseline average-consumption) u0))
        )
        (map-set participants participant-key
            (merge participant { energy-saved: energy-saved })
        )
        
        (ok energy-saved)
    )
)

(define-public (finalize-challenge (challenge-id uint))
    (let
        (
            (challenge (unwrap! (map-get? challenges challenge-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get creator challenge)) err-owner-only)
        (asserts! (>= stacks-block-height (get end-block challenge)) err-challenge-active)
        (asserts! (not (get is-finalized challenge)) err-already-exists)
        
        (map-set challenges challenge-id
            (merge challenge { is-active: false, is-finalized: true })
        )
        
        (ok true)
    )
)

(define-public (distribute-rewards (challenge-id uint) (user principal))
    (let
        (
            (challenge (unwrap! (map-get? challenges challenge-id) err-not-found))
            (participant-key { challenge-id: challenge-id, user: user })
            (participant (unwrap! (map-get? participants participant-key) err-not-participant))
            (energy-saved (get energy-saved participant))
            (baseline (get baseline-usage participant))
            (reduction-pct (calculate-reduction-percentage baseline (- baseline energy-saved)))
            (target-pct (get target-reduction-percentage challenge))
            (reward-pool (get reward-pool challenge))
            (total-participants (get total-participants challenge))
            (base-reward (if (> total-participants u0) (/ reward-pool total-participants) u0))
            (bonus-multiplier (if (>= reduction-pct target-pct) u2 u1))
            (final-reward (* base-reward bonus-multiplier))
        )
        (asserts! (get is-finalized challenge) err-challenge-active)
        (asserts! (> energy-saved u0) err-no-rewards)
        
        (map-set participants participant-key
            (merge participant { tokens-earned: final-reward })
        )
        
        (map-set user-token-balance user
            (+ (get-user-token-balance user) final-reward)
        )
        
        (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) final-reward))
        (update-user-profile user u0 energy-saved final-reward)
        (ok final-reward)
    )
)

(define-public (claim-tokens (challenge-id uint))
    (let
        (
            (participant-key { challenge-id: challenge-id, user: tx-sender })
            (participant (unwrap! (map-get? participants participant-key) err-not-participant))
            (tokens (get tokens-earned participant))
        )
        (asserts! (not (get has-claimed participant)) err-already-exists)
        (asserts! (> tokens u0) err-no-rewards)
        
        (map-set participants participant-key
            (merge participant { has-claimed: true })
        )
        
        (ok tokens)
    )
)

(define-public (update-leaderboard (challenge-id uint) (rank uint) (user principal))
    (let
        (
            (challenge (unwrap! (map-get? challenges challenge-id) err-not-found))
            (participant-key { challenge-id: challenge-id, user: user })
            (participant (unwrap! (map-get? participants participant-key) err-not-participant))
            (energy-saved (get energy-saved participant))
            (baseline (get baseline-usage participant))
            (reduction-pct (calculate-reduction-percentage baseline (- baseline energy-saved)))
        )
        (asserts! (is-eq tx-sender (get creator challenge)) err-owner-only)
        
        (map-set leaderboard { challenge-id: challenge-id, rank: rank }
            {
                user: user,
                energy-saved: energy-saved,
                reduction-percentage: reduction-pct
            }
        )
        
        (ok true)
    )
)

(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u20) err-invalid-input)
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

;; Private functions
(define-private (update-user-profile 
    (user principal)
    (challenges-joined uint)
    (energy-saved uint)
    (tokens-earned uint))
    (let
        (
            (profile (get-user-profile user))
            (new-reputation (+ (get reputation-score profile) (/ energy-saved u100)))
        )
        (map-set user-profiles user
            {
                total-challenges-joined: (+ (get total-challenges-joined profile) challenges-joined),
                total-energy-saved: (+ (get total-energy-saved profile) energy-saved),
                total-tokens-earned: (+ (get total-tokens-earned profile) tokens-earned),
                reputation-score: new-reputation,
                last-active-block: stacks-block-height
            }
        )
        true
    )
)

