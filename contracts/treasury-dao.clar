;; Public Aid Treasury - DAO-managed Transparent Funding Pool
;; A decentralized system for democratic fund allocation and transparent aid distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-proposal (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-ended (err u106))
(define-constant err-voting-active (err u107))
(define-constant err-not-approved (err u108))
(define-constant err-already-executed (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-self-delegation (err u111))
(define-constant err-quorum-not-met (err u112))
(define-constant err-transfer-failed (err u113))
(define-constant err-invalid-beneficiary (err u114))
(define-constant err-proposal-expired (err u115))

;; Governance parameters
(define-constant voting-period u1440) ;; ~10 days in blocks
(define-constant quorum-percentage u30) ;; 30% participation required
(define-constant approval-threshold u60) ;; 60% approval required
(define-constant min-proposal-amount u100)

;; Data Variables
(define-data-var treasury-balance uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var total-voting-power uint u0)
(define-data-var member-count uint u0)
(define-data-var emergency-pause bool false)

;; Data Maps
(define-map proposals
  uint
  {
    proposer: principal,
    beneficiary: principal,
    amount: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    submitted-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    total-votes: uint,
    status: (string-ascii 20),
    executed: bool,
    execution-block: uint
  }
)

(define-map members
  principal
  {
    voting-power: uint,
    delegated-to: (optional principal),
    proposals-submitted: uint,
    proposals-approved: uint,
    votes-cast: uint,
    reputation-score: uint,
    joined-at: uint,
    is-active: bool
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote-choice: bool,
    voting-power-used: uint,
    voted-at: uint
  }
)

(define-map disbursements
  uint
  {
    proposal-id: uint,
    beneficiary: principal,
    amount: uint,
    disbursed-at: uint,
    disbursed-by: principal
  }
)

(define-map delegations
  principal
  {
    delegated-to: principal,
    delegated-power: uint,
    delegated-at: uint
  }
)

;; Private Functions

(define-private (is-member (account principal))
  (match (map-get? members account)
    member-data (get is-active member-data)
    false
  )
)

(define-private (get-voting-power (account principal))
  (match (map-get? members account)
    member-data (get voting-power member-data)
    u0
  )
)

(define-private (calculate-quorum (total-votes uint))
  (>= (* total-votes u100) (* (var-get total-voting-power) quorum-percentage))
)

(define-private (calculate-approval (votes-for uint) (total-votes uint))
  (>= (* votes-for u100) (* total-votes approval-threshold))
)

(define-private (update-member-reputation (member-principal principal) (success bool))
  (match (map-get? members member-principal)
    member-data
    (let
      (
        (current-approved (get proposals-approved member-data))
        (current-submitted (get proposals-submitted member-data))
        (new-approved (if success (+ current-approved u1) current-approved))
        (new-reputation (if (> current-submitted u0)
                          (/ (* new-approved u100) current-submitted)
                          u0))
      )
      (map-set members member-principal
        (merge member-data {
          proposals-approved: new-approved,
          reputation-score: new-reputation
        })
      )
      true
    )
    false
  )
)

(define-private (record-disbursement (proposal-id uint) (beneficiary principal) (amount uint) (current-height uint) (caller principal))
  (let
    (
      (disbursement-id proposal-id)
    )
    (map-set disbursements disbursement-id {
      proposal-id: proposal-id,
      beneficiary: beneficiary,
      amount: amount,
      disbursed-at: current-height,
      disbursed-by: caller
    })
    true
  )
)

;; Public Functions

(define-public (initialize-member (voting-power-amount uint))
  (let
    (
      (sender tx-sender)
      (current-height burn-block-height)
    )
    (asserts! (not (is-member sender)) err-already-voted)
    (asserts! (> voting-power-amount u0) err-invalid-amount)
    (map-set members sender {
      voting-power: voting-power-amount,
      delegated-to: none,
      proposals-submitted: u0,
      proposals-approved: u0,
      votes-cast: u0,
      reputation-score: u100,
      joined-at: current-height,
      is-active: true
    })
    (var-set total-voting-power (+ (var-get total-voting-power) voting-power-amount))
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

(define-public (deposit-funds (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (var-get emergency-pause)) err-voting-active)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

(define-public (submit-proposal
    (beneficiary principal)
    (amount uint)
    (title (string-ascii 100))
    (description (string-ascii 500))
  )
  (let
    (
      (sender tx-sender)
      (proposal-id (+ (var-get proposal-counter) u1))
      (current-block burn-block-height)
    )
    (asserts! (is-member sender) err-not-member)
    (asserts! (>= amount min-proposal-amount) err-invalid-amount)
    (asserts! (<= amount (var-get treasury-balance)) err-insufficient-balance)
    (asserts! (not (is-eq beneficiary sender)) err-invalid-beneficiary)
    (map-set proposals proposal-id {
      proposer: sender,
      beneficiary: beneficiary,
      amount: amount,
      title: title,
      description: description,
      submitted-at: current-block,
      voting-ends-at: (+ current-block voting-period),
      votes-for: u0,
      votes-against: u0,
      total-votes: u0,
      status: "active",
      executed: false,
      execution-block: u0
    })
    (match (map-get? members sender)
      member-data
      (map-set members sender
        (merge member-data {
          proposals-submitted: (+ (get proposals-submitted member-data) u1)
        })
      )
      false
    )
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (cast-vote (proposal-id uint) (support bool))
  (let
    (
      (sender tx-sender)
      (voter-power (get-voting-power sender))
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (vote-key { proposal-id: proposal-id, voter: sender })
    )
    (asserts! (is-member sender) err-not-member)
    (asserts! (> voter-power u0) err-invalid-amount)
    (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)
    (asserts! (<= burn-block-height (get voting-ends-at proposal)) err-voting-ended)
    (asserts! (is-none (map-get? votes vote-key)) err-already-voted)
    (map-set votes vote-key {
      vote-choice: support,
      voting-power-used: voter-power,
      voted-at: burn-block-height
    })
    (map-set proposals proposal-id
      (merge proposal {
        votes-for: (if support
                     (+ (get votes-for proposal) voter-power)
                     (get votes-for proposal)),
        votes-against: (if support
                         (get votes-against proposal)
                         (+ (get votes-against proposal) voter-power)),
        total-votes: (+ (get total-votes proposal) voter-power)
      })
    )
    (match (map-get? members sender)
      member-data
      (map-set members sender
        (merge member-data {
          votes-cast: (+ (get votes-cast member-data) u1)
        })
      )
      false
    )
    (ok true)
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (total-votes (get total-votes proposal))
      (votes-for (get votes-for proposal))
      (quorum-met (calculate-quorum total-votes))
      (approved (calculate-approval votes-for total-votes))
    )
    (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)
    (asserts! (> burn-block-height (get voting-ends-at proposal)) err-voting-active)
    (let
      (
        (new-status (if (and quorum-met approved) "approved" "rejected"))
      )
      (map-set proposals proposal-id
        (merge proposal { status: new-status })
      )
      (if (is-eq new-status "approved")
        (update-member-reputation (get proposer proposal) true)
        (update-member-reputation (get proposer proposal) false)
      )
      (ok new-status)
    )
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (amount (get amount proposal))
      (beneficiary (get beneficiary proposal))
    )
    (asserts! (is-eq (get status proposal) "approved") err-not-approved)
    (asserts! (not (get executed proposal)) err-already-executed)
    (asserts! (<= amount (var-get treasury-balance)) err-insufficient-balance)
    (try! (as-contract (stx-transfer? amount tx-sender beneficiary)))
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (map-set proposals proposal-id
      (merge proposal {
        executed: true,
        execution-block: burn-block-height
      })
    )
    (record-disbursement proposal-id beneficiary amount burn-block-height tx-sender)
    (ok true)
  )
)

(define-public (delegate-voting-power (delegate-to principal))
  (let
    (
      (sender tx-sender)
      (sender-power (get-voting-power sender))
    )
    (asserts! (is-member sender) err-not-member)
    (asserts! (is-member delegate-to) err-not-member)
    (asserts! (not (is-eq sender delegate-to)) err-self-delegation)
    (asserts! (> sender-power u0) err-invalid-amount)
    (match (map-get? members sender)
      sender-data
      (begin
        (map-set members sender
          (merge sender-data { delegated-to: (some delegate-to) })
        )
        (match (map-get? members delegate-to)
          delegate-data
          (map-set members delegate-to
            (merge delegate-data {
              voting-power: (+ (get voting-power delegate-data) sender-power)
            })
          )
          false
        )
        (map-set delegations sender {
          delegated-to: delegate-to,
          delegated-power: sender-power,
          delegated-at: burn-block-height
        })
        (ok true)
      )
      err-not-member
    )
  )
)

(define-public (revoke-delegation)
  (let
    (
      (sender tx-sender)
    )
    (asserts! (is-member sender) err-not-member)
    (match (map-get? delegations sender)
      delegation-data
      (let
        (
          (delegate-to (get delegated-to delegation-data))
          (delegated-power (get delegated-power delegation-data))
        )
        (match (map-get? members sender)
          sender-data
          (map-set members sender
            (merge sender-data { delegated-to: none })
          )
          false
        )
        (match (map-get? members delegate-to)
          delegate-data
          (map-set members delegate-to
            (merge delegate-data {
              voting-power: (- (get voting-power delegate-data) delegated-power)
            })
          )
          false
        )
        (map-delete delegations sender)
        (ok true)
      )
      err-invalid-proposal
    )
  )
)

(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get treasury-balance)) err-insufficient-balance)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (ok true)
  )
)

(define-public (toggle-emergency-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set emergency-pause (not (var-get emergency-pause)))
    (ok (var-get emergency-pause))
  )
)

;; Read-Only Functions

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (get-member-info (member principal))
  (ok (map-get? members member))
)

(define-read-only (get-vote-record (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

(define-read-only (get-member-count)
  (ok (var-get member-count))
)

(define-read-only (get-total-voting-power)
  (ok (var-get total-voting-power))
)

(define-read-only (check-quorum (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (ok (calculate-quorum (get total-votes proposal)))
    err-invalid-proposal
  )
)

(define-read-only (check-approval (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (let
      (
        (total-votes (get total-votes proposal))
        (votes-for (get votes-for proposal))
      )
      (ok (and
        (calculate-quorum total-votes)
        (calculate-approval votes-for total-votes)
      ))
    )
    err-invalid-proposal
  )
)

(define-read-only (get-disbursement (disbursement-id uint))
  (ok (map-get? disbursements disbursement-id))
)

(define-read-only (get-delegation (delegator principal))
  (ok (map-get? delegations delegator))
)

(define-read-only (is-emergency-paused)
  (ok (var-get emergency-pause))
)

(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (get status proposal))
    err-invalid-proposal
  )
)

(define-read-only (get-governance-params)
  (ok {
    voting-period: voting-period,
    quorum-percentage: quorum-percentage,
    approval-threshold: approval-threshold,
    min-proposal-amount: min-proposal-amount
  })
)

;; title: treasury-dao
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

