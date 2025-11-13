;; title: playlist-name-creativity-exhaustion
;; version: 1.0.0
;; summary: Tracks the descent from creative playlist names to generic numbered titles
;; description: This contract monitors playlist naming patterns over time, documenting
;;              the journey from thematic, creative names to "Untitled Playlist 8"

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-NAME (err u101))
(define-constant ERR-PLAYLIST-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-NUMBER (err u104))

;; Constants for creativity scoring
(define-constant CREATIVITY-HIGH u100)
(define-constant CREATIVITY-MEDIUM u50)
(define-constant CREATIVITY-LOW u10)
(define-constant CREATIVITY-NONE u0)

;; Data variables
(define-data-var total-playlists uint u0)
(define-data-var total-untitled uint u0)
(define-data-var global-creativity-score uint u100)

;; Data structures
(define-map playlists
    { playlist-id: uint }
    {
        owner: principal,
        name: (string-ascii 100),
        creativity-score: uint,
        is-untitled: bool,
        untitled-number: uint,
        created-at: uint,
        updated-at: uint
    }
)

(define-map user-stats
    { user: principal }
    {
        total-playlists: uint,
        untitled-count: uint,
        average-creativity: uint,
        lowest-score: uint,
        highest-score: uint,
        creativity-decay-rate: uint
    }
)

(define-map playlist-history
    { user: principal, index: uint }
    {
        playlist-id: uint,
        timestamp: uint
    }
)

;; Private functions
(define-private (calculate-creativity-score (name (string-ascii 100)))
    (let
        (
            (name-length (len name))
            (has-untitled (is-some (index-of? (unwrap-panic (as-max-len? name u100)) "U")))
        )
        (if has-untitled
            CREATIVITY-NONE
            (if (> name-length u50)
                CREATIVITY-HIGH
                (if (> name-length u20)
                    CREATIVITY-MEDIUM
                    CREATIVITY-LOW
                )
            )
        )
    )
)

(define-private (is-untitled-format (name (string-ascii 100)))
    (is-some (index-of? (unwrap-panic (as-max-len? name u100)) "U"))
)

(define-private (extract-untitled-number (name (string-ascii 100)))
    (if (is-untitled-format name)
        (let
            (
                (parts (unwrap-panic (index-of? name " ")))
            )
            u1
        )
        u0
    )
)

(define-private (update-user-statistics (user principal) (creativity uint))
    (let
        (
            (current-stats (default-to
                {
                    total-playlists: u0,
                    untitled-count: u0,
                    average-creativity: u100,
                    lowest-score: u100,
                    highest-score: u0,
                    creativity-decay-rate: u0
                }
                (map-get? user-stats { user: user })
            ))
            (new-total (+ (get total-playlists current-stats) u1))
            (new-average (/ (+ (* (get average-creativity current-stats) (get total-playlists current-stats)) creativity) new-total))
        )
        (map-set user-stats
            { user: user }
            {
                total-playlists: new-total,
                untitled-count: (get untitled-count current-stats),
                average-creativity: new-average,
                lowest-score: (if (< creativity (get lowest-score current-stats)) creativity (get lowest-score current-stats)),
                highest-score: (if (> creativity (get highest-score current-stats)) creativity (get highest-score current-stats)),
                creativity-decay-rate: (if (> (get average-creativity current-stats) new-average)
                    (+ (get creativity-decay-rate current-stats) u1)
                    (get creativity-decay-rate current-stats)
                )
            }
        )
    )
)

(define-private (increment-untitled-count (user principal))
    (let
        (
            (current-stats (unwrap-panic (map-get? user-stats { user: user })))
        )
        (map-set user-stats
            { user: user }
            (merge current-stats { untitled-count: (+ (get untitled-count current-stats) u1) })
        )
    )
)

;; Public functions
(define-public (create-playlist (name (string-ascii 100)))
    (let
        (
            (playlist-id (+ (var-get total-playlists) u1))
            (creativity (calculate-creativity-score name))
            (is-untitled (is-untitled-format name))
            (untitled-num (if is-untitled (extract-untitled-number name) u0))
        )
        (asserts! (> (len name) u0) ERR-INVALID-NAME)
        (asserts! (is-none (map-get? playlists { playlist-id: playlist-id })) ERR-ALREADY-EXISTS)
        
        (map-set playlists
            { playlist-id: playlist-id }
            {
                owner: tx-sender,
                name: name,
                creativity-score: creativity,
                is-untitled: is-untitled,
                untitled-number: untitled-num,
                created-at: stacks-block-height,
                updated-at: stacks-block-height
            }
        )
        
        (update-user-statistics tx-sender creativity)
        
        (if is-untitled
            (begin
                (var-set total-untitled (+ (var-get total-untitled) u1))
                (increment-untitled-count tx-sender)
            )
            true
        )
        
        (var-set total-playlists playlist-id)
        (ok playlist-id)
    )
)

(define-public (rename-playlist (playlist-id uint) (new-name (string-ascii 100)))
    (let
        (
            (playlist (unwrap! (map-get? playlists { playlist-id: playlist-id }) ERR-PLAYLIST-NOT-FOUND))
            (new-creativity (calculate-creativity-score new-name))
            (is-untitled (is-untitled-format new-name))
            (untitled-num (if is-untitled (extract-untitled-number new-name) u0))
        )
        (asserts! (is-eq (get owner playlist) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> (len new-name) u0) ERR-INVALID-NAME)
        
        (map-set playlists
            { playlist-id: playlist-id }
            (merge playlist
                {
                    name: new-name,
                    creativity-score: new-creativity,
                    is-untitled: is-untitled,
                    untitled-number: untitled-num,
                    updated-at: stacks-block-height
                }
            )
        )
        
        (if (and is-untitled (not (get is-untitled playlist)))
            (begin
                (var-set total-untitled (+ (var-get total-untitled) u1))
                (increment-untitled-count tx-sender)
            )
            true
        )
        
        (ok true)
    )
)

(define-public (delete-playlist (playlist-id uint))
    (let
        (
            (playlist (unwrap! (map-get? playlists { playlist-id: playlist-id }) ERR-PLAYLIST-NOT-FOUND))
        )
        (asserts! (is-eq (get owner playlist) tx-sender) ERR-NOT-AUTHORIZED)
        
        (map-delete playlists { playlist-id: playlist-id })
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-playlist (playlist-id uint))
    (ok (map-get? playlists { playlist-id: playlist-id }))
)

(define-read-only (get-user-stats (user principal))
    (ok (map-get? user-stats { user: user }))
)

(define-read-only (get-creativity-score (name (string-ascii 100)))
    (ok (calculate-creativity-score name))
)

(define-read-only (get-total-playlists)
    (ok (var-get total-playlists))
)

(define-read-only (get-total-untitled)
    (ok (var-get total-untitled))
)

(define-read-only (get-global-creativity-score)
    (ok (var-get global-creativity-score))
)

(define-read-only (calculate-creativity-decay (user principal))
    (let
        (
            (stats (unwrap! (map-get? user-stats { user: user }) ERR-PLAYLIST-NOT-FOUND))
            (total (get total-playlists stats))
            (untitled (get untitled-count stats))
        )
        (ok (if (> total u0)
            (/ (* untitled u100) total)
            u0
        ))
    )
)

(define-read-only (is-creativity-exhausted (user principal))
    (let
        (
            (decay-rate (unwrap! (calculate-creativity-decay user) ERR-PLAYLIST-NOT-FOUND))
        )
        (ok (>= decay-rate u50))
    )
)


