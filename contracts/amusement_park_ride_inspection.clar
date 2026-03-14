;; title: amusement_park_ride_inspection
;; version: 1.0.0
;; summary: Smart contract for Amusement Park Ride Inspection

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-ALREADY-INSPECTED u409)

(define-data-var next-ride-id uint u0)
(define-data-var next-inspection-id uint u0)

(define-map rides
  { ride-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    owner: principal,
    created-at: uint,
    status: (string-ascii 20)
  }
)

(define-map inspections
  { inspection-id: uint }
  {
    ride-id: uint,
    inspector: principal,
    inspection-date: uint,
    result: (string-ascii 20),
    notes: (string-ascii 500)
  }
)

(define-map ride-inspectors
  { ride-id: uint, inspector: principal }
  { authorized: bool }
)

(define-public (register-ride (name (string-ascii 100)) (location (string-ascii 100)))
  (let
    (
      (ride-id (var-get next-ride-id))
    )
    (map-set rides
      { ride-id: ride-id }
      {
        name: name,
        location: location,
        owner: tx-sender,
        created-at: burn-block-height,
        status: "pending"
      }
    )
    (var-set next-ride-id (+ ride-id u1))
    (ok ride-id)
  )
)

(define-public (authorize-inspector (ride-id uint) (inspector principal))
  (let
    (
      (ride (map-get? rides { ride-id: ride-id }))
    )
    (if (is-none ride)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap-panic ride))))
        (err ERR-UNAUTHORIZED)
        (ok (map-set ride-inspectors
          { ride-id: ride-id, inspector: inspector }
          { authorized: true }
        ))
      )
    )
  )
)

(define-public (submit-inspection (ride-id uint) (result (string-ascii 20)) (notes (string-ascii 500)))
  (let
    (
      (ride (map-get? rides { ride-id: ride-id }))
      (authorized (map-get? ride-inspectors { ride-id: ride-id, inspector: tx-sender }))
      (inspection-id (var-get next-inspection-id))
    )
    (if (is-none ride)
      (err ERR-NOT-FOUND)
      (if (is-none authorized)
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set inspections
            { inspection-id: inspection-id }
            {
              ride-id: ride-id,
              inspector: tx-sender,
              inspection-date: burn-block-height,
              result: result,
              notes: notes
            }
          )
          (var-set next-inspection-id (+ inspection-id u1))
          (map-set rides
            { ride-id: ride-id }
            (merge (unwrap-panic ride) { status: result })
          )
          (ok inspection-id)
        )
      )
    )
  )
)

(define-read-only (get-ride (ride-id uint))
  (map-get? rides { ride-id: ride-id })
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? inspections { inspection-id: inspection-id })
)

(define-read-only (get-ride-status (ride-id uint))
  (let
    (
      (ride (map-get? rides { ride-id: ride-id }))
    )
    (if (is-none ride)
      (err ERR-NOT-FOUND)
      (ok (get status (unwrap-panic ride)))
    )
  )
)
