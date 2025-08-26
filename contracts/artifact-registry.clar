;; Artifact Registry Contract
;; Manages artifact registration, authentication, and basic metadata

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ARTIFACT-NOT-FOUND (err u101))
(define-constant ERR-ARTIFACT-EXISTS (err u102))
(define-constant ERR-INVALID-INPUT (err u103))
(define-constant ERR-NOT-CURATOR (err u104))

;; Data Variables
(define-data-var next-artifact-id uint u1)

;; Data Maps
(define-map artifacts
  { artifact-id: uint }
  {
    title: (string-ascii 200),
    description: (string-ascii 1000),
    creator: (string-ascii 100),
    creation-date: (string-ascii 50),
    acquisition-date: uint,
    acquisition-method: (string-ascii 100),
    current-location: (string-ascii 200),
    status: (string-ascii 50),
    authenticated: bool,
    curator: principal,
    registered-at: uint
  }
)

(define-map curators
  { curator: principal }
  { authorized: bool, institution: (string-ascii 200) }
)

(define-map artifact-owners
  { artifact-id: uint }
  { owner: principal }
)

;; Authorization Functions
(define-public (authorize-curator (curator principal) (institution (string-ascii 200)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set curators { curator: curator } { authorized: true, institution: institution }))
  )
)

(define-public (revoke-curator (curator principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set curators { curator: curator } { authorized: false, institution: "" }))
  )
)

;; Artifact Management Functions
(define-public (register-artifact
  (title (string-ascii 200))
  (description (string-ascii 1000))
  (creator (string-ascii 100))
  (creation-date (string-ascii 50))
  (acquisition-method (string-ascii 100))
  (current-location (string-ascii 200)))
  (let
    (
      (artifact-id (var-get next-artifact-id))
      (curator-info (map-get? curators { curator: tx-sender }))
    )
    (asserts! (is-some curator-info) ERR-NOT-CURATOR)
    (asserts! (get authorized (unwrap-panic curator-info)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)

    (map-set artifacts
      { artifact-id: artifact-id }
      {
        title: title,
        description: description,
        creator: creator,
        creation-date: creation-date,
        acquisition-date: block-height,
        acquisition-method: acquisition-method,
        current-location: current-location,
        status: "active",
        authenticated: false,
        curator: tx-sender,
        registered-at: block-height
      }
    )

    (map-set artifact-owners
      { artifact-id: artifact-id }
      { owner: tx-sender }
    )

    (var-set next-artifact-id (+ artifact-id u1))
    (ok artifact-id)
  )
)

(define-public (authenticate-artifact (artifact-id uint))
  (let
    (
      (artifact (map-get? artifacts { artifact-id: artifact-id }))
      (curator-info (map-get? curators { curator: tx-sender }))
    )
    (asserts! (is-some artifact) ERR-ARTIFACT-NOT-FOUND)
    (asserts! (is-some curator-info) ERR-NOT-CURATOR)
    (asserts! (get authorized (unwrap-panic curator-info)) ERR-NOT-AUTHORIZED)

    (map-set artifacts
      { artifact-id: artifact-id }
      (merge (unwrap-panic artifact) { authenticated: true })
    )
    (ok true)
  )
)

(define-public (update-artifact-location (artifact-id uint) (new-location (string-ascii 200)))
  (let
    (
      (artifact (map-get? artifacts { artifact-id: artifact-id }))
      (curator-info (map-get? curators { curator: tx-sender }))
    )
    (asserts! (is-some artifact) ERR-ARTIFACT-NOT-FOUND)
    (asserts! (is-some curator-info) ERR-NOT-CURATOR)
    (asserts! (get authorized (unwrap-panic curator-info)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len new-location) u0) ERR-INVALID-INPUT)

    (map-set artifacts
      { artifact-id: artifact-id }
      (merge (unwrap-panic artifact) { current-location: new-location })
    )
    (ok true)
  )
)

(define-public (update-artifact-status (artifact-id uint) (new-status (string-ascii 50)))
  (let
    (
      (artifact (map-get? artifacts { artifact-id: artifact-id }))
      (curator-info (map-get? curators { curator: tx-sender }))
    )
    (asserts! (is-some artifact) ERR-ARTIFACT-NOT-FOUND)
    (asserts! (is-some curator-info) ERR-NOT-CURATOR)
    (asserts! (get authorized (unwrap-panic curator-info)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len new-status) u0) ERR-INVALID-INPUT)

    (map-set artifacts
      { artifact-id: artifact-id }
      (merge (unwrap-panic artifact) { status: new-status })
    )
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-artifact (artifact-id uint))
  (map-get? artifacts { artifact-id: artifact-id })
)

(define-read-only (get-artifact-owner (artifact-id uint))
  (map-get? artifact-owners { artifact-id: artifact-id })
)

(define-read-only (is-curator (curator principal))
  (match (map-get? curators { curator: curator })
    curator-info (get authorized curator-info)
    false
  )
)

(define-read-only (get-curator-info (curator principal))
  (map-get? curators { curator: curator })
)

(define-read-only (get-next-artifact-id)
  (var-get next-artifact-id)
)

(define-read-only (is-artifact-authenticated (artifact-id uint))
  (match (map-get? artifacts { artifact-id: artifact-id })
    artifact (get authenticated artifact)
    false
  )
)
