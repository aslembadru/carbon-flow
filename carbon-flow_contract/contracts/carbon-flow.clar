;; title: carbon-flow
;; version: 1.0.0
;; summary: Continuous carbon credit streaming and real-time offset calculations
;; description: A smart contract enabling continuous carbon credit streaming
;;              and real-time offset calculations for automated climate impact tracking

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
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-stream-not-active (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-rate (err u107))

;; data vars
;;
(define-data-var next-stream-id uint u0)
(define-data-var total-carbon-offset uint u0)

;; data maps
;;

;; Map to store carbon credit balances for each principal
(define-map carbon-balances principal uint)

;; Map to store stream information
(define-map streams
  uint
  {
    sender: principal,
    recipient: principal,
    rate-per-block: uint,
    start-block: uint,
    end-block: uint,
    total-amount: uint,
    withdrawn: uint,
    active: bool
  }
)

;; Map to track offset history
(define-map offset-records
  {user: principal, offset-id: uint}
  {
    amount: uint,
    block-height: uint,
    timestamp: uint
  }
)

;; Track offset count per user
(define-map user-offset-count principal uint)

;; public functions
;;

;; Mint carbon credits (restricted to contract owner)
(define-public (mint-credits (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (let
      (
        (current-balance (default-to u0 (map-get? carbon-balances recipient)))
      )
      (map-set carbon-balances recipient (+ current-balance amount))
      (ok true)
    )
  )
)

;; Create a carbon credit stream
(define-public (create-stream
  (recipient principal)
  (rate-per-block uint)
  (duration-blocks uint)
  (total-amount uint))
  (let
    (
      (stream-id (var-get next-stream-id))
      (sender-balance (default-to u0 (map-get? carbon-balances tx-sender)))
    )
    (asserts! (> rate-per-block u0) err-invalid-rate)
    (asserts! (> duration-blocks u0) err-invalid-amount)
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (>= sender-balance total-amount) err-insufficient-balance)

    ;; Deduct total amount from sender's balance
    (map-set carbon-balances tx-sender (- sender-balance total-amount))

    ;; Create the stream
    (map-set streams stream-id {
      sender: tx-sender,
      recipient: recipient,
      rate-per-block: rate-per-block,
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height duration-blocks),
      total-amount: total-amount,
      withdrawn: u0,
      active: true
    })

    ;; Increment stream ID
    (var-set next-stream-id (+ stream-id u1))
    (ok stream-id)
  )
)

;; Withdraw from stream
(define-public (withdraw-from-stream (stream-id uint))
  (let
    (
      (stream-data (unwrap! (map-get? streams stream-id) err-not-found))
      (recipient (get recipient stream-data))
      (available (unwrap! (calculate-available-amount stream-id) err-not-found))
    )
    (asserts! (get active stream-data) err-stream-not-active)
    (asserts! (is-eq tx-sender recipient) err-unauthorized)
    (asserts! (> available u0) err-insufficient-balance)

    ;; Update withdrawn amount
    (map-set streams stream-id (merge stream-data {
      withdrawn: (+ (get withdrawn stream-data) available)
    }))

    ;; Transfer credits to recipient
    (let
      (
        (recipient-balance (default-to u0 (map-get? carbon-balances recipient)))
      )
      (map-set carbon-balances recipient (+ recipient-balance available))
      (ok available)
    )
  )
)

;; Cancel stream (only sender can cancel)
(define-public (cancel-stream (stream-id uint))
  (let
    (
      (stream-data (unwrap! (map-get? streams stream-id) err-not-found))
      (sender (get sender stream-data))
      (recipient (get recipient stream-data))
      (available (unwrap! (calculate-available-amount stream-id) err-not-found))
      (remaining (- (get total-amount stream-data) (+ (get withdrawn stream-data) available)))
    )
    (asserts! (is-eq tx-sender sender) err-unauthorized)
    (asserts! (get active stream-data) err-stream-not-active)

    ;; Mark stream as inactive
    (map-set streams stream-id (merge stream-data {active: false}))

    ;; Transfer available amount to recipient if any
    (if (> available u0)
      (let
        (
          (recipient-balance (default-to u0 (map-get? carbon-balances recipient)))
        )
        (map-set carbon-balances recipient (+ recipient-balance available))
        (map-set streams stream-id (merge stream-data {
          withdrawn: (+ (get withdrawn stream-data) available),
          active: false
        }))
        true
      )
      true
    )

    ;; Return remaining amount to sender
    (if (> remaining u0)
      (let
        (
          (sender-balance (default-to u0 (map-get? carbon-balances sender)))
        )
        (map-set carbon-balances sender (+ sender-balance remaining))
        true
      )
      true
    )

    (ok true)
  )
)

;; Record carbon offset
(define-public (offset-credits (amount uint))
  (let
    (
      (user-balance (default-to u0 (map-get? carbon-balances tx-sender)))
      (offset-count (default-to u0 (map-get? user-offset-count tx-sender)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= user-balance amount) err-insufficient-balance)

    ;; Deduct credits from user balance
    (map-set carbon-balances tx-sender (- user-balance amount))

    ;; Record the offset
    (map-set offset-records
      {user: tx-sender, offset-id: offset-count}
      {
        amount: amount,
        block-height: stacks-block-height,
        timestamp: burn-block-height
      }
    )

    ;; Increment user offset count
    (map-set user-offset-count tx-sender (+ offset-count u1))

    ;; Update total carbon offset
    (var-set total-carbon-offset (+ (var-get total-carbon-offset) amount))

    (ok offset-count)
  )
)

;; Transfer carbon credits
(define-public (transfer (recipient principal) (amount uint))
  (let
    (
      (sender-balance (default-to u0 (map-get? carbon-balances tx-sender)))
      (recipient-balance (default-to u0 (map-get? carbon-balances recipient)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= sender-balance amount) err-insufficient-balance)

    (map-set carbon-balances tx-sender (- sender-balance amount))
    (map-set carbon-balances recipient (+ recipient-balance amount))

    (ok true)
  )
)

;; read only functions
;;

;; Get carbon credit balance
(define-read-only (get-balance (account principal))
  (ok (default-to u0 (map-get? carbon-balances account)))
)

;; Get stream information
(define-read-only (get-stream (stream-id uint))
  (ok (map-get? streams stream-id))
)

;; Calculate available amount to withdraw from stream
(define-read-only (calculate-available-amount (stream-id uint))
  (match (map-get? streams stream-id)
    stream-data
      (let
        (
          (current-block stacks-block-height)
          (start-block (get start-block stream-data))
          (end-block (get end-block stream-data))
          (rate (get rate-per-block stream-data))
          (total-amount (get total-amount stream-data))
          (withdrawn (get withdrawn stream-data))
          (active (get active stream-data))
        )
        (if (not active)
          (ok u0)
          (let
            (
              (elapsed-blocks
                (if (> current-block end-block)
                  (- end-block start-block)
                  (- current-block start-block)
                )
              )
              (streamed-amount (* rate elapsed-blocks))
              (actual-streamed (if (> streamed-amount total-amount)
                                  total-amount
                                  streamed-amount))
              (available (- actual-streamed withdrawn))
            )
            (ok available)
          )
        )
      )
    err-not-found
  )
)

;; Get offset record
(define-read-only (get-offset-record (user principal) (offset-id uint))
  (ok (map-get? offset-records {user: user, offset-id: offset-id}))
)

;; Get user's total offset count
(define-read-only (get-user-offset-count (user principal))
  (ok (default-to u0 (map-get? user-offset-count user)))
)

;; Get total carbon offset globally
(define-read-only (get-total-carbon-offset)
  (ok (var-get total-carbon-offset))
)

;; Get next stream ID
(define-read-only (get-next-stream-id)
  (ok (var-get next-stream-id))
)

;; Calculate real-time impact for a user
(define-read-only (calculate-user-impact (user principal))
  (let
    (
      (total-offsets (default-to u0 (map-get? user-offset-count user)))
    )
    (ok {
      total-offsets: total-offsets,
      current-balance: (default-to u0 (map-get? carbon-balances user))
    })
  )
)

;; private functions
;;
