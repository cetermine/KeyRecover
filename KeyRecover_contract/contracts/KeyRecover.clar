;; title: KeyRecover
;; version: 1.0.0
;; summary: A specialized pool that integrates a decentralized recovery mechanism for lost wallet keys
;; description: This contract manages recovery requests for lost wallet keys associated with tokenized BTC assets,
;;              leveraging on-chain recovery logic with guardian approval mechanisms.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-GUARDIAN (err u103))
(define-constant ERR-ALREADY-APPROVED (err u104))
(define-constant ERR-INSUFFICIENT-APPROVALS (err u105))
(define-constant ERR-RECOVERY-EXPIRED (err u106))
(define-constant ERR-RECOVERY-ALREADY-EXECUTED (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-POOL-INSUFFICIENT-BALANCE (err u109))

;; Minimum number of guardian approvals required for recovery
(define-constant MIN-GUARDIAN-APPROVALS u3)

;; Recovery request validity period (in blocks)
(define-constant RECOVERY-PERIOD u1440) ;; ~10 days at 10min/block

;; data vars
;;
(define-data-var next-recovery-id uint u1)
(define-data-var contract-paused bool false)

;; data maps
;;

;; Map of wallets to their registered guardians
(define-map wallet-guardians
    principal
    (list 10 principal)
)

;; Map of recovery requests
(define-map recovery-requests
    uint ;; recovery-id
    {
        original-owner: principal,
        new-owner: principal,
        btc-amount: uint,
        requested-at: uint,
        approvals: uint,
        executed: bool,
        expired: bool
    }
)

;; Track which guardians have approved which recovery requests
(define-map recovery-approvals
    {recovery-id: uint, guardian: principal}
    bool
)

;; Pool balance for each wallet (tokenized BTC)
(define-map wallet-balances
    principal
    uint
)

;; Admin list for contract management
(define-map admins
    principal
    bool
)

;; public functions
;;

;; Initialize contract owner as admin
(map-set admins CONTRACT-OWNER true)

;; Register guardians for a wallet
(define-public (register-guardians (guardians (list 10 principal)))
    (begin
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? wallet-guardians tx-sender)) ERR-ALREADY-EXISTS)
        (asserts! (>= (len guardians) MIN-GUARDIAN-APPROVALS) ERR-INVALID-GUARDIAN)
        (ok (map-set wallet-guardians tx-sender guardians))
    )
)

;; Update guardians for a wallet
(define-public (update-guardians (guardians (list 10 principal)))
    (begin
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? wallet-guardians tx-sender)) ERR-NOT-FOUND)
        (asserts! (>= (len guardians) MIN-GUARDIAN-APPROVALS) ERR-INVALID-GUARDIAN)
        (ok (map-set wallet-guardians tx-sender guardians))
    )
)

;; Deposit BTC tokens to the pool
(define-public (deposit-to-pool (amount uint))
    (begin
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (let
            (
                (current-balance (default-to u0 (map-get? wallet-balances tx-sender)))
            )
            (ok (map-set wallet-balances tx-sender (+ current-balance amount)))
        )
    )
)

;; Withdraw BTC tokens from the pool
(define-public (withdraw-from-pool (amount uint))
    (begin
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (let
            (
                (current-balance (default-to u0 (map-get? wallet-balances tx-sender)))
            )
            (asserts! (>= current-balance amount) ERR-POOL-INSUFFICIENT-BALANCE)
            (ok (map-set wallet-balances tx-sender (- current-balance amount)))
        )
    )
)

;; Initiate a recovery request
(define-public (initiate-recovery (original-owner principal) (new-owner principal) (btc-amount uint))
    (let
        (
            (recovery-id (var-get next-recovery-id))
            (guardians (unwrap! (map-get? wallet-guardians original-owner) ERR-NOT-FOUND))
            (wallet-balance (default-to u0 (map-get? wallet-balances original-owner)))
        )
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (index-of guardians tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (>= wallet-balance btc-amount) ERR-POOL-INSUFFICIENT-BALANCE)
        (asserts! (> btc-amount u0) ERR-INVALID-AMOUNT)

        (map-set recovery-requests recovery-id {
            original-owner: original-owner,
            new-owner: new-owner,
            btc-amount: btc-amount,
            requested-at: stacks-block-height,
            approvals: u0,
            executed: false,
            expired: false
        })

        (var-set next-recovery-id (+ recovery-id u1))
        (ok recovery-id)
    )
)

;; Guardian approves a recovery request
(define-public (approve-recovery (recovery-id uint))
    (let
        (
            (recovery (unwrap! (map-get? recovery-requests recovery-id) ERR-NOT-FOUND))
            (guardians (unwrap! (map-get? wallet-guardians (get original-owner recovery)) ERR-NOT-FOUND))
            (already-approved (default-to false (map-get? recovery-approvals {recovery-id: recovery-id, guardian: tx-sender})))
        )
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (index-of guardians tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (not already-approved) ERR-ALREADY-APPROVED)
        (asserts! (not (get executed recovery)) ERR-RECOVERY-ALREADY-EXECUTED)
        (asserts! (<= stacks-block-height (+ (get requested-at recovery) RECOVERY-PERIOD)) ERR-RECOVERY-EXPIRED)

        (map-set recovery-approvals {recovery-id: recovery-id, guardian: tx-sender} true)
        (map-set recovery-requests recovery-id (merge recovery {approvals: (+ (get approvals recovery) u1)}))

        (ok true)
    )
)

;; Execute a recovery request after sufficient approvals
(define-public (execute-recovery (recovery-id uint))
    (let
        (
            (recovery (unwrap! (map-get? recovery-requests recovery-id) ERR-NOT-FOUND))
            (original-balance (default-to u0 (map-get? wallet-balances (get original-owner recovery))))
            (new-balance (default-to u0 (map-get? wallet-balances (get new-owner recovery))))
        )
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get executed recovery)) ERR-RECOVERY-ALREADY-EXECUTED)
        (asserts! (<= stacks-block-height (+ (get requested-at recovery) RECOVERY-PERIOD)) ERR-RECOVERY-EXPIRED)
        (asserts! (>= (get approvals recovery) MIN-GUARDIAN-APPROVALS) ERR-INSUFFICIENT-APPROVALS)
        (asserts! (>= original-balance (get btc-amount recovery)) ERR-POOL-INSUFFICIENT-BALANCE)

        ;; Transfer the BTC amount from original owner to new owner
        (map-set wallet-balances (get original-owner recovery) (- original-balance (get btc-amount recovery)))
        (map-set wallet-balances (get new-owner recovery) (+ new-balance (get btc-amount recovery)))

        ;; Mark recovery as executed
        (map-set recovery-requests recovery-id (merge recovery {executed: true}))

        (ok true)
    )
)

;; Mark a recovery request as expired
(define-public (expire-recovery (recovery-id uint))
    (let
        (
            (recovery (unwrap! (map-get? recovery-requests recovery-id) ERR-NOT-FOUND))
        )
        (asserts! (> stacks-block-height (+ (get requested-at recovery) RECOVERY-PERIOD)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get executed recovery)) ERR-RECOVERY-ALREADY-EXECUTED)

        (map-set recovery-requests recovery-id (merge recovery {expired: true}))
        (ok true)
    )
)

;; Admin function to pause contract
(define-public (pause-contract)
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (var-set contract-paused true)
        (ok true)
    )
)

;; Admin function to unpause contract
(define-public (unpause-contract)
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (var-set contract-paused false)
        (ok true)
    )
)

;; Admin function to add an admin
(define-public (add-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set admins new-admin true))
    )
)

;; Admin function to remove an admin
(define-public (remove-admin (admin principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq admin CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        (ok (map-delete admins admin))
    )
)

;; read only functions
;;

;; Get guardians for a wallet
(define-read-only (get-guardians (wallet principal))
    (ok (map-get? wallet-guardians wallet))
)

;; Get recovery request details
(define-read-only (get-recovery-request (recovery-id uint))
    (ok (map-get? recovery-requests recovery-id))
)

;; Check if guardian has approved a recovery
(define-read-only (has-approved (recovery-id uint) (guardian principal))
    (ok (default-to false (map-get? recovery-approvals {recovery-id: recovery-id, guardian: guardian})))
)

;; Get wallet balance
(define-read-only (get-wallet-balance (wallet principal))
    (ok (default-to u0 (map-get? wallet-balances wallet)))
)

;; Check if address is admin
(define-read-only (is-admin (address principal))
    (default-to false (map-get? admins address))
)

;; Check if contract is paused
(define-read-only (is-paused)
    (ok (var-get contract-paused))
)

;; Get next recovery ID
(define-read-only (get-next-recovery-id)
    (ok (var-get next-recovery-id))
)

;; private functions
;;
