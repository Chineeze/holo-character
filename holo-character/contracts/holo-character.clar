;; HoloCharacter Cross-Dimensional Gaming Identity NFT Smart Contract
;; Dynamic character evolution through quantum trait DNA and experience tokenization

;; Error constants
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_INPUT (err u102))
(define-constant ERR_INSUFFICIENT_BALANCE (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_EXPIRED (err u105))
(define-constant ERR_INVALID_PERCENTAGE (err u106))
(define-constant ERR_INVALID_DIMENSION (err u107))
(define-constant ERR_SOUL_DEPTH_TOO_LOW (err u108))
(define-constant ERR_NEURAL_PATHWAY_ACTIVE (err u109))
(define-constant ERR_MEMORY_VAULT_LOCKED (err u110))
(define-constant ERR_INVALID_QUANTUM_SIGNATURE (err u111))

;; Contract owner and admin
(define-constant CONTRACT_OWNER tx-sender)
(define-data-var dimensional-bridge-fee uint u250) ;; 2.5% in basis points

;; Data structures
(define-map holo-character-nfts
    { character-id: uint }
    {
        soul-keeper: principal,
        character-name: (string-ascii 100),
        genesis-timestamp: uint,
        quantum-essence-supply: uint,
        trait-category: (string-ascii 20), ;; warrior, mage, diplomat, architect
        dimensional-metadata-uri: (string-ascii 200),
        council-verified: bool,
        soul-active: bool
    }
)

(define-map experience-contributor-shares
    { character-id: uint, contributor: principal }
    {
        experience-percentage: uint, ;; basis points (10000 = 100%)
        gaming-role: (string-ascii 50),
        neural-pathway-weight: uint,
        last-experience-harvest: uint
    }
)

(define-map dimensional-bridge-contracts
    { bridge-id: uint }
    {
        character-id: uint,
        destination-keeper: principal,
        origin-keeper: principal,
        bridge-start-time: uint,
        bridge-end-time: uint,
        dimension-code: (string-ascii 10),
        transit-fee: uint,
        experience-type: (string-ascii 50),
        bridge-active: bool,
        cross-dimensional-xp: uint
    }
)

(define-map soul-keeper-reputation
    { soul-keeper: principal }
    {
        soul-depth-score: uint, ;; 0-1000 scale
        inter-dimensional-bonds: uint,
        legendary-quests: uint,
        neural-conflicts: uint,
        last-soul-evolution: uint
    }
)

(define-map experience-pools
    { character-id: uint }
    {
        total-experience-earned: uint,
        distributed-experience: uint,
        pending-experience: uint,
        last-experience-distribution: uint,
        quantum-streaming-rate: uint
    }
)

(define-map memory-vault-accounts
    { vault-id: uint }
    {
        quest-id: uint,
        total-holo-tokens: uint,
        released-holo-tokens: uint,
        soul-keepers: (list 10 principal),
        memory-milestone-count: uint,
        current-memory-milestone: uint,
        vault-locked: bool
    }
)

(define-map quantum-trait-fingerprints
    { trait-dna-hash: (buff 32) }
    {
        character-id: uint,
        council-verified: bool,
        cross-game-usage-count: uint,
        last-dimensional-detection: uint
    }
)

(define-map neural-pathway-disputes
    { neural-dispute-id: uint }
    {
        character-id: uint,
        accuser: principal,
        accused: principal,
        pathway-conflict-type: (string-ascii 50),
        neural-status: (string-ascii 20),
        council-resolution: (optional (string-ascii 500)),
        neural-conflict-started: uint,
        pathway-resolved-at: (optional uint)
    }
)

;; Data variables
(define-data-var next-character-id uint u1)
(define-data-var next-bridge-id uint u1)
(define-data-var next-vault-id uint u1)
(define-data-var next-neural-dispute-id uint u1)
(define-data-var min-soul-depth-score uint u100)
(define-data-var council-oracle-address (optional principal) none)
(define-data-var total-dimensional-bridge-revenue uint u0)

;; Private helper functions
(define-private (init-soul-keeper-reputation (soul-keeper principal))
    (map-set soul-keeper-reputation
        { soul-keeper: soul-keeper }
        {
            soul-depth-score: u500,
            inter-dimensional-bonds: u0,
            legendary-quests: u0,
            neural-conflicts: u0,
            last-soul-evolution: block-height
        }
    )
)

(define-private (validate-experience-percentage (percentage uint))
    (and (> percentage u0) (<= percentage u10000))
)

(define-private (calculate-neural-pathway-weight (base-percentage uint) (social-bonding-score uint) (cross-game-frequency uint))
    (let ((weight-multiplier (+ u10000 (* social-bonding-score u100) (* cross-game-frequency u50))))
        (/ (* base-percentage weight-multiplier) u10000)
    )
)

(define-private (is-soul-keeper-authorized (character-id uint) (soul-keeper principal))
    (match (map-get? holo-character-nfts { character-id: character-id })
        character-data (is-eq (get soul-keeper character-data) soul-keeper)
        false
    )
)

(define-private (update-soul-keeper-reputation (soul-keeper principal) (reputation-change int) (quest-type (string-ascii 20)))
    (match (map-get? soul-keeper-reputation { soul-keeper: soul-keeper })
        rep-data (begin
            (let ((new-score (if (< reputation-change 0)
                                (if (> (get soul-depth-score rep-data) (to-uint (- 0 reputation-change)))
                                    (- (get soul-depth-score rep-data) (to-uint (- 0 reputation-change)))
                                    u0)
                                (+ (get soul-depth-score rep-data) (to-uint reputation-change)))))
                (map-set soul-keeper-reputation
                    { soul-keeper: soul-keeper }
                    (merge rep-data {
                        soul-depth-score: (if (> new-score u1000) u1000 new-score),
                        legendary-quests: (if (is-eq quest-type "legendary") 
                                            (+ (get legendary-quests rep-data) u1) 
                                            (get legendary-quests rep-data)),
                        last-soul-evolution: block-height
                    })
                )
                true
            ))
        (init-soul-keeper-reputation soul-keeper)
    )
)

;; Owner/Admin functions
(define-public (set-dimensional-bridge-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (<= new-fee u1000) ERR_INVALID_INPUT)
        (var-set dimensional-bridge-fee new-fee)
        (ok true)
    )
)

(define-public (set-council-oracle-address (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (var-set council-oracle-address (some oracle))
        (ok true)
    )
)

(define-public (verify-holo-character (character-id uint) (verified bool))
    (begin
        (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-eq (some tx-sender) (var-get council-oracle-address))) ERR_NOT_AUTHORIZED)
        (match (map-get? holo-character-nfts { character-id: character-id })
            character-data (begin
                (map-set holo-character-nfts
                    { character-id: character-id }
                    (merge character-data { council-verified: verified })
                )
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Core NFT functions
(define-public (mint-holo-character-nft 
    (character-name (string-ascii 100))
    (quantum-essence-supply uint)
    (trait-category (string-ascii 20))
    (dimensional-metadata-uri (string-ascii 200))
)
    (let ((character-id (var-get next-character-id)))
        (asserts! (> (len character-name) u0) ERR_INVALID_INPUT)
        (asserts! (> quantum-essence-supply u0) ERR_INVALID_INPUT)
        (asserts! (>= (get-soul-keeper-depth-score tx-sender) (var-get min-soul-depth-score)) ERR_SOUL_DEPTH_TOO_LOW)
        
        ;; Initialize soul keeper reputation if not exists
        (if (is-none (map-get? soul-keeper-reputation { soul-keeper: tx-sender }))
            (init-soul-keeper-reputation tx-sender)
            true
        )
        
        ;; Mint the HoloCharacter NFT
        (map-set holo-character-nfts
            { character-id: character-id }
            {
                soul-keeper: tx-sender,
                character-name: character-name,
                genesis-timestamp: block-height,
                quantum-essence-supply: quantum-essence-supply,
                trait-category: trait-category,
                dimensional-metadata-uri: dimensional-metadata-uri,
                council-verified: false,
                soul-active: true
            }
        )
        
        ;; Initialize experience pool
        (map-set experience-pools
            { character-id: character-id }
            {
                total-experience-earned: u0,
                distributed-experience: u0,
                pending-experience: u0,
                last-experience-distribution: block-height,
                quantum-streaming-rate: u100
            }
        )
        
        (var-set next-character-id (+ character-id u1))
        (ok character-id)
    )
)

(define-public (transfer-soul-keeper (character-id uint) (new-soul-keeper principal))
    (let ((character-data (unwrap! (map-get? holo-character-nfts { character-id: character-id }) ERR_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get soul-keeper character-data)) ERR_NOT_AUTHORIZED)
        (asserts! (>= (get-soul-keeper-depth-score new-soul-keeper) (var-get min-soul-depth-score)) ERR_SOUL_DEPTH_TOO_LOW)
        
        ;; Initialize new soul keeper reputation if not exists
        (if (is-none (map-get? soul-keeper-reputation { soul-keeper: new-soul-keeper }))
            (init-soul-keeper-reputation new-soul-keeper)
            true
        )
        
        ;; Update character ownership
        (map-set holo-character-nfts
            { character-id: character-id }
            (merge character-data { soul-keeper: new-soul-keeper })
        )
        
        ;; Update reputation scores
        (update-soul-keeper-reputation tx-sender -50 "transfer")
        (update-soul-keeper-reputation new-soul-keeper 25 "receive")
        
        (ok true)
    )
)

;; Add experience contributor share manually (separate function)
(define-public (add-experience-contributor-share 
    (character-id uint) 
    (contributor principal) 
    (experience-percentage uint) 
    (gaming-role (string-ascii 50))
)
    (let ((character-data (unwrap! (map-get? holo-character-nfts { character-id: character-id }) ERR_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get soul-keeper character-data)) ERR_NOT_AUTHORIZED)
        (asserts! (validate-experience-percentage experience-percentage) ERR_INVALID_PERCENTAGE)
        (asserts! (is-none (map-get? experience-contributor-shares { character-id: character-id, contributor: contributor })) ERR_ALREADY_EXISTS)
        
        (map-set experience-contributor-shares
            { character-id: character-id, contributor: contributor }
            {
                experience-percentage: experience-percentage,
                gaming-role: gaming-role,
                neural-pathway-weight: experience-percentage,
                last-experience-harvest: block-height
            }
        )
        
        (ok true)
    )
)

(define-public (update-contributor-share 
    (character-id uint) 
    (contributor principal) 
    (new-percentage uint)
)
    (let ((character-data (unwrap! (map-get? holo-character-nfts { character-id: character-id }) ERR_NOT_FOUND))
          (contributor-data (unwrap! (map-get? experience-contributor-shares { character-id: character-id, contributor: contributor }) ERR_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get soul-keeper character-data)) ERR_NOT_AUTHORIZED)
        (asserts! (validate-experience-percentage new-percentage) ERR_INVALID_PERCENTAGE)
        
        (map-set experience-contributor-shares
            { character-id: character-id, contributor: contributor }
            (merge contributor-data { experience-percentage: new-percentage })
        )
        
        (ok true)
    )
)

(define-public (create-dimensional-bridge-contract
    (character-id uint)
    (destination-keeper principal)
    (bridge-start-time uint)
    (bridge-end-time uint)
    (dimension-code (string-ascii 10))
    (transit-fee uint)
    (experience-type (string-ascii 50))
)
    (let ((bridge-id (var-get next-bridge-id)))
        (asserts! (is-some (map-get? holo-character-nfts { character-id: character-id })) ERR_NOT_FOUND)
        (asserts! (> bridge-end-time bridge-start-time) ERR_INVALID_INPUT)
        (asserts! (> transit-fee u0) ERR_INVALID_INPUT)
        (asserts! (> (len dimension-code) u0) ERR_INVALID_DIMENSION)
        
        (map-set dimensional-bridge-contracts
            { bridge-id: bridge-id }
            {
                character-id: character-id,
                destination-keeper: destination-keeper,
                origin-keeper: tx-sender,
                bridge-start-time: bridge-start-time,
                bridge-end-time: bridge-end-time,
                dimension-code: dimension-code,
                transit-fee: transit-fee,
                experience-type: experience-type,
                bridge-active: true,
                cross-dimensional-xp: u0
            }
        )
        
        (var-set next-bridge-id (+ bridge-id u1))
        (ok bridge-id)
    )
)

(define-public (execute-dimensional-bridge (bridge-id uint) (cross-dimensional-xp uint))
    (let ((bridge-data (unwrap! (map-get? dimensional-bridge-contracts { bridge-id: bridge-id }) ERR_NOT_FOUND)))
        (asserts! (get bridge-active bridge-data) ERR_EXPIRED)
        (asserts! (<= block-height (get bridge-end-time bridge-data)) ERR_EXPIRED)
        (asserts! (or (is-eq tx-sender (get origin-keeper bridge-data)) 
                     (is-eq tx-sender (get destination-keeper bridge-data))) ERR_NOT_AUTHORIZED)
        
        ;; Update bridge with XP
        (map-set dimensional-bridge-contracts
            { bridge-id: bridge-id }
            (merge bridge-data { 
                cross-dimensional-xp: cross-dimensional-xp,
                bridge-active: false 
            })
        )
        
        ;; Update reputation scores
        (update-soul-keeper-reputation (get origin-keeper bridge-data) 10 "bridge")
        (update-soul-keeper-reputation (get destination-keeper bridge-data) 10 "bridge")
        
        ;; Distribute experience to character
        (distribute-experience-tokens (get character-id bridge-data) cross-dimensional-xp)
    )
)

;; Experience and HoloToken functions
(define-public (distribute-experience-tokens (character-id uint) (total-amount uint))
    (let (
        (pool-data (unwrap! (map-get? experience-pools { character-id: character-id }) ERR_NOT_FOUND))
        (bridge-cut (/ (* total-amount (var-get dimensional-bridge-fee)) u10000))
        (distributable-amount (- total-amount bridge-cut))
    )
        (asserts! (is-some (map-get? holo-character-nfts { character-id: character-id })) ERR_NOT_FOUND)
        (asserts! (> total-amount u0) ERR_INVALID_INPUT)
        
        ;; Update experience pool
        (map-set experience-pools
            { character-id: character-id }
            (merge pool-data {
                total-experience-earned: (+ (get total-experience-earned pool-data) total-amount),
                pending-experience: (+ (get pending-experience pool-data) distributable-amount),
                last-experience-distribution: block-height
            })
        )
        
        ;; Update dimensional bridge revenue
        (var-set total-dimensional-bridge-revenue (+ (var-get total-dimensional-bridge-revenue) bridge-cut))
        
        (ok { distributed: distributable-amount, bridge-fee: bridge-cut })
    )
)

(define-public (claim-experience-share (character-id uint))
    (let (
        (contributor-data (unwrap! (map-get? experience-contributor-shares { character-id: character-id, contributor: tx-sender }) ERR_NOT_FOUND))
        (pool-data (unwrap! (map-get? experience-pools { character-id: character-id }) ERR_NOT_FOUND))
        (contributor-share (/ (* (get pending-experience pool-data) (get experience-percentage contributor-data)) u10000))
    )
        (asserts! (> contributor-share u0) ERR_INSUFFICIENT_BALANCE)
        (asserts! (> (get pending-experience pool-data) u0) ERR_INSUFFICIENT_BALANCE)
        
        ;; Update contributor's last harvest
        (map-set experience-contributor-shares
            { character-id: character-id, contributor: tx-sender }
            (merge contributor-data { last-experience-harvest: block-height })
        )
        
        ;; Update experience pool
        (map-set experience-pools
            { character-id: character-id }
            (merge pool-data {
                distributed-experience: (+ (get distributed-experience pool-data) contributor-share),
                pending-experience: (- (get pending-experience pool-data) contributor-share)
            })
        )
        
        (ok contributor-share)
    )
)

;; Memory Vault functions
(define-public (create-memory-vault-account
    (quest-id uint)
    (total-holo-tokens uint)
    (soul-keepers (list 10 principal))
    (memory-milestone-count uint)
)
    (let ((vault-id (var-get next-vault-id)))
        (asserts! (> total-holo-tokens u0) ERR_INVALID_INPUT)
        (asserts! (> memory-milestone-count u0) ERR_INVALID_INPUT)
        (asserts! (> (len soul-keepers) u0) ERR_INVALID_INPUT)
        
        (map-set memory-vault-accounts
            { vault-id: vault-id }
            {
                quest-id: quest-id,
                total-holo-tokens: total-holo-tokens,
                released-holo-tokens: u0,
                soul-keepers: soul-keepers,
                memory-milestone-count: memory-milestone-count,
                current-memory-milestone: u0,
                vault-locked: false
            }
        )
        
        (var-set next-vault-id (+ vault-id u1))
        (ok vault-id)
    )
)

(define-public (unlock-memory-milestone (vault-id uint))
    (let ((vault-data (unwrap! (map-get? memory-vault-accounts { vault-id: vault-id }) ERR_NOT_FOUND)))
        (asserts! (not (get vault-locked vault-data)) ERR_MEMORY_VAULT_LOCKED)
        (asserts! (< (get current-memory-milestone vault-data) (get memory-milestone-count vault-data)) ERR_INVALID_INPUT)
        
        ;; Check if sender is authorized soul keeper
        (asserts! (is-some (index-of (get soul-keepers vault-data) tx-sender)) ERR_NOT_AUTHORIZED)
        
        (let ((new-milestone (+ (get current-memory-milestone vault-data) u1))
              (tokens-per-milestone (/ (get total-holo-tokens vault-data) (get memory-milestone-count vault-data)))
              (tokens-to-release tokens-per-milestone))
            
            (map-set memory-vault-accounts
                { vault-id: vault-id }
                (merge vault-data {
                    current-memory-milestone: new-milestone,
                    released-holo-tokens: (+ (get released-holo-tokens vault-data) tokens-to-release)
                })
            )
            
            (ok { milestone: new-milestone, tokens-released: tokens-to-release })
        )
    )
)

(define-public (lock-memory-vault (vault-id uint))
    (let ((vault-data (unwrap! (map-get? memory-vault-accounts { vault-id: vault-id }) ERR_NOT_FOUND)))
        (asserts! (is-some (index-of (get soul-keepers vault-data) tx-sender)) ERR_NOT_AUTHORIZED)
        (asserts! (not (get vault-locked vault-data)) ERR_MEMORY_VAULT_LOCKED)
        
        (map-set memory-vault-accounts
            { vault-id: vault-id }
            (merge vault-data { vault-locked: true })
        )
        
        (ok true)
    )
)

;; Quantum Trait Functions
(define-public (register-quantum-trait-fingerprint 
    (character-id uint) 
    (trait-dna-hash (buff 32))
)
    (let ((character-data (unwrap! (map-get? holo-character-nfts { character-id: character-id }) ERR_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get soul-keeper character-data)) ERR_NOT_AUTHORIZED)
        (asserts! (is-none (map-get? quantum-trait-fingerprints { trait-dna-hash: trait-dna-hash })) ERR_ALREADY_EXISTS)
        
        (map-set quantum-trait-fingerprints
            { trait-dna-hash: trait-dna-hash }
            {
                character-id: character-id,
                council-verified: false,
                cross-game-usage-count: u0,
                last-dimensional-detection: block-height
            }
        )
        
        (ok true)
    )
)

(define-public (verify-quantum-trait (trait-dna-hash (buff 32)) (verified bool))
    (begin
        (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-eq (some tx-sender) (var-get council-oracle-address))) ERR_NOT_AUTHORIZED)
        (match (map-get? quantum-trait-fingerprints { trait-dna-hash: trait-dna-hash })
            trait-data (begin
                (map-set quantum-trait-fingerprints
                    { trait-dna-hash: trait-dna-hash }
                    (merge trait-data { council-verified: verified })
                )
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

(define-public (use-quantum-trait-cross-game (trait-dna-hash (buff 32)))
    (let ((trait-data (unwrap! (map-get? quantum-trait-fingerprints { trait-dna-hash: trait-dna-hash }) ERR_NOT_FOUND)))
        (asserts! (get council-verified trait-data) ERR_INVALID_QUANTUM_SIGNATURE)
        
        (map-set quantum-trait-fingerprints
            { trait-dna-hash: trait-dna-hash }
            (merge trait-data {
                cross-game-usage-count: (+ (get cross-game-usage-count trait-data) u1),
                last-dimensional-detection: block-height
            })
        )
        
        (ok (get cross-game-usage-count trait-data))
    )
)

;; Neural Pathway Dispute Functions
(define-public (create-neural-pathway-dispute
    (character-id uint)
    (accused principal)
    (pathway-conflict-type (string-ascii 50))
)
    (let ((dispute-id (var-get next-neural-dispute-id)))
        (asserts! (is-some (map-get? holo-character-nfts { character-id: character-id })) ERR_NOT_FOUND)
        (asserts! (not (is-eq tx-sender accused)) ERR_INVALID_INPUT)
        
        (map-set neural-pathway-disputes
            { neural-dispute-id: dispute-id }
            {
                character-id: character-id,
                accuser: tx-sender,
                accused: accused,
                pathway-conflict-type: pathway-conflict-type,
                neural-status: "active",
                council-resolution: none,
                neural-conflict-started: block-height,
                pathway-resolved-at: none
            }
        )
        
        ;; Update neural conflicts count for accused
        (update-soul-keeper-reputation accused -25 "conflict")
        
        (var-set next-neural-dispute-id (+ dispute-id u1))
        (ok dispute-id)
    )
)

(define-public (resolve-neural-pathway-dispute
    (dispute-id uint)
    (resolution (string-ascii 500))
    (penalty-for-accused int)
)
    (begin
        (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-eq (some tx-sender) (var-get council-oracle-address))) ERR_NOT_AUTHORIZED)
        (match (map-get? neural-pathway-disputes { neural-dispute-id: dispute-id })
            dispute-data (begin
                (asserts! (is-eq (get neural-status dispute-data) "active") ERR_NEURAL_PATHWAY_ACTIVE)
                
                (map-set neural-pathway-disputes
                    { neural-dispute-id: dispute-id }
                    (merge dispute-data {
                        neural-status: "resolved",
                        council-resolution: (some resolution),
                        pathway-resolved-at: (some block-height)
                    })
                )
                
                ;; Apply reputation penalty/reward
                (update-soul-keeper-reputation (get accused dispute-data) penalty-for-accused "resolution")
                (if (> penalty-for-accused 0)
                    (update-soul-keeper-reputation (get accuser dispute-data) 10 "vindicated")
                    (update-soul-keeper-reputation (get accuser dispute-data) -10 "false-accusation")
                )
                
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Read-only functions
(define-read-only (get-holo-character (character-id uint))
    (map-get? holo-character-nfts { character-id: character-id })
)

(define-read-only (get-soul-keeper-depth-score (soul-keeper principal))
    (default-to u0 
        (get soul-depth-score (map-get? soul-keeper-reputation { soul-keeper: soul-keeper }))
    )
)

(define-read-only (get-experience-pool (character-id uint))
    (map-get? experience-pools { character-id: character-id })
)

(define-read-only (get-contributor-share (character-id uint) (contributor principal))
    (map-get? experience-contributor-shares { character-id: character-id, contributor: contributor })
)

(define-read-only (get-dimensional-bridge (bridge-id uint))
    (map-get? dimensional-bridge-contracts { bridge-id: bridge-id })
)

(define-read-only (get-memory-vault (vault-id uint))
    (map-get? memory-vault-accounts { vault-id: vault-id })
)

(define-read-only (get-quantum-trait (trait-dna-hash (buff 32)))
    (map-get? quantum-trait-fingerprints { trait-dna-hash: trait-dna-hash })
)

(define-read-only (get-neural-dispute (dispute-id uint))
    (map-get? neural-pathway-disputes { neural-dispute-id: dispute-id })
)

(define-read-only (get-soul-keeper-reputation (soul-keeper principal))
    (map-get? soul-keeper-reputation { soul-keeper: soul-keeper })
)

(define-read-only (get-contract-stats)
    {
        total-characters: (- (var-get next-character-id) u1),
        total-bridges: (- (var-get next-bridge-id) u1),
        total-vaults: (- (var-get next-vault-id) u1),
        total-disputes: (- (var-get next-neural-dispute-id) u1),
        bridge-fee: (var-get dimensional-bridge-fee),
        total-bridge-revenue: (var-get total-dimensional-bridge-revenue),
        min-soul-depth: (var-get min-soul-depth-score)
    }
)