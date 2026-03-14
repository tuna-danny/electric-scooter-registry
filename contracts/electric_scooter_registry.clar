;; title: electric_scooter_registry
;; version: 1.0.0
;; summary: Smart contract for Electric Scooter Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-scooters uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map scooters
  { scooter-id: uint }
  {
    owner: principal,
    serial-number: (string-ascii 50),
    status: (string-ascii 20),
    battery-level: uint,
    location-lat: int,
    location-lng: int,
    created-at: uint,
    last-maintenance: uint
  }
)

(define-map scooter-owner-index
  { owner: principal }
  { scooter-ids: (list 100 uint) }
)

(define-map maintenance-records
  { scooter-id: uint, maintenance-id: uint }
  {
    performed-by: principal,
    maintenance-type: (string-ascii 30),
    timestamp: uint,
    notes: (string-ascii 200)
  }
)

(define-read-only (get-scooter (scooter-id uint))
  (map-get? scooters { scooter-id: scooter-id })
)

(define-read-only (get-scooter-count)
  (var-get total-scooters)
)

(define-read-only (get-owner-scooters (owner principal))
  (map-get? scooter-owner-index { owner: owner })
)

(define-public (register-scooter
  (serial-number (string-ascii 50))
  (location-lat int)
  (location-lng int)
)
  (let
    (
      (scooter-id (+ (var-get total-scooters) u1))
    )
    (map-set scooters
      { scooter-id: scooter-id }
      {
        owner: tx-sender,
        serial-number: serial-number,
        status: "active",
        battery-level: u100,
        location-lat: location-lat,
        location-lng: location-lng,
        created-at: burn-block-height,
        last-maintenance: burn-block-height
      }
    )
    (var-set total-scooters scooter-id)
    (ok scooter-id)
  )
)

(define-public (update-scooter-status
  (scooter-id uint)
  (new-status (string-ascii 20))
)
  (let
    (
      (scooter (map-get? scooters { scooter-id: scooter-id }))
    )
    (if (is-none scooter)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap! scooter (err ERR-NOT-FOUND))) tx-sender))
        (err ERR-UNAUTHORIZED)
        (ok (map-set scooters
          { scooter-id: scooter-id }
          (merge (unwrap! scooter (err ERR-NOT-FOUND)) { status: new-status })
        ))
      )
    )
  )
)

(define-public (update-battery-and-location
  (scooter-id uint)
  (battery-level uint)
  (location-lat int)
  (location-lng int)
)
  (let
    (
      (scooter (map-get? scooters { scooter-id: scooter-id }))
    )
    (if (is-none scooter)
      (err ERR-NOT-FOUND)
      (if (> battery-level u100)
        (err ERR-INVALID-INPUT)
        (ok (map-set scooters
          { scooter-id: scooter-id }
          (merge (unwrap! scooter (err ERR-NOT-FOUND)) {
            battery-level: battery-level,
            location-lat: location-lat,
            location-lng: location-lng
          })
        ))
      )
    )
  )
)

(define-public (log-maintenance
  (scooter-id uint)
  (maintenance-type (string-ascii 30))
  (notes (string-ascii 200))
)
  (let
    (
      (scooter (map-get? scooters { scooter-id: scooter-id }))
      (maintenance-id u1)
    )
    (if (is-none scooter)
      (err ERR-NOT-FOUND)
      (ok (map-set maintenance-records
        { scooter-id: scooter-id, maintenance-id: maintenance-id }
        {
          performed-by: tx-sender,
          maintenance-type: maintenance-type,
          timestamp: burn-block-height,
          notes: notes
        }
      ))
    )
  )
)
