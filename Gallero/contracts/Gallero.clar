;; Gallero - Digital Art Collection Management Smart Contract
;; A comprehensive digital art collection system for Stacks blockchain

;; Constants
(define-constant GALLERY-CURATOR tx-sender)
(define-constant ERR-CURATOR-ONLY (err u200))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u201))
(define-constant ERR-COLLECTION-NOT-FOUND (err u202))
(define-constant ERR-ARTWORK-NOT-FOUND (err u203))
(define-constant ERR-INSUFFICIENT-INVENTORY (err u204))
(define-constant ERR-INVALID-QUANTITY (err u205))
(define-constant ERR-COLLECTION-EXISTS (err u206))
(define-constant ERR-INVALID-RATIO (err u207))
(define-constant ERR-ARTWORK-EXISTS (err u208))

;; Data Variables
(define-data-var next-collection-id uint u1)
(define-data-var next-artwork-id uint u1)
(define-data-var gallery-commission uint u350) ;; 3.5% in basis points (10000 = 100%)

;; Data Maps
(define-map art-collections 
  { collection-id: uint }
  {
    curator: principal,
    title: (string-ascii 64),
    theme: (string-ascii 256),
    total-pieces: uint,
    established-at: uint,
    is-exhibited: bool
  }
)

(define-map collection-artworks
  { collection-id: uint, artwork-id: uint }
  {
    piece-name: (string-ascii 12),
    artist-name: (string-ascii 64),
    edition-size: uint,
    allocation-ratio: uint,
    market-value: uint,
    last-appraised: uint
  }
)

(define-map curator-collections
  { curator: principal }
  { collection-ids: (list 100 uint) }
)

(define-map artwork-registry
  { artwork-id: uint }
  {
    piece-code: (string-ascii 12),
    full-title: (string-ascii 64),
    creator-address: (optional principal),
    is-original: bool,
    rarity-level: uint
  }
)

(define-map collection-privileges
  { collection-id: uint, visitor: principal }
  { can-browse: bool, can-acquire: bool, can-curate: bool }
)

;; Public Functions

;; Establish a new art collection
(define-public (establish-collection (title (string-ascii 64)) (theme (string-ascii 256)))
  (let
    (
      (collection-id (var-get next-collection-id))
      (current-curator tx-sender)
    )
    (asserts! (> (len title) u0) ERR-INVALID-QUANTITY)
    (asserts! (is-none (map-get? art-collections { collection-id: collection-id })) ERR-COLLECTION-EXISTS)
    
    ;; Create collection
    (map-set art-collections
      { collection-id: collection-id }
      {
        curator: current-curator,
        title: title,
        theme: theme,
        total-pieces: u0,
        established-at: stacks-block-height,
        is-exhibited: true
      }
    )
    
    ;; Update curator collections
    (match (map-get? curator-collections { curator: current-curator })
      existing-collections 
        (map-set curator-collections
          { curator: current-curator }
          { collection-ids: (unwrap! (as-max-len? (append (get collection-ids existing-collections) collection-id) u100) ERR-INVALID-QUANTITY) }
        )
      (map-set curator-collections
        { curator: current-curator }
        { collection-ids: (list collection-id) }
      )
    )
    
    ;; Increment collection ID
    (var-set next-collection-id (+ collection-id u1))
    
    (ok collection-id)
  )
)

;; Add artwork to collection
(define-public (add-artwork-to-collection 
  (collection-id uint) 
  (piece-name (string-ascii 12))
  (artist-name (string-ascii 64))
  (edition-size uint)
  (allocation-ratio uint)
)
  (let
    (
      (artwork-id (var-get next-artwork-id))
      (collection (unwrap! (map-get? art-collections { collection-id: collection-id }) ERR-COLLECTION-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get curator collection)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> edition-size u0) ERR-INVALID-QUANTITY)
    (asserts! (<= allocation-ratio u10000) ERR-INVALID-RATIO)
    (asserts! (get is-exhibited collection) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Add artwork to collection
    (map-set collection-artworks
      { collection-id: collection-id, artwork-id: artwork-id }
      {
        piece-name: piece-name,
        artist-name: artist-name,
        edition-size: edition-size,
        allocation-ratio: allocation-ratio,
        market-value: edition-size,
        last-appraised: stacks-block-height
      }
    )
    
    ;; Update collection total pieces
    (map-set art-collections
      { collection-id: collection-id }
      (merge collection { total-pieces: (+ (get total-pieces collection) edition-size) })
    )
    
    ;; Increment artwork ID
    (var-set next-artwork-id (+ artwork-id u1))
    
    (ok artwork-id)
  )
)

;; Update artwork edition size in collection
(define-public (update-edition-size (collection-id uint) (artwork-id uint) (new-size uint))
  (let
    (
      (collection (unwrap! (map-get? art-collections { collection-id: collection-id }) ERR-COLLECTION-NOT-FOUND))
      (artwork (unwrap! (map-get? collection-artworks { collection-id: collection-id, artwork-id: artwork-id }) ERR-ARTWORK-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get curator collection)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> new-size u0) ERR-INVALID-QUANTITY)
    (asserts! (get is-exhibited collection) ERR-UNAUTHORIZED-ACCESS)
    
    (let
      (
        (old-size (get edition-size artwork))
        (size-difference (if (> new-size old-size) 
                         (- new-size old-size) 
                         (- old-size new-size)))
        (new-total-pieces (if (> new-size old-size)
                          (+ (get total-pieces collection) size-difference)
                          (- (get total-pieces collection) size-difference)))
      )
      
      ;; Update artwork
      (map-set collection-artworks
        { collection-id: collection-id, artwork-id: artwork-id }
        (merge artwork { 
          edition-size: new-size, 
          market-value: new-size,
          last-appraised: stacks-block-height 
        })
      )
      
      ;; Update collection total pieces
      (map-set art-collections
        { collection-id: collection-id }
        (merge collection { total-pieces: new-total-pieces })
      )
      
      (ok true)
    )
  )
)

;; Remove artwork from collection
(define-public (remove-artwork-from-collection (collection-id uint) (artwork-id uint))
  (let
    (
      (collection (unwrap! (map-get? art-collections { collection-id: collection-id }) ERR-COLLECTION-NOT-FOUND))
      (artwork (unwrap! (map-get? collection-artworks { collection-id: collection-id, artwork-id: artwork-id }) ERR-ARTWORK-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get curator collection)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get is-exhibited collection) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Remove artwork
    (map-delete collection-artworks { collection-id: collection-id, artwork-id: artwork-id })
    
    ;; Update collection total pieces
    (map-set art-collections
      { collection-id: collection-id }
      (merge collection { total-pieces: (- (get total-pieces collection) (get market-value artwork)) })
    )
    
    (ok true)
  )
)

;; Set collection privileges
(define-public (set-collection-privileges 
  (collection-id uint) 
  (visitor principal) 
  (can-browse bool) 
  (can-acquire bool) 
  (can-curate bool)
)
  (let
    (
      (collection (unwrap! (map-get? art-collections { collection-id: collection-id }) ERR-COLLECTION-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get curator collection)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set collection-privileges
      { collection-id: collection-id, visitor: visitor }
      { can-browse: can-browse, can-acquire: can-acquire, can-curate: can-curate }
    )
    
    (ok true)
  )
)

;; Close exhibition
(define-public (close-exhibition (collection-id uint))
  (let
    (
      (collection (unwrap! (map-get? art-collections { collection-id: collection-id }) ERR-COLLECTION-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get curator collection)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set art-collections
      { collection-id: collection-id }
      (merge collection { is-exhibited: false })
    )
    
    (ok true)
  )
)

;; Reopen exhibition
(define-public (reopen-exhibition (collection-id uint))
  (let
    (
      (collection (unwrap! (map-get? art-collections { collection-id: collection-id }) ERR-COLLECTION-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get curator collection)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set art-collections
      { collection-id: collection-id }
      (merge collection { is-exhibited: true })
    )
    
    (ok true)
  )
)

;; Admin function to update gallery commission
(define-public (set-gallery-commission (new-commission uint))
  (begin
    (asserts! (is-eq tx-sender GALLERY-CURATOR) ERR-CURATOR-ONLY)
    (asserts! (<= new-commission u1000) ERR-INVALID-RATIO) ;; Max 10%
    (var-set gallery-commission new-commission)
    (ok true)
  )
)

;; Read-only Functions

;; Get collection details
(define-read-only (get-collection (collection-id uint))
  (map-get? art-collections { collection-id: collection-id })
)

;; Get collection artwork
(define-read-only (get-collection-artwork (collection-id uint) (artwork-id uint))
  (map-get? collection-artworks { collection-id: collection-id, artwork-id: artwork-id })
)

;; Get curator collections
(define-read-only (get-curator-collections (curator principal))
  (map-get? curator-collections { curator: curator })
)

;; Get collection privileges
(define-read-only (get-collection-privileges (collection-id uint) (visitor principal))
  (map-get? collection-privileges { collection-id: collection-id, visitor: visitor })
)

;; Check if visitor can access collection
(define-read-only (can-access-collection (collection-id uint) (visitor principal))
  (match (map-get? art-collections { collection-id: collection-id })
    collection
      (if (is-eq visitor (get curator collection))
        (ok true)
        (match (map-get? collection-privileges { collection-id: collection-id, visitor: visitor })
          privileges (ok (get can-browse privileges))
          (ok false)
        )
      )
    ERR-COLLECTION-NOT-FOUND
  )
)

;; Get gallery commission
(define-read-only (get-gallery-commission)
  (var-get gallery-commission)
)

;; Get next collection ID
(define-read-only (get-next-collection-id)
  (var-get next-collection-id)
)

;; Get next artwork ID
(define-read-only (get-next-artwork-id)
  (var-get next-artwork-id)
)

;; Get gallery curator
(define-read-only (get-gallery-curator)
  GALLERY-CURATOR
)