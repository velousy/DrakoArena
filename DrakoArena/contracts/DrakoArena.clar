;; DrakoArena
;; A mystical realm where brave adventurers battle dragons and earn legendary STX treasures

;; ===========================================
;; MYSTICAL CONSTANTS
;; ===========================================

(define-constant guild-master tx-sender)
(define-constant err-master-only (err u100))
(define-constant err-quest-not-found (err u101))
(define-constant err-already-battled (err u102))
(define-constant err-quest-expired (err u103))
(define-constant err-insufficient-gold (err u104))
(define-constant err-quest-not-complete (err u105))
(define-constant err-invalid-quest (err u106))
(define-constant err-no-treasure-to-claim (err u107))
;; Constants for additional mystical errors
(define-constant err-invalid-dragon (err u400))
(define-constant err-invalid-strategy (err u401))
(define-constant err-invalid-duration (err u402))
(define-constant err-empty-strategy (err u403))
(define-constant err-already-resolved (err u404))
(define-constant err-battle-already-judged (err u405))
(define-constant err-invalid-tribute (err u406))
(define-constant err-insufficient-guild-treasury (err u407))

;; ===========================================
;; MYSTICAL VARIABLES
;; ===========================================

(define-data-var next-quest-id uint u1)
(define-data-var guild-tribute uint u1000000) ;; 1 STX tribute in microSTX
(define-data-var guild-treasury uint u0)

;; ===========================================
;; MYSTICAL MAPS
;; ===========================================

(define-map dragon-quests 
  { quest-id: uint }
  {
    dragon-challenge: (string-ascii 200),
    winning-strategy: (string-ascii 100),
    quest-giver: principal,
    dawn-block: uint,
    dusk-block: uint,
    treasure-pool: uint,
    brave-adventurers: uint,
    victorious-heroes: uint,
    is-complete: bool,
    is-resolved: bool
  }
)

(define-map adventurer-strategies
  { quest-id: uint, adventurer: principal }
  { 
    battle-strategy: (string-ascii 100),
    attempted-at: uint,
    is-victorious: (optional bool),
    treasure-claimed: bool
  }
)

(define-map quest-champions
  { quest-id: uint }
  { 
    heroes: (list 100 principal),
    treasure-per-hero: uint
  }
)

(define-map adventurer-legends
  { adventurer: principal }
  {
    quests-attempted: uint,
    quests-conquered: uint,
    total-treasures: uint,
    victory-streak: uint,
    legendary-streak: uint
  }
)

;; ===========================================
;; MYSTICAL READ-ONLY FUNCTIONS
;; ===========================================

(define-read-only (get-dragon-quest (quest-id uint))
  (map-get? dragon-quests { quest-id: quest-id })
)

(define-read-only (get-quest-details (quest-id uint))
  (match (get-dragon-quest quest-id)
    quest-data (some {
      dragon-challenge: (get dragon-challenge quest-data),
      quest-giver: (get quest-giver quest-data),
      dusk-block: (get dusk-block quest-data),
      treasure-pool: (get treasure-pool quest-data),
      brave-adventurers: (get brave-adventurers quest-data),
      is-complete: (get is-complete quest-data)
    })
    none
  )
)

(define-read-only (get-adventurer-strategy (quest-id uint) (adventurer principal))
  (map-get? adventurer-strategies { quest-id: quest-id, adventurer: adventurer })
)

(define-read-only (get-quest-champions (quest-id uint))
  (map-get? quest-champions { quest-id: quest-id })
)

(define-read-only (get-adventurer-legend (adventurer principal))
  (default-to 
    { quests-attempted: u0, quests-conquered: u0, total-treasures: u0, victory-streak: u0, legendary-streak: u0 }
    (map-get? adventurer-legends { adventurer: adventurer })
  )
)

(define-read-only (get-current-quest-id)
  (- (var-get next-quest-id) u1)
)

(define-read-only (get-next-quest-id)
  (var-get next-quest-id)
)

(define-read-only (get-guild-tribute)
  (var-get guild-tribute)
)

(define-read-only (get-guild-treasury)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-quest-active (quest-id uint))
  (match (get-dragon-quest quest-id)
    quest-data (and 
      (>= stacks-block-height (get dawn-block quest-data))
      (< stacks-block-height (get dusk-block quest-data))
      (not (get is-complete quest-data))
    )
    false
  )
)

(define-read-only (can-claim-treasure (quest-id uint) (adventurer principal))
  (match (get-adventurer-strategy quest-id adventurer)
    strategy-data (and
      (is-some (get is-victorious strategy-data))
      (is-eq (unwrap-panic (get is-victorious strategy-data)) true)
      (not (get treasure-claimed strategy-data))
    )
    false
  )
)

;; ===========================================
;; MYSTICAL PRIVATE FUNCTIONS
;; ===========================================

(define-private (update-adventurer-legend (adventurer principal) (conquered bool) (treasures uint))
  (let ((current-legend (get-adventurer-legend adventurer)))
    (let ((new-streak (if conquered (+ (get victory-streak current-legend) u1) u0)))
      (map-set adventurer-legends
        { adventurer: adventurer }
        {
          quests-attempted: (+ (get quests-attempted current-legend) u1),
          quests-conquered: (if conquered (+ (get quests-conquered current-legend) u1) (get quests-conquered current-legend)),
          total-treasures: (+ (get total-treasures current-legend) treasures),
          victory-streak: new-streak,
          legendary-streak: (if (> new-streak (get legendary-streak current-legend)) 
                           new-streak 
                           (get legendary-streak current-legend))
        }
      )
    )
  )
)

(define-private (determine-champions (quest-id uint))
  (match (get-dragon-quest quest-id)
    quest-data (begin
      (map-set dragon-quests
        { quest-id: quest-id }
        (merge quest-data { is-resolved: true })
      )
      true
    )
    false
  )
)

(define-private (strategy-matches (strategy1 (string-ascii 100)) (strategy2 (string-ascii 100)))
  (is-eq strategy1 strategy2)
)

;; ===========================================
;; MYSTICAL PUBLIC FUNCTIONS
;; ===========================================

(define-public (forge-dragon-quest (dragon-challenge (string-ascii 200)) (winning-strategy (string-ascii 100)) (duration-blocks uint))
  (let ((quest-id (var-get next-quest-id)))
    (asserts! (> duration-blocks u0) err-invalid-duration)
    (asserts! (> (len dragon-challenge) u0) err-invalid-dragon)
    (asserts! (> (len winning-strategy) u0) err-invalid-strategy)
    
    ;; Quest giver pays initial treasure
    (try! (stx-transfer? (var-get guild-tribute) tx-sender (as-contract tx-sender)))
    
    ;; Forge the quest
    (map-set dragon-quests
      { quest-id: quest-id }
      {
        dragon-challenge: dragon-challenge,
        winning-strategy: winning-strategy,
        quest-giver: tx-sender,
        dawn-block: stacks-block-height,
        dusk-block: (+ stacks-block-height duration-blocks),
        treasure-pool: (var-get guild-tribute),
        brave-adventurers: u0,
        victorious-heroes: u0,
        is-complete: false,
        is-resolved: false
      }
    )
    
    ;; Increment quest counter
    (var-set next-quest-id (+ quest-id u1))
    
    (ok quest-id)
  )
)

(define-public (attempt-dragon-battle (quest-id uint) (battle-strategy (string-ascii 100)))
  (let ((quest-data (unwrap! (get-dragon-quest quest-id) err-quest-not-found)))
    ;; Validate quest is active
    (asserts! (is-quest-active quest-id) err-quest-expired)
    (asserts! (is-none (get-adventurer-strategy quest-id tx-sender)) err-already-battled)
    (asserts! (> (len battle-strategy) u0) err-empty-strategy)
    
    ;; Adventurer pays tribute
    (try! (stx-transfer? (var-get guild-tribute) tx-sender (as-contract tx-sender)))
    
    ;; Update quest treasure pool and adventurer count
    (map-set dragon-quests
      { quest-id: quest-id }
      (merge quest-data { 
        treasure-pool: (+ (get treasure-pool quest-data) (var-get guild-tribute)),
        brave-adventurers: (+ (get brave-adventurers quest-data) u1)
      })
    )
    
    ;; Record adventurer's strategy
    (map-set adventurer-strategies
      { quest-id: quest-id, adventurer: tx-sender }
      { 
        battle-strategy: battle-strategy, 
        attempted-at: stacks-block-height,
        is-victorious: none,
        treasure-claimed: false
      }
    )
    
    (ok true)
  )
)

(define-public (complete-dragon-quest (quest-id uint))
  (let ((quest-data (unwrap! (get-dragon-quest quest-id) err-quest-not-found)))
    (asserts! (>= stacks-block-height (get dusk-block quest-data)) err-quest-not-complete)
    (asserts! (not (get is-complete quest-data)) err-quest-expired)
    
    ;; Mark quest as complete
    (map-set dragon-quests
      { quest-id: quest-id }
      (merge quest-data { is-complete: true })
    )
    
    ;; Determine champions
    (determine-champions quest-id)
    
    (ok true)
  )
)

(define-public (resolve-dragon-quest (quest-id uint))
  (let ((quest-data (unwrap! (get-dragon-quest quest-id) err-quest-not-found)))
    (asserts! (get is-complete quest-data) err-quest-not-complete)
    (asserts! (not (get is-resolved quest-data)) err-already-resolved)
    
    (map-set dragon-quests
      { quest-id: quest-id }
      (merge quest-data { is-resolved: true })
    )
    
    (ok true)
  )
)

(define-public (judge-battle-strategy (quest-id uint) (adventurer principal))
  (let (
    (quest-data (unwrap! (get-dragon-quest quest-id) err-quest-not-found))
    (strategy-data (unwrap! (get-adventurer-strategy quest-id adventurer) err-quest-not-found))
  )
    (asserts! (get is-complete quest-data) err-quest-not-complete)
    (asserts! (is-none (get is-victorious strategy-data)) err-battle-already-judged)
    
    ;; Judge if strategy is victorious
    (let ((is-victorious (strategy-matches (get battle-strategy strategy-data) (get winning-strategy quest-data))))
      ;; Update strategy record with victory status
      (map-set adventurer-strategies
        { quest-id: quest-id, adventurer: adventurer }
        (merge strategy-data { is-victorious: (some is-victorious) })
      )
      
      ;; Update adventurer legend
      (update-adventurer-legend adventurer is-victorious u0)
      
      (ok is-victorious)
    )
  )
)

(define-public (claim-treasure (quest-id uint))
  (let (
    (quest-data (unwrap! (get-dragon-quest quest-id) err-quest-not-found))
    (strategy-data (unwrap! (get-adventurer-strategy quest-id tx-sender) err-quest-not-found))
  )
    (asserts! (get is-resolved quest-data) err-quest-not-complete)
    (asserts! (can-claim-treasure quest-id tx-sender) err-no-treasure-to-claim)
    
    ;; Calculate treasure amount
    (let (
      (total-treasure (get treasure-pool quest-data))
      (adventurers (get brave-adventurers quest-data))
      (treasure-amount (if (> adventurers u0) (/ total-treasure u2) u0))
    )
      
      ;; Transfer treasure to hero
      (try! (as-contract (stx-transfer? treasure-amount tx-sender tx-sender)))
      
      ;; Mark treasure as claimed
      (map-set adventurer-strategies
        { quest-id: quest-id, adventurer: tx-sender }
        (merge strategy-data { treasure-claimed: true })
      )
      
      ;; Update adventurer legend with treasures
      (let ((current-legend (get-adventurer-legend tx-sender)))
        (map-set adventurer-legends
          { adventurer: tx-sender }
          (merge current-legend { 
            total-treasures: (+ (get total-treasures current-legend) treasure-amount) 
          })
        )
      )
      
      (ok treasure-amount)
    )
  )
)

;; ===========================================
;; GUILD MASTER FUNCTIONS
;; ===========================================

(define-public (set-guild-tribute (new-tribute uint))
  (begin
    (asserts! (is-eq tx-sender guild-master) err-master-only)
    (asserts! (> new-tribute u0) err-invalid-tribute)
    (var-set guild-tribute new-tribute)
    (ok true)
  )
)

(define-public (emergency-complete-quest (quest-id uint))
  (begin
    (asserts! (is-eq tx-sender guild-master) err-master-only)
    (let ((quest-data (unwrap! (get-dragon-quest quest-id) err-quest-not-found)))
      (map-set dragon-quests
        { quest-id: quest-id }
        (merge quest-data { is-complete: true, is-resolved: true })
      )
      (ok true)
    )
  )
)

(define-public (withdraw-guild-treasury (amount uint))
  (begin
    (asserts! (is-eq tx-sender guild-master) err-master-only)
    (let ((current-treasury (stx-get-balance (as-contract tx-sender))))
      (asserts! (<= amount current-treasury) err-insufficient-guild-treasury)
      (try! (as-contract (stx-transfer? amount tx-sender guild-master)))
      (ok amount)
    )
  )
)