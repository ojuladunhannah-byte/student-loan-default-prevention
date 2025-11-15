(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-EXISTS (err u409))

(define-data-var borrower-counter uint u0)
(define-data-var coaching-counter uint u0)

(define-map borrowers
  { borrower-id: uint }
  { principal-addr: principal, outstanding-balance: uint, status: (string-ascii 20), risk-level: uint }
)

(define-map repayment-plans
  { borrower-id: uint }
  { monthly-amount: uint, months-remaining: uint, last-payment-block: uint, payments-made: uint }
)

(define-map coaching-sessions
  { session-id: uint }
  { borrower-id: uint, counselor: principal, session-date: uint, outcome: (string-ascii 64) }
)

(define-map borrower-outcomes
  { borrower-id: uint }
  { engaged: bool, improved-score: bool, on-track: bool, total-counseling-hours: uint }
)

(define-public (enroll-borrower (borrower-principal principal) (outstanding-balance uint) (risk-level uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> outstanding-balance u0) ERR-INVALID-AMOUNT)
    (let ((borrower-id (var-get borrower-counter)))
      (map-set borrowers
        { borrower-id: borrower-id }
        { principal-addr: borrower-principal, outstanding-balance: outstanding-balance, status: "enrolled", risk-level: risk-level }
      )
      (map-set borrower-outcomes
        { borrower-id: borrower-id }
        { engaged: false, improved-score: false, on-track: false, total-counseling-hours: u0 }
      )
      (var-set borrower-counter (+ borrower-id u1))
      (ok borrower-id)
    )
  )
)

(define-public (create-repayment-plan (borrower-id uint) (monthly-amount uint) (total-months uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? borrowers { borrower-id: borrower-id })) ERR-NOT-FOUND)
    (asserts! (> monthly-amount u0) ERR-INVALID-AMOUNT)
    (map-set repayment-plans
      { borrower-id: borrower-id }
      { monthly-amount: monthly-amount, months-remaining: total-months, last-payment-block: u0, payments-made: u0 }
    )
    (ok true)
  )
)

(define-public (record-counseling-session (borrower-id uint) (counselor-addr principal) (hours-logged uint) (outcome (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? borrowers { borrower-id: borrower-id })) ERR-NOT-FOUND)
    (let ((session-id (var-get coaching-counter)))
      (begin
        (map-set coaching-sessions
          { session-id: session-id }
          { borrower-id: borrower-id, counselor: counselor-addr, session-date: u0, outcome: outcome }
        )
        (let ((outcomes (unwrap! (map-get? borrower-outcomes { borrower-id: borrower-id }) ERR-NOT-FOUND)))
          (map-set borrower-outcomes
            { borrower-id: borrower-id }
            { engaged: true, improved-score: (get improved-score outcomes), on-track: (get on-track outcomes), total-counseling-hours: (+ (get total-counseling-hours outcomes) hours-logged) }
          )
        )
        (var-set coaching-counter (+ session-id u1))
        (ok session-id)
      )
    )
  )
)

(define-public (update-borrower-status (borrower-id uint) (new-status (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (let ((borrower (unwrap! (map-get? borrowers { borrower-id: borrower-id }) ERR-NOT-FOUND)))
      (begin
        (map-set borrowers
          { borrower-id: borrower-id }
          { principal-addr: (get principal-addr borrower), outstanding-balance: (get outstanding-balance borrower), status: new-status, risk-level: (get risk-level borrower) }
        )
        (ok true)
      )
    )
  )
)

(define-public (mark-on-track (borrower-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (let ((outcomes (unwrap! (map-get? borrower-outcomes { borrower-id: borrower-id }) ERR-NOT-FOUND)))
      (map-set borrower-outcomes
        { borrower-id: borrower-id }
        { engaged: (get engaged outcomes), improved-score: (get improved-score outcomes), on-track: true, total-counseling-hours: (get total-counseling-hours outcomes) }
      )
    )
    (ok true)
  )
)

(define-read-only (get-borrower (borrower-id uint))
  (map-get? borrowers { borrower-id: borrower-id })
)

(define-read-only (get-repayment-plan (borrower-id uint))
  (map-get? repayment-plans { borrower-id: borrower-id })
)

(define-read-only (get-borrower-outcomes (borrower-id uint))
  (map-get? borrower-outcomes { borrower-id: borrower-id })
)

