
;; title: FlashLoanUser
;; version: 1.0.0
;; summary: Address reputation system for flash loan usage pattern and legitimacy scoring
;; description: This contract tracks flash loan activities, maintains reputation scores,
;;              and provides legitimacy assessments for addresses based on their usage patterns.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_INVALID_AMOUNT (err u402))
(define-constant ERR_ADDRESS_NOT_FOUND (err u404))
(define-constant ERR_INVALID_SCORE (err u405))

;; Reputation score thresholds
(define-constant MIN_REPUTATION_SCORE u0)
(define-constant MAX_REPUTATION_SCORE u1000)
(define-constant INITIAL_REPUTATION_SCORE u500)
(define-constant SUSPICIOUS_THRESHOLD u300)
(define-constant TRUSTED_THRESHOLD u750)

;; Score adjustments
(define-constant SUCCESSFUL_LOAN_BONUS u10)
(define-constant FAILED_LOAN_PENALTY u15)
(define-constant LARGE_LOAN_BONUS u5)
(define-constant FREQUENT_USER_BONUS u20)

;; data vars
(define-data-var contract-paused bool false)
(define-data-var total-addresses uint u0)
(define-data-var total-loans uint u0)

;; data maps
;; Track user reputation and loan history
(define-map user-profiles
  principal
  {
    reputation-score: uint,
    total-loans: uint,
    successful-loans: uint,
    failed-loans: uint,
    total-borrowed: uint,
    last-loan-block: uint,
    is-flagged: bool,
    registration-block: uint
  }
)

;; Track individual loan records
(define-map loan-records
  uint ;; loan-id
  {
    borrower: principal,
    amount: uint,
    block-height: uint,
    is-repaid: bool,
    repayment-block: (optional uint)
  }
)

;; Track loan IDs for each user
(define-map user-loan-ids
  principal
  (list 100 uint) ;; Store up to 100 loan IDs per user
)

;; Authorized flash loan contracts
(define-map authorized-contracts
  principal
  bool
)

;; public functions

;; Register a new user in the system
(define-public (register-user)
  (let ((caller tx-sender))
    (if (is-none (map-get? user-profiles caller))
      (begin
        (map-set user-profiles caller {
          reputation-score: INITIAL_REPUTATION_SCORE,
          total-loans: u0,
          successful-loans: u0,
          failed-loans: u0,
          total-borrowed: u0,
          last-loan-block: block-height,
          is-flagged: false,
          registration-block: block-height
        })
        (var-set total-addresses (+ (var-get total-addresses) u1))
        (ok true)
      )
      (ok false) ;; User already registered
    )
  )
)

;; Record a new flash loan (can only be called by authorized contracts)
(define-public (record-flash-loan (borrower principal) (amount uint))
  (let (
    (loan-id (var-get total-loans))
    (caller tx-sender)
  )
    (asserts! (is-contract-authorized caller) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)

    ;; Ensure user is registered
    (unwrap! (register-user-if-needed borrower) ERR_UNAUTHORIZED)

    ;; Record the loan
    (map-set loan-records loan-id {
      borrower: borrower,
      amount: amount,
      block-height: block-height,
      is-repaid: false,
      repayment-block: none
    })

    ;; Update user's loan list
    (unwrap! (update-user-loan-list borrower loan-id) ERR_UNAUTHORIZED)

    ;; Update user profile
    (unwrap! (update-user-profile-for-new-loan borrower amount) ERR_UNAUTHORIZED)

    ;; Increment total loans counter
    (var-set total-loans (+ loan-id u1))

    (ok loan-id)
  )
)

;; Record loan repayment
(define-public (record-loan-repayment (loan-id uint))
  (let (
    (loan-data (unwrap! (map-get? loan-records loan-id) ERR_ADDRESS_NOT_FOUND))
    (caller tx-sender)
  )
    (asserts! (is-contract-authorized caller) ERR_UNAUTHORIZED)
    (asserts! (not (get is-repaid loan-data)) ERR_UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)

    ;; Update loan record
    (map-set loan-records loan-id (merge loan-data {
      is-repaid: true,
      repayment-block: (some block-height)
    }))

    ;; Update user reputation for successful repayment
    (unwrap! (update-reputation-for-repayment (get borrower loan-data) (get amount loan-data)) ERR_UNAUTHORIZED)

    (ok true)
  )
)

;; Record loan default/failure
(define-public (record-loan-default (loan-id uint))
  (let (
    (loan-data (unwrap! (map-get? loan-records loan-id) ERR_ADDRESS_NOT_FOUND))
    (caller tx-sender)
  )
    (asserts! (is-contract-authorized caller) ERR_UNAUTHORIZED)
    (asserts! (not (get is-repaid loan-data)) ERR_UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)

    ;; Update user reputation for loan default
    (unwrap! (update-reputation-for-default (get borrower loan-data)) ERR_UNAUTHORIZED)

    (ok true)
  )
)

;; Authorize a flash loan contract (only contract owner)
(define-public (authorize-contract (contract-address principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-contracts contract-address true)
    (ok true)
  )
)

;; Revoke contract authorization (only contract owner)
(define-public (revoke-contract-authorization (contract-address principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-delete authorized-contracts contract-address)
    (ok true)
  )
)

;; Flag/unflag a user (only contract owner)
(define-public (set-user-flag (user principal) (flagged bool))
  (let ((user-data (unwrap! (map-get? user-profiles user) ERR_ADDRESS_NOT_FOUND)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set user-profiles user (merge user-data { is-flagged: flagged }))
    (ok true)
  )
)

;; Pause/unpause contract (only contract owner)
(define-public (set-contract-pause (paused bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused paused)
    (ok true)
  )
)

;; read only functions

;; Get user profile and reputation
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

;; Get user reputation score
(define-read-only (get-reputation-score (user principal))
  (match (map-get? user-profiles user)
    profile (some (get reputation-score profile))
    none
  )
)

;; Check if user is trustworthy based on reputation
(define-read-only (is-user-trustworthy (user principal))
  (match (get-reputation-score user)
    score (>= score TRUSTED_THRESHOLD)
    false
  )
)

;; Check if user is suspicious based on reputation
(define-read-only (is-user-suspicious (user principal))
  (match (get-reputation-score user)
    score (< score SUSPICIOUS_THRESHOLD)
    true ;; Default to suspicious if not found
  )
)

;; Get loan details
(define-read-only (get-loan-details (loan-id uint))
  (map-get? loan-records loan-id)
)

;; Get user's loan history
(define-read-only (get-user-loan-ids (user principal))
  (default-to (list) (map-get? user-loan-ids user))
)

;; Check if contract is authorized
(define-read-only (is-contract-authorized (contract-address principal))
  (default-to false (map-get? authorized-contracts contract-address))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-addresses: (var-get total-addresses),
    total-loans: (var-get total-loans),
    is-paused: (var-get contract-paused)
  }
)

;; Calculate legitimacy score (0-100 percentage)
(define-read-only (calculate-legitimacy-score (user principal))
  (match (map-get? user-profiles user)
    profile
    (let (
      (reputation (get reputation-score profile))
      (user-total-loans (get total-loans profile))
      (success-rate (if (> user-total-loans u0)
                      (/ (* (get successful-loans profile) u100) user-total-loans)
                      u100)) ;; Default to 100% for new users
      (is-flagged (get is-flagged profile))
    )
      (if is-flagged
        u0 ;; Flagged users get 0% legitimacy
        (/ (+ reputation success-rate) u20) ;; Combine reputation and success rate
      )
    )
    u0 ;; Unknown users get 0% legitimacy
  )
)

;; private functions

;; Register user if not already registered
(define-private (register-user-if-needed (user principal))
  (if (is-none (map-get? user-profiles user))
    (begin
      (map-set user-profiles user {
        reputation-score: INITIAL_REPUTATION_SCORE,
        total-loans: u0,
        successful-loans: u0,
        failed-loans: u0,
        total-borrowed: u0,
        last-loan-block: block-height,
        is-flagged: false,
        registration-block: block-height
      })
      (var-set total-addresses (+ (var-get total-addresses) u1))
      (ok true)
    )
    (ok true)
  )
)

;; Update user's loan list
(define-private (update-user-loan-list (user principal) (loan-id uint))
  (let ((current-list (default-to (list) (map-get? user-loan-ids user))))
    (map-set user-loan-ids user (unwrap! (as-max-len? (append current-list loan-id) u100) (err u999)))
    (ok true)
  )
)

;; Update user profile for new loan
(define-private (update-user-profile-for-new-loan (user principal) (amount uint))
  (let ((user-data (unwrap! (map-get? user-profiles user) ERR_ADDRESS_NOT_FOUND)))
    (map-set user-profiles user (merge user-data {
      total-loans: (+ (get total-loans user-data) u1),
      total-borrowed: (+ (get total-borrowed user-data) amount),
      last-loan-block: block-height
    }))
    (ok true)
  )
)

;; Update reputation for successful repayment
(define-private (update-reputation-for-repayment (user principal) (amount uint))
  (let ((user-data (unwrap! (map-get? user-profiles user) ERR_ADDRESS_NOT_FOUND)))
    (let (
      (current-score (get reputation-score user-data))
      (bonus (+ SUCCESSFUL_LOAN_BONUS
                (if (> amount u1000000) LARGE_LOAN_BONUS u0) ;; Bonus for large loans
                (if (> (get total-loans user-data) u10) FREQUENT_USER_BONUS u0))) ;; Bonus for frequent users
      (new-score (if (> (+ current-score bonus) MAX_REPUTATION_SCORE)
                   MAX_REPUTATION_SCORE
                   (+ current-score bonus)))
    )
      (map-set user-profiles user (merge user-data {
        reputation-score: new-score,
        successful-loans: (+ (get successful-loans user-data) u1)
      }))
      (ok true)
    )
  )
)

;; Update reputation for loan default
(define-private (update-reputation-for-default (user principal))
  (let ((user-data (unwrap! (map-get? user-profiles user) ERR_ADDRESS_NOT_FOUND)))
    (let (
      (current-score (get reputation-score user-data))
      (new-score (if (>= current-score FAILED_LOAN_PENALTY)
                   (- current-score FAILED_LOAN_PENALTY)
                   MIN_REPUTATION_SCORE))
    )
      (map-set user-profiles user (merge user-data {
        reputation-score: new-score,
        failed-loans: (+ (get failed-loans user-data) u1)
      }))
      (ok true)
    )
  )
)
