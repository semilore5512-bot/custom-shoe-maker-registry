;; title: custom_shoe_maker_registry
;; version: 1.0.0
;; summary: Smart contract for Custom Shoe Maker Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-makers uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map makers
  { maker-id: uint }
  {
    owner: principal,
    business-name: (string-ascii 100),
    specialty: (string-ascii 50),
    rating: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map maker-addresses
  { address: principal }
  { maker-id: uint }
)

(define-map customer-orders
  { order-id: uint }
  {
    customer: principal,
    maker-id: uint,
    shoe-type: (string-ascii 50),
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-data-var total-orders uint u0)

(define-public (register-maker (business-name (string-ascii 100)) (specialty (string-ascii 50)))
  (let
    ((maker-id (+ (var-get total-makers) u1)))
    (match (map-get? maker-addresses { address: tx-sender })
      existing-maker (err ERR-ALREADY-EXISTS)
      (begin
        (map-set makers
          { maker-id: maker-id }
          {
            owner: tx-sender,
            business-name: business-name,
            specialty: specialty,
            rating: u0,
            created-at: burn-block-height,
            is-active: true
          }
        )
        (map-set maker-addresses
          { address: tx-sender }
          { maker-id: maker-id }
        )
        (var-set total-makers maker-id)
        (ok maker-id)
      )
    )
  )
)

(define-public (update-rating (maker-id uint) (new-rating uint))
  (let
    ((maker (map-get? makers { maker-id: maker-id })))
    (match maker
      maker-data
      (if (is-eq (get owner maker-data) tx-sender)
        (begin
          (map-set makers
            { maker-id: maker-id }
            (merge maker-data { rating: new-rating })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-maker (maker-id uint))
  (let
    ((maker (map-get? makers { maker-id: maker-id })))
    (match maker
      maker-data
      (if (is-eq (get owner maker-data) tx-sender)
        (begin
          (map-set makers
            { maker-id: maker-id }
            (merge maker-data { is-active: false })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (place-order (maker-id uint) (shoe-type (string-ascii 50)))
  (let
    ((order-id (+ (var-get total-orders) u1))
     (maker (map-get? makers { maker-id: maker-id })))
    (match maker
      maker-data
      (if (get is-active maker-data)
        (begin
          (map-set customer-orders
            { order-id: order-id }
            {
              customer: tx-sender,
              maker-id: maker-id,
              shoe-type: shoe-type,
              status: "pending",
              created-at: burn-block-height
            }
          )
          (var-set total-orders order-id)
          (ok order-id)
        )
        (err ERR-INVALID-INPUT)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (complete-order (order-id uint))
  (let
    ((order (map-get? customer-orders { order-id: order-id })))
    (match order
      order-data
      (let ((maker (map-get? makers { maker-id: (get maker-id order-data) })))
        (match maker
          maker-data
          (if (is-eq (get owner maker-data) tx-sender)
            (begin
              (map-set customer-orders
                { order-id: order-id }
                (merge order-data { status: "completed" })
              )
              (ok true)
            )
            (err ERR-UNAUTHORIZED)
          )
          (err ERR-NOT-FOUND)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-maker-info (maker-id uint))
  (map-get? makers { maker-id: maker-id })
)

(define-read-only (get-order-status (order-id uint))
  (map-get? customer-orders { order-id: order-id })
)

(define-read-only (get-maker-by-address (address principal))
  (map-get? maker-addresses { address: address })
)
