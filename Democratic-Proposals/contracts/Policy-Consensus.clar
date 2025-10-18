;; Democratic Policy Governance Platform Smart Contract
;; A decentralized system for creating, voting on, and simulating the impact of policy proposals
;; Features stake-based voting, reputation tracking, and multi-dimensional impact analysis

;; Core configuration constants
(define-constant contract-owner tx-sender)
(define-constant minimum-proposal-stake u1000000)

;; Error codes for contract operations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-DUPLICATE-VOTE (err u102))
(define-constant ERR-VOTING-PERIOD-ENDED (err u103))
(define-constant ERR-INSUFFICIENT-STAKE (err u104))
(define-constant ERR-SIMULATION-NOT-FOUND (err u105))
(define-constant ERR-INVALID-INPUT (err u106))
(define-constant ERR-INVALID-CATEGORY (err u107))
(define-constant ERR-IMPACT-SCORE-OUT-OF-BOUNDS (err u108))

;; Proposal lifecycle status codes
(define-constant status-active u1)
(define-constant status-approved u2)
(define-constant status-declined u3)
(define-constant status-implemented u4)

;; Impact score validation boundaries
(define-constant min-impact-score -1000)
(define-constant max-impact-score 1000)

;; Global state trackers
(define-data-var next-proposal-id uint u0)
(define-data-var next-simulation-id uint u0)
(define-data-var governance-token-address principal tx-sender)
(define-data-var is-contract-active bool true)

;; Primary data structure for policy proposals
(define-map proposal-registry 
  uint 
  {
    proposal-creator: principal,
    proposal-title: (string-ascii 100),
    proposal-description: (string-ascii 500),
    policy-category: (string-ascii 50),
    voting-period-start: uint,
    voting-period-end: uint,
    affirmative-vote-count: uint,
    negative-vote-count: uint,
    current-status: uint,
    implementation-block-height: (optional uint),
    creator-stake-amount: uint
  }
)

;; Individual vote records for each voter per proposal
(define-map vote-ledger 
  {proposal-id: uint, voter-address: principal} 
  {vote-decision: bool, voter-power: uint, vote-timestamp: uint}
)

;; Impact simulation results for policy analysis
(define-map simulation-registry 
  uint 
  {
    associated-proposal-id: uint,
    simulation-creator: principal,
    simulation-parameters: (string-ascii 200),
    simulation-results: (string-ascii 300),
    economic-impact-score: int,
    social-impact-score: int,
    environmental-impact-score: int,
    creation-timestamp: uint
  }
)

;; Participant reputation and voting history tracking
(define-map participant-profiles 
  principal 
  {
    reputation-score: uint,
    total-votes-cast: uint,
    accurate-predictions: uint,
    staked-balance: uint
  }
)

;; Category-specific voting weight multipliers
(define-map category-weight-multipliers 
  (string-ascii 50) 
  uint
)

;; Whitelist of approved policy categories
(define-map approved-categories 
  (string-ascii 50) 
  bool
)

;; Query proposal information by ID
(define-read-only (get-proposal-details (proposal-id uint))
  (map-get? proposal-registry proposal-id)
)

;; Query specific vote record
(define-read-only (get-vote-record (proposal-id uint) (voter-address principal))
  (map-get? vote-ledger {proposal-id: proposal-id, voter-address: voter-address})
)

;; Query simulation data by ID
(define-read-only (get-simulation-details (simulation-id uint))
  (map-get? simulation-registry simulation-id)
)

;; Query participant reputation and stats
(define-read-only (get-participant-profile (participant-address principal))
  (map-get? participant-profiles participant-address)
)

;; Get current proposal counter value
(define-read-only (get-total-proposals)
  (var-get next-proposal-id)
)

;; Get current simulation counter value
(define-read-only (get-total-simulations)
  (var-get next-simulation-id)
)

;; Verify if voting period is currently active for a proposal
(define-read-only (is-voting-period-active (proposal-id uint))
  (match (map-get? proposal-registry proposal-id)
    proposal-info 
    (let ((current-block-height block-height))
      (and 
        (>= current-block-height (get voting-period-start proposal-info))
        (<= current-block-height (get voting-period-end proposal-info))
        (is-eq (get current-status proposal-info) status-active)
      )
    )
    false
  )
)

;; Calculate voting power based on stake and reputation multiplier
(define-read-only (compute-voting-power (participant-address principal) (stake-amount uint))
  (match (map-get? participant-profiles participant-address)
    participant-data
    (let ((reputation-multiplier (get reputation-score participant-data)))
      (+ stake-amount (* reputation-multiplier u100))
    )
    stake-amount
  )
)

;; Validate if category exists in approved list
(define-read-only (is-category-approved (category (string-ascii 50)))
  (default-to false (map-get? approved-categories category))
)

;; Validate impact score within acceptable range
(define-read-only (is-impact-score-valid (impact-score int))
  (and (>= impact-score min-impact-score) (<= impact-score max-impact-score))
)

;; Check if contract operations are currently paused
(define-read-only (get-contract-status)
  (var-get is-contract-active)
)

;; Initialize default policy categories and their weights
(define-public (initialize-default-categories)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set category-weight-multipliers "economic" u100)
    (map-set category-weight-multipliers "social" u80)
    (map-set category-weight-multipliers "environmental" u90)
    (map-set category-weight-multipliers "governance" u110)
    (map-set category-weight-multipliers "infrastructure" u95)
    
    (map-set approved-categories "economic" true)
    (map-set approved-categories "social" true)
    (map-set approved-categories "environmental" true)
    (map-set approved-categories "governance" true)
    (map-set approved-categories "infrastructure" true)
    
    (ok true)
  )
)

;; Add new policy category with custom weight
(define-public (register-new-category (category-name (string-ascii 50)) (weight-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> (len category-name) u0) ERR-INVALID-INPUT)
    (asserts! (> weight-multiplier u0) ERR-INVALID-INPUT)
    
    (map-set approved-categories category-name true)
    (map-set category-weight-multipliers category-name weight-multiplier)
    (ok true)
  )
)

;; Create new policy proposal with stake requirement
(define-public (submit-proposal 
    (proposal-title (string-ascii 100))
    (proposal-description (string-ascii 500))
    (category-name (string-ascii 50))
    (voting-duration-blocks uint)
    (stake-amount uint)
  )
  (let (
    (new-proposal-id (+ (var-get next-proposal-id) u1))
    (voting-start-block (+ block-height u10))
    (voting-end-block (+ voting-start-block voting-duration-blocks))
  )
    (asserts! (>= stake-amount minimum-proposal-stake) ERR-INSUFFICIENT-STAKE)
    (asserts! (> voting-duration-blocks u0) ERR-INVALID-INPUT)
    (asserts! (> (len proposal-title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len proposal-description) u0) ERR-INVALID-INPUT)
    (asserts! (is-category-approved category-name) ERR-INVALID-CATEGORY)
    
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    
    (map-set proposal-registry new-proposal-id {
      proposal-creator: tx-sender,
      proposal-title: proposal-title,
      proposal-description: proposal-description,
      policy-category: category-name,
      voting-period-start: voting-start-block,
      voting-period-end: voting-end-block,
      affirmative-vote-count: u0,
      negative-vote-count: u0,
      current-status: status-active,
      implementation-block-height: none,
      creator-stake-amount: stake-amount
    })
    
    (var-set next-proposal-id new-proposal-id)
    (register-or-update-participant tx-sender u0 u0)
    
    (ok new-proposal-id)
  )
)

;; Cast vote on active proposal with stake
(define-public (cast-vote 
    (proposal-id uint) 
    (vote-decision bool) 
    (stake-amount uint)
  )
  (let (
    (proposal-info (unwrap! (map-get? proposal-registry proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (calculated-voting-power (compute-voting-power tx-sender stake-amount))
  )
    (asserts! (is-voting-period-active proposal-id) ERR-VOTING-PERIOD-ENDED)
    (asserts! (is-none (map-get? vote-ledger {proposal-id: proposal-id, voter-address: tx-sender})) ERR-DUPLICATE-VOTE)
    (asserts! (> stake-amount u0) ERR-INVALID-INPUT)
    
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    
    (map-set vote-ledger {proposal-id: proposal-id, voter-address: tx-sender} {
      vote-decision: vote-decision,
      voter-power: calculated-voting-power,
      vote-timestamp: block-height
    })
    
    (if vote-decision
      (map-set proposal-registry proposal-id 
        (merge proposal-info {affirmative-vote-count: (+ (get affirmative-vote-count proposal-info) calculated-voting-power)})
      )
      (map-set proposal-registry proposal-id 
        (merge proposal-info {negative-vote-count: (+ (get negative-vote-count proposal-info) calculated-voting-power)})
      )
    )
    
    (register-or-update-participant tx-sender u1 u0)
    
    (ok true)
  )
)

;; Close voting and determine proposal outcome
(define-public (conclude-voting (proposal-id uint))
  (let (
    (proposal-info (unwrap! (map-get? proposal-registry proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (total-affirmative (get affirmative-vote-count proposal-info))
    (total-negative (get negative-vote-count proposal-info))
  )
    (asserts! (> block-height (get voting-period-end proposal-info)) ERR-VOTING-PERIOD-ENDED)
    (asserts! (is-eq (get current-status proposal-info) status-active) ERR-UNAUTHORIZED-ACCESS)
    
    (let ((final-status (if (> total-affirmative total-negative) status-approved status-declined)))
      (map-set proposal-registry proposal-id 
        (merge proposal-info {current-status: final-status})
      )
      
      (if (is-eq final-status status-approved)
        (try! (as-contract (stx-transfer? (get creator-stake-amount proposal-info) 
                                        tx-sender 
                                        (get proposal-creator proposal-info))))
        true
      )
      
      (ok final-status)
    )
  )
)

;; Create impact simulation for proposal analysis
(define-public (create-impact-simulation
    (proposal-id uint)
    (simulation-parameters (string-ascii 200))
    (simulation-results (string-ascii 300))
    (economic-impact int)
    (social-impact int)
    (environmental-impact int)
  )
  (let ((new-simulation-id (+ (var-get next-simulation-id) u1)))
    (asserts! (is-some (map-get? proposal-registry proposal-id)) ERR-PROPOSAL-NOT-FOUND)
    (asserts! (> (len simulation-parameters) u0) ERR-INVALID-INPUT)
    (asserts! (> (len simulation-results) u0) ERR-INVALID-INPUT)
    (asserts! (is-impact-score-valid economic-impact) ERR-IMPACT-SCORE-OUT-OF-BOUNDS)
    (asserts! (is-impact-score-valid social-impact) ERR-IMPACT-SCORE-OUT-OF-BOUNDS)
    (asserts! (is-impact-score-valid environmental-impact) ERR-IMPACT-SCORE-OUT-OF-BOUNDS)
    
    (map-set simulation-registry new-simulation-id {
      associated-proposal-id: proposal-id,
      simulation-creator: tx-sender,
      simulation-parameters: simulation-parameters,
      simulation-results: simulation-results,
      economic-impact-score: economic-impact,
      social-impact-score: social-impact,
      environmental-impact-score: environmental-impact,
      creation-timestamp: block-height
    })
    
    (var-set next-simulation-id new-simulation-id)
    (register-or-update-participant tx-sender u0 u0)
    
    (ok new-simulation-id)
  )
)

;; Execute approved policy proposal
(define-public (implement-proposal (proposal-id uint))
  (let ((proposal-info (unwrap! (map-get? proposal-registry proposal-id) ERR-PROPOSAL-NOT-FOUND)))
    (asserts! (is-eq (get current-status proposal-info) status-approved) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set proposal-registry proposal-id 
      (merge proposal-info {
        current-status: status-implemented,
        implementation-block-height: (some block-height)
      })
    )
    
    (ok true)
  )
)

;; Update participant reputation based on prediction accuracy
(define-public (adjust-reputation 
    (participant-address principal) 
    (was-prediction-accurate bool)
  )
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-eq tx-sender participant-address)) ERR-UNAUTHORIZED-ACCESS)
    
    (match (map-get? participant-profiles participant-address)
      participant-data
      (let ((updated-accurate-count (if was-prediction-accurate 
                           (+ (get accurate-predictions participant-data) u1)
                           (get accurate-predictions participant-data))))
        (map-set participant-profiles participant-address
          (merge participant-data {
            reputation-score: (calculate-reputation-score 
                          (get total-votes-cast participant-data) 
                          updated-accurate-count),
            accurate-predictions: updated-accurate-count
          })
        )
      )
      false
    )
    (ok true)
  )
)

;; Helper function to register or update participant data
(define-private (register-or-update-participant 
    (participant-address principal) 
    (vote-increment uint) 
    (accuracy-increment uint)
  )
  (match (map-get? participant-profiles participant-address)
    existing-profile
    (map-set participant-profiles participant-address {
      reputation-score: (get reputation-score existing-profile),
      total-votes-cast: (+ (get total-votes-cast existing-profile) vote-increment),
      accurate-predictions: (+ (get accurate-predictions existing-profile) accuracy-increment),
      staked-balance: (get staked-balance existing-profile)
    })
    (map-set participant-profiles participant-address {
      reputation-score: u100,
      total-votes-cast: vote-increment,
      accurate-predictions: accuracy-increment,
      staked-balance: u0
    })
  )
)

;; Calculate reputation score based on voting accuracy percentage
(define-private (calculate-reputation-score (total-votes uint) (accurate-votes uint))
  (if (is-eq total-votes u0)
    u100
    (let ((accuracy-percentage (/ (* accurate-votes u100) total-votes)))
      (+ u50 accuracy-percentage)
    )
  )
)

;; Retrieve comprehensive proposal statistics
(define-read-only (get-proposal-statistics (proposal-id uint))
  (match (map-get? proposal-registry proposal-id)
    proposal-info
    (let (
      (combined-votes (+ (get affirmative-vote-count proposal-info) (get negative-vote-count proposal-info)))
      (approval-percentage (if (> combined-votes u0)
                        (/ (* (get affirmative-vote-count proposal-info) u100) combined-votes)
                        u0))
    )
      (ok {
        total-votes: combined-votes,
        yes-percentage: approval-percentage,
        status: (get current-status proposal-info),
        category: (get policy-category proposal-info)
      })
    )
    ERR-PROPOSAL-NOT-FOUND
  )
)

;; Emergency pause toggle for contract operations
(define-public (toggle-contract-operations)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set is-contract-active (not (var-get is-contract-active)))
    (ok (var-get is-contract-active))
  )
)