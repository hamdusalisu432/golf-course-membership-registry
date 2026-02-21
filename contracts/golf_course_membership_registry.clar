;; title: golf_course_membership_registry
;; version: 1.0.0
;; summary: Smart contract for Golf Course Membership Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-TIER u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INSUFFICIENT-BALANCE u402)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-members uint u0)
(define-data-var membership-fee uint u100000000)

(define-map members
  { member-id: principal }
  {
    name: (string-ascii 50),
    tier: (string-ascii 20),
    rounds-played: uint,
    handicap: int,
    join-date: uint,
    active: bool
  }
)

(define-map membership-balance
  { member-id: principal }
  { balance: uint }
)

(define-map tier-rates
  { tier-name: (string-ascii 20) }
  { annual-cost: uint, discount-percentage: uint }
)

(define-read-only (get-member-info (member-id principal))
  (map-get? members { member-id: member-id })
)

(define-read-only (get-member-balance (member-id principal))
  (map-get? membership-balance { member-id: member-id })
)

(define-read-only (get-tier-rate (tier-name (string-ascii 20)))
  (map-get? tier-rates { tier-name: tier-name })
)

(define-public (register-member
  (name (string-ascii 50))
  (tier (string-ascii 20))
  (handicap int)
)
  (let (
    (member-exists (map-get? members { member-id: tx-sender }))
    (tier-info (map-get? tier-rates { tier-name: tier }))
  )
    (if (is-some member-exists)
      (err ERR-ALREADY-EXISTS)
      (if (is-none tier-info)
        (err ERR-INVALID-TIER)
        (begin
          (map-set members
            { member-id: tx-sender }
            {
              name: name,
              tier: tier,
              rounds-played: u0,
              handicap: handicap,
              join-date: burn-block-height,
              active: true
            }
          )
          (map-set membership-balance
            { member-id: tx-sender }
            { balance: u0 }
          )
          (var-set total-members (+ (var-get total-members) u1))
          (ok true)
        )
      )
    )
  )
)

(define-public (record-round-played (member-id principal))
  (let (
    (member (map-get? members { member-id: member-id }))
  )
    (if (is-none member)
      (err ERR-NOT-FOUND)
      (let (
        (current-member (unwrap-panic member))
      )
        (map-set members
          { member-id: member-id }
          (merge current-member { rounds-played: (+ (get rounds-played current-member) u1) })
        )
        (ok true)
      )
    )
  )
)

(define-public (update-handicap (member-id principal) (new-handicap int))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (let (
      (member (map-get? members { member-id: member-id }))
    )
      (if (is-none member)
        (err ERR-NOT-FOUND)
        (let (
          (current-member (unwrap-panic member))
        )
          (map-set members
            { member-id: member-id }
            (merge current-member { handicap: new-handicap })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (add-tier
  (tier-name (string-ascii 20))
  (annual-cost uint)
  (discount-percentage uint)
)
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (begin
      (map-set tier-rates
        { tier-name: tier-name }
        { annual-cost: annual-cost, discount-percentage: discount-percentage }
      )
      (ok true)
    )
  )
)

(define-public (deactivate-membership (member-id principal))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (let (
      (member (map-get? members { member-id: member-id }))
    )
      (if (is-none member)
        (err ERR-NOT-FOUND)
        (let (
          (current-member (unwrap-panic member))
        )
          (map-set members
            { member-id: member-id }
            (merge current-member { active: false })
          )
          (ok true)
        )
      )
    )
  )
)
