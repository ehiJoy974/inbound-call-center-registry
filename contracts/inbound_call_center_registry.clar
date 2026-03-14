;; title: inbound_call_center_registry
;; version: 1.0.0
;; summary: Smart contract for Inbound Call Center Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-centers uint u0)

(define-map call-centers
  { center-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    phone: (string-ascii 20),
    status: (string-ascii 10),
    created-at: uint,
    agent-count: uint
  }
)

(define-map center-agents
  { center-id: uint, agent-id: uint }
  {
    agent-name: (string-ascii 50),
    agent-email: (string-ascii 50),
    agent-status: (string-ascii 10),
    assigned-at: uint
  }
)

(define-map center-by-phone
  { phone: (string-ascii 20) }
  { center-id: uint }
)

(define-read-only (get-center (center-id uint))
  (map-get? call-centers { center-id: center-id })
)

(define-read-only (get-agent (center-id uint) (agent-id uint))
  (map-get? center-agents { center-id: center-id, agent-id: agent-id })
)

(define-read-only (get-center-by-phone (phone (string-ascii 20)))
  (map-get? center-by-phone { phone: phone })
)

(define-public (register-call-center (name (string-ascii 100)) (phone (string-ascii 20)))
  (let
    (
      (center-id (+ (var-get total-centers) u1))
      (existing (map-get? center-by-phone { phone: phone }))
    )
    (if (is-some existing)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set call-centers
          { center-id: center-id }
          {
            name: name,
            owner: tx-sender,
            phone: phone,
            status: "active",
            created-at: burn-block-height,
            agent-count: u0
          }
        )
        (map-set center-by-phone
          { phone: phone }
          { center-id: center-id }
        )
        (var-set total-centers center-id)
        (ok center-id)
      )
    )
  )
)

(define-public (add-agent (center-id uint) (agent-id uint) (agent-name (string-ascii 50)) (agent-email (string-ascii 50)))
  (let
    (
      (center (map-get? call-centers { center-id: center-id }))
    )
    (if (is-none center)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap! center (err ERR-NOT-FOUND)))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set center-agents
            { center-id: center-id, agent-id: agent-id }
            {
              agent-name: agent-name,
              agent-email: agent-email,
              agent-status: "active",
              assigned-at: burn-block-height
            }
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (update-center-status (center-id uint) (new-status (string-ascii 10)))
  (let
    (
      (center (map-get? call-centers { center-id: center-id }))
    )
    (if (is-none center)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap! center (err ERR-NOT-FOUND)))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set call-centers
            { center-id: center-id }
            (merge (unwrap! center (err ERR-NOT-FOUND)) { status: new-status })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (deactivate-agent (center-id uint) (agent-id uint))
  (let
    (
      (center (map-get? call-centers { center-id: center-id }))
      (agent (map-get? center-agents { center-id: center-id, agent-id: agent-id }))
    )
    (if (is-none agent)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap! center (err ERR-NOT-FOUND)))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set center-agents
            { center-id: center-id, agent-id: agent-id }
            (merge (unwrap! agent (err ERR-NOT-FOUND)) { agent-status: "inactive" })
          )
          (ok true)
        )
      )
    )
  )
)
