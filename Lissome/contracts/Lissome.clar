;; BitShield - Parametric Insurance for Bitcoin Miners
;; A novel DeFi protocol providing automated insurance against hash rate drops and difficulty adjustments
;; Built for the Stacks blockchain ecosystem

;; =============================================================================
;; CONSTANTS AND ERROR CODES
;; =============================================================================

;; Contract constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant MIN_COVERAGE_AMOUNT u1000000) ;; 1 STX minimum
(define-constant MAX_COVERAGE_AMOUNT u100000000000) ;; 100,000 STX maximum
(define-constant MIN_PREMIUM_RATE u50) ;; 0.5% minimum premium
(define-constant MAX_PREMIUM_RATE u2000) ;; 20% maximum premium
(define-constant ORACLE_UPDATE_WINDOW u144) ;; ~24 hours in blocks
(define-constant MIN_POLICY_DURATION u1008) ;; ~1 week in blocks
(define-constant MAX_POLICY_DURATION u52560) ;; ~1 year in blocks
(define-constant CLAIM_PROCESSING_DELAY u144) ;; Anti-manipulation delay

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_INVALID_PREMIUM (err u102))
(define-constant ERR_INVALID_DURATION (err u103))
(define-constant ERR_POLICY_NOT_FOUND (err u104))
(define-constant ERR_POLICY_EXPIRED (err u105))
(define-constant ERR_POLICY_NOT_ACTIVE (err u106))
(define-constant ERR_INSUFFICIENT_FUNDS (err u107))
(define-constant ERR_CLAIM_ALREADY_PROCESSED (err u108))
(define-constant ERR_NO_VALID_TRIGGER (err u109))
(define-constant ERR_ORACLE_DATA_STALE (err u110))
(define-constant ERR_CLAIM_TOO_EARLY (err u111))
(define-constant ERR_INVALID_THRESHOLD (err u112))

;; =============================================================================
;; DATA STRUCTURES
;; =============================================================================

;; Policy structure
(define-map policies
    { policy-id: uint }
    {
        miner: principal,
        coverage-amount: uint,
        premium-paid: uint,
        start-block: uint,
        end-block: uint,
        hash-rate-threshold: uint,
        difficulty-drop-threshold: uint,
        status: (string-ascii 20),
        claim-submitted: bool,
        claim-processed: bool,
        payout-amount: uint
    }
)

;; Oracle data
(define-map oracle-data
    { metric: (string-ascii 20) }
    {
        value: uint,
        last-updated: uint,
        reporter: principal,
        confidence: uint
    }
)

;; Pool state
(define-map pool-state
    { pool-id: (string-ascii 20) }
    {
        total-stx: uint,
        available-stx: uint,
        locked-stx: uint,
        total-policies: uint,
        active-policies: uint,
        total-premiums-collected: uint,
        total-claims-paid: uint
    }
)

;; LP positions
(define-map lp-positions
    { provider: principal }
    {
        stx-provided: uint,
        shares: uint,
        entry-block: uint,
        rewards-earned: uint
    }
)

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

(define-data-var policy-counter uint u0)
(define-data-var oracle-operators (list 10 principal) (list))
(define-data-var paused bool false)
(define-data-var protocol-fee-rate uint u100) ;; 1% protocol fee

;; =============================================================================
;; AUTHORIZATION FUNCTIONS
;; =============================================================================

(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-oracle-operator (operator principal))
    (is-some (index-of (var-get oracle-operators) operator))
)

;; =============================================================================
;; POOL MANAGEMENT FUNCTIONS
;; =============================================================================

(define-private (get-pool-state)
    (default-to 
        { 
            total-stx: u0, 
            available-stx: u0, 
            locked-stx: u0, 
            total-policies: u0, 
            active-policies: u0,
            total-premiums-collected: u0,
            total-claims-paid: u0
        }
        (map-get? pool-state { pool-id: "main" })
    )
)

(define-private (update-pool-add-policy (coverage uint) (premium uint))
    (let (
        (current-state (get-pool-state))
    )
        (map-set pool-state 
            { pool-id: "main" }
            {
                total-stx: (+ (get total-stx current-state) premium),
                available-stx: (- (+ (get available-stx current-state) premium) coverage),
                locked-stx: (+ (get locked-stx current-state) coverage),
                total-policies: (+ (get total-policies current-state) u1),
                active-policies: (+ (get active-policies current-state) u1),
                total-premiums-collected: (+ (get total-premiums-collected current-state) premium),
                total-claims-paid: (get total-claims-paid current-state)
            }
        )
    )
)

(define-private (update-pool-process-claim (payout uint))
    (let (
        (current-state (get-pool-state))
    )
        (map-set pool-state 
            { pool-id: "main" }
            (merge current-state {
                available-stx: (- (get available-stx current-state) payout),
                locked-stx: (- (get locked-stx current-state) payout),
                active-policies: (- (get active-policies current-state) u1),
                total-claims-paid: (+ (get total-claims-paid current-state) payout)
            })
        )
    )
)

(define-private (update-pool-liquidity (amount uint) (is-addition bool))
    (let (
        (current-state (get-pool-state))
    )
        (map-set pool-state 
            { pool-id: "main" }
            (merge current-state {
                total-stx: (if is-addition 
                    (+ (get total-stx current-state) amount)
                    (- (get total-stx current-state) amount)
                ),
                available-stx: (if is-addition 
                    (+ (get available-stx current-state) amount)
                    (- (get available-stx current-state) amount)
                )
            })
        )
    )
)

;; =============================================================================
;; ORACLE FUNCTIONS
;; =============================================================================

(define-private (get-oracle-value (metric (string-ascii 20)))
    (match (map-get? oracle-data { metric: metric })
        data
        (if (< (- stacks-block-height (get last-updated data)) ORACLE_UPDATE_WINDOW)
            (get value data)
            u0
        )
        u0
    )
)

(define-public (update-oracle (metric (string-ascii 20)) (value uint) (confidence uint))
    (begin
        (asserts! (is-oracle-operator tx-sender) ERR_UNAUTHORIZED)
        (asserts! (<= confidence u100) ERR_INVALID_AMOUNT)
        
        (map-set oracle-data
            { metric: metric }
            {
                value: value,
                last-updated: stacks-block-height,
                reporter: tx-sender,
                confidence: confidence
            }
        )
        
        (print {
            event: "oracle-updated",
            metric: metric,
            value: value,
            reporter: tx-sender
        })
        
        (ok true)
    )
)

(define-public (add-oracle-operator (operator principal))
    (let (
        (current-operators (var-get oracle-operators))
    )
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (asserts! (not (is-oracle-operator operator)) ERR_UNAUTHORIZED)
        (asserts! (< (len current-operators) u10) ERR_INVALID_AMOUNT)
        
        (var-set oracle-operators (unwrap! (as-max-len? (append current-operators operator) u10) ERR_INVALID_AMOUNT))
        (ok true)
    )
)

;; =============================================================================
;; PREMIUM CALCULATION
;; =============================================================================

(define-private (calculate-premium 
    (coverage uint) 
    (duration uint) 
    (hash-rate-threshold uint) 
    (difficulty-threshold uint)
)
    (let (
        (base-rate u500) ;; 5% base rate
        (duration-weeks (/ duration u1008))
        (risk-multiplier (calculate-risk-multiplier hash-rate-threshold difficulty-threshold))
        (premium-rate (+ base-rate (* risk-multiplier u50)))
        (final-rate (if (> premium-rate MAX_PREMIUM_RATE) MAX_PREMIUM_RATE premium-rate))
    )
        (/ (* coverage final-rate duration-weeks) u10000)
    )
)

(define-private (calculate-risk-multiplier (hash-rate-threshold uint) (difficulty-threshold uint))
    (let (
        (current-hash-rate (get-oracle-value "hash-rate"))
        (hash-rate-risk (if (and (> current-hash-rate u0) (> hash-rate-threshold (* current-hash-rate u9 u10))) u200 u100))
        (difficulty-risk (if (> difficulty-threshold u3000) u150 u100)) ;; 30%+ drop is high risk
    )
        (/ (+ hash-rate-risk difficulty-risk) u200)
    )
)

;; =============================================================================
;; POLICY MANAGEMENT
;; =============================================================================

(define-public (create-policy 
    (coverage-amount uint)
    (duration uint)
    (hash-rate-threshold uint)
    (difficulty-drop-threshold uint)
)
    (let (
        (policy-id (+ (var-get policy-counter) u1))
        (premium (calculate-premium coverage-amount duration hash-rate-threshold difficulty-drop-threshold))
        (end-block (+ stacks-block-height duration))
        (current-pool (get-pool-state))
    )
        ;; Validations
        (asserts! (not (var-get paused)) ERR_UNAUTHORIZED)
        (asserts! (and (>= coverage-amount MIN_COVERAGE_AMOUNT) 
                      (<= coverage-amount MAX_COVERAGE_AMOUNT)) ERR_INVALID_AMOUNT)
        (asserts! (and (>= duration MIN_POLICY_DURATION) 
                      (<= duration MAX_POLICY_DURATION)) ERR_INVALID_DURATION)
        (asserts! (and (> hash-rate-threshold u0) 
                      (> difficulty-drop-threshold u0)) ERR_INVALID_THRESHOLD)
        (asserts! (>= (get available-stx current-pool) coverage-amount) ERR_INSUFFICIENT_FUNDS)
        
        ;; Transfer premium
        (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
        
        ;; Create policy
        (map-set policies 
            { policy-id: policy-id }
            {
                miner: tx-sender,
                coverage-amount: coverage-amount,
                premium-paid: premium,
                start-block: stacks-block-height,
                end-block: end-block,
                hash-rate-threshold: hash-rate-threshold,
                difficulty-drop-threshold: difficulty-drop-threshold,
                status: "active",
                claim-submitted: false,
                claim-processed: false,
                payout-amount: u0
            }
        )
        
        ;; Update state
        (var-set policy-counter policy-id)
        (update-pool-add-policy coverage-amount premium)
        
        (print {
            event: "policy-created",
            policy-id: policy-id,
            miner: tx-sender,
            coverage-amount: coverage-amount,
            premium: premium
        })
        
        (ok policy-id)
    )
)

(define-public (submit-claim (policy-id uint))
    (let (
        (policy (unwrap! (map-get? policies { policy-id: policy-id }) ERR_POLICY_NOT_FOUND))
        (current-hash-rate (get-oracle-value "hash-rate"))
        (current-difficulty (get-oracle-value "difficulty"))
    )
        ;; Validations
        (asserts! (is-eq tx-sender (get miner policy)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status policy) "active") ERR_POLICY_NOT_ACTIVE)
        (asserts! (< stacks-block-height (get end-block policy)) ERR_POLICY_EXPIRED)
        (asserts! (not (get claim-submitted policy)) ERR_CLAIM_ALREADY_PROCESSED)
        
        ;; Check triggers
        (let (
            (hash-rate-trigger (< current-hash-rate (get hash-rate-threshold policy)))
            (difficulty-trigger (check-difficulty-drop policy current-difficulty))
        )
            (asserts! (or hash-rate-trigger difficulty-trigger) ERR_NO_VALID_TRIGGER)
            
            ;; Update policy
            (map-set policies 
                { policy-id: policy-id }
                (merge policy { 
                    status: "claim-submitted", 
                    claim-submitted: true 
                })
            )
            
            (print {
                event: "claim-submitted",
                policy-id: policy-id,
                miner: tx-sender,
                trigger-type: (if hash-rate-trigger "hash-rate" "difficulty")
            })
            
            (ok true)
        )
    )
)

(define-public (process-claim (policy-id uint))
    (let (
        (policy (unwrap! (map-get? policies { policy-id: policy-id }) ERR_POLICY_NOT_FOUND))
        (current-pool (get-pool-state))
    )
        ;; Validations
        (asserts! (>= stacks-block-height (+ (get start-block policy) CLAIM_PROCESSING_DELAY)) ERR_CLAIM_TOO_EARLY)
        (asserts! (is-eq (get status policy) "claim-submitted") ERR_POLICY_NOT_ACTIVE)
        (asserts! (not (get claim-processed policy)) ERR_CLAIM_ALREADY_PROCESSED)
        
        (let (
            (payout (get coverage-amount policy))
            (protocol-fee (/ (* payout (var-get protocol-fee-rate)) u10000))
            (net-payout (- payout protocol-fee))
        )
            (asserts! (>= (get available-stx current-pool) payout) ERR_INSUFFICIENT_FUNDS)
            
            ;; Transfer funds
            (try! (as-contract (stx-transfer? net-payout tx-sender (get miner policy))))
            (try! (as-contract (stx-transfer? protocol-fee tx-sender CONTRACT_OWNER)))
            
            ;; Update policy
            (map-set policies 
                { policy-id: policy-id }
                (merge policy {
                    status: "claim-processed",
                    claim-processed: true,
                    payout-amount: net-payout
                })
            )
            
            ;; Update pool
            (update-pool-process-claim payout)
            
            (print {
                event: "claim-processed",
                policy-id: policy-id,
                payout: net-payout,
                protocol-fee: protocol-fee
            })
            
            (ok net-payout)
        )
    )
)

;; =============================================================================
;; HELPER FUNCTIONS
;; =============================================================================

(define-private (check-difficulty-drop (policy {miner: principal, coverage-amount: uint, premium-paid: uint, start-block: uint, end-block: uint, hash-rate-threshold: uint, difficulty-drop-threshold: uint, status: (string-ascii 20), claim-submitted: bool, claim-processed: bool, payout-amount: uint}) (current-difficulty uint))
    (let (
        (threshold (get difficulty-drop-threshold policy))
        (start-difficulty (get-oracle-value "difficulty")) ;; Simplified
        (drop-percentage (if (> start-difficulty u0)
            (/ (* (- start-difficulty current-difficulty) u10000) start-difficulty)
            u0
        ))
    )
        (>= drop-percentage threshold)
    )
)

;; =============================================================================
;; LIQUIDITY POOL FUNCTIONS
;; =============================================================================

(define-public (add-liquidity (amount uint))
    (let (
        (current-position (map-get? lp-positions { provider: tx-sender }))
        (shares (calculate-lp-shares amount))
    )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (not (var-get paused)) ERR_UNAUTHORIZED)
        
        ;; Transfer STX
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update position
        (match current-position
            existing-position
            (map-set lp-positions
                { provider: tx-sender }
                (merge existing-position {
                    stx-provided: (+ (get stx-provided existing-position) amount),
                    shares: (+ (get shares existing-position) shares)
                })
            )
            (map-set lp-positions
                { provider: tx-sender }
                {
                    stx-provided: amount,
                    shares: shares,
                    entry-block: stacks-block-height,
                    rewards-earned: u0
                }
            )
        )
        
        ;; Update pool
        (update-pool-liquidity amount true)
        
        (print {
            event: "liquidity-added",
            provider: tx-sender,
            amount: amount,
            shares: shares
        })
        
        (ok shares)
    )
)

(define-public (remove-liquidity (shares uint))
    (let (
        (position (unwrap! (map-get? lp-positions { provider: tx-sender }) ERR_UNAUTHORIZED))
        (withdrawal-amount (calculate-withdrawal-amount shares))
        (current-pool (get-pool-state))
    )
        (asserts! (<= shares (get shares position)) ERR_INVALID_AMOUNT)
        (asserts! (>= (get available-stx current-pool) withdrawal-amount) ERR_INSUFFICIENT_FUNDS)
        
        ;; Transfer STX
        (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
        
        ;; Update position
        (if (is-eq shares (get shares position))
            (map-delete lp-positions { provider: tx-sender })
            (map-set lp-positions
                { provider: tx-sender }
                (merge position {
                    stx-provided: (- (get stx-provided position) withdrawal-amount),
                    shares: (- (get shares position) shares)
                })
            )
        )
        
        ;; Update pool
        (update-pool-liquidity withdrawal-amount false)
        
        (ok withdrawal-amount)
    )
)

(define-private (calculate-lp-shares (amount uint))
    (let (
        (total-pool (get total-stx (get-pool-state)))
    )
        (if (is-eq total-pool u0)
            amount
            (/ (* amount u1000000) total-pool) ;; Simplified share calculation
        )
    )
)

(define-private (calculate-withdrawal-amount (shares uint))
    (let (
        (total-pool (get available-stx (get-pool-state)))
        (total-shares u1000000) ;; Simplified
    )
        (if (> total-shares u0)
            (/ (* shares total-pool) total-shares)
            u0
        )
    )
)

;; =============================================================================
;; ADMINISTRATIVE FUNCTIONS
;; =============================================================================

(define-public (set-paused (pause bool))
    (begin
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (var-set paused pause)
        (print { event: "contract-paused", paused: pause })
        (ok true)
    )
)

(define-public (set-protocol-fee (fee-rate uint))
    (begin
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (asserts! (<= fee-rate u1000) ERR_INVALID_AMOUNT)
        (var-set protocol-fee-rate fee-rate)
        (ok true)
    )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

(define-read-only (get-policy (policy-id uint))
    (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-oracle-data (metric (string-ascii 20)))
    (map-get? oracle-data { metric: metric })
)

(define-read-only (get-pool-stats)
    (map-get? pool-state { pool-id: "main" })
)

(define-read-only (get-lp-position (provider principal))
    (map-get? lp-positions { provider: provider })
)

(define-read-only (is-authorized-oracle (address principal))
    (is-oracle-operator address)
)

(define-read-only (get-contract-status)
    {
        paused: (var-get paused),
        total-policies: (var-get policy-counter),
        protocol-fee-rate: (var-get protocol-fee-rate),
        oracle-operators: (var-get oracle-operators)
    }
)

;; =============================================================================
;; INITIALIZATION
;; =============================================================================

;; Initialize pool state
(map-set pool-state 
    { pool-id: "main" }
    {
        total-stx: u0,
        available-stx: u0,
        locked-stx: u0,
        total-policies: u0,
        active-policies: u0,
        total-premiums-collected: u0,
        total-claims-paid: u0
    }
)

;; Initialize oracle data
(map-set oracle-data 
    { metric: "hash-rate" }
    {
        value: u400000,
        last-updated: stacks-block-height,
        reporter: CONTRACT_OWNER,
        confidence: u95
    }
)

(map-set oracle-data 
    { metric: "difficulty" }
    {
        value: u50000000000000,
        last-updated: stacks-block-height,
        reporter: CONTRACT_OWNER,
        confidence: u95
    }
)