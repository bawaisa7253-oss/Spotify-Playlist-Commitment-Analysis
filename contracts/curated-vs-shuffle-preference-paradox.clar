;; title: curated-vs-shuffle-preference-paradox
;; version: 1.0.0
;; summary: Questions why you organized if you only shuffle
;; description: Analyzes the contradiction between playlist organization efforts
;;              and actual playback behavior (shuffle mode usage)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-SESSION-NOT-FOUND (err u201))
(define-constant ERR-INVALID-DURATION (err u202))
(define-constant ERR-USER-NOT-FOUND (err u203))
(define-constant ERR-INVALID-INPUT (err u204))

;; Constants for paradox calculation
(define-constant PARADOX-THRESHOLD u75)
(define-constant MAX-PLAYLIST-COUNT u200)
(define-constant SESSIONS-FOR-ANALYSIS u10)

;; Data variables
(define-data-var total-sessions uint u0)
(define-data-var total-shuffle-sessions uint u0)
(define-data-var global-paradox-score uint u0)

;; Data structures
(define-map listening-sessions
    { session-id: uint }
    {
        user: principal,
        shuffle-enabled: bool,
        playlist-count: uint,
        duration-minutes: uint,
        songs-played: uint,
        timestamp: uint
    }
)

(define-map user-behavior
    { user: principal }
    {
        total-sessions: uint,
        shuffle-sessions: uint,
        curated-sessions: uint,
        total-playlists-created: uint,
        average-playlist-size: uint,
        paradox-score: uint,
        is-paradoxical: bool
    }
)

(define-map curation-efforts
    { user: principal }
    {
        playlists-organized: uint,
        time-spent-organizing: uint,
        playlist-edits: uint,
        song-arrangements: uint,
        last-curation: uint
    }
)

(define-map session-history
    { user: principal, session-index: uint }
    {
        session-id: uint,
        shuffle-used: bool
    }
)

;; Private functions
(define-private (calculate-paradox-score-internal 
    (shuffle-sessions uint) 
    (total-sessions-count uint) 
    (playlists-created uint))
    (if (is-eq total-sessions-count u0)
        u0
        (let
            (
                (shuffle-ratio (/ (* shuffle-sessions u100) total-sessions-count))
                (curation-effort (if (> playlists-created u10) u100 (* playlists-created u10)))
            )
            (if (and (>= shuffle-ratio u50) (>= curation-effort u50))
                (/ (+ shuffle-ratio curation-effort) u2)
                (if (>= shuffle-ratio u50)
                    shuffle-ratio
                    u0
                )
            )
        )
    )
)

(define-private (is-behavior-paradoxical (paradox-score uint))
    (>= paradox-score PARADOX-THRESHOLD)
)

(define-private (update-behavior-stats 
    (user principal) 
    (shuffle-enabled bool) 
    (playlist-count uint))
    (let
        (
            (current-behavior (default-to
                {
                    total-sessions: u0,
                    shuffle-sessions: u0,
                    curated-sessions: u0,
                    total-playlists-created: playlist-count,
                    average-playlist-size: u0,
                    paradox-score: u0,
                    is-paradoxical: false
                }
                (map-get? user-behavior { user: user })
            ))
            (new-total-sessions (+ (get total-sessions current-behavior) u1))
            (new-shuffle-sessions (if shuffle-enabled 
                (+ (get shuffle-sessions current-behavior) u1) 
                (get shuffle-sessions current-behavior)))
            (new-curated-sessions (if shuffle-enabled
                (get curated-sessions current-behavior)
                (+ (get curated-sessions current-behavior) u1)))
        )
        (let
            (
                (new-paradox-score (calculate-paradox-score-internal 
                    new-shuffle-sessions 
                    new-total-sessions 
                    playlist-count))
            )
            (map-set user-behavior
                { user: user }
                {
                    total-sessions: new-total-sessions,
                    shuffle-sessions: new-shuffle-sessions,
                    curated-sessions: new-curated-sessions,
                    total-playlists-created: playlist-count,
                    average-playlist-size: (get average-playlist-size current-behavior),
                    paradox-score: new-paradox-score,
                    is-paradoxical: (is-behavior-paradoxical new-paradox-score)
                }
            )
            new-paradox-score
        )
    )
)

(define-private (record-session-history (user principal) (session-id uint) (shuffle-used bool))
    (let
        (
            (current-behavior (unwrap-panic (map-get? user-behavior { user: user })))
            (session-index (get total-sessions current-behavior))
        )
        (map-set session-history
            { user: user, session-index: session-index }
            {
                session-id: session-id,
                shuffle-used: shuffle-used
            }
        )
    )
)

;; Public functions
(define-public (log-listening-session 
    (shuffle-enabled bool) 
    (playlist-count uint) 
    (duration-minutes uint) 
    (songs-played uint))
    (let
        (
            (session-id (+ (var-get total-sessions) u1))
        )
        (asserts! (> duration-minutes u0) ERR-INVALID-DURATION)
        (asserts! (> songs-played u0) ERR-INVALID-INPUT)
        
        (map-set listening-sessions
            { session-id: session-id }
            {
                user: tx-sender,
                shuffle-enabled: shuffle-enabled,
                playlist-count: playlist-count,
                duration-minutes: duration-minutes,
                songs-played: songs-played,
                timestamp: stacks-block-height
            }
        )
        
        (update-behavior-stats tx-sender shuffle-enabled playlist-count)
        (record-session-history tx-sender session-id shuffle-enabled)
        
        (var-set total-sessions session-id)
        
        (if shuffle-enabled
            (var-set total-shuffle-sessions (+ (var-get total-shuffle-sessions) u1))
            true
        )
        
        (ok session-id)
    )
)

(define-public (record-curation-effort 
    (playlists-organized uint) 
    (time-spent-minutes uint) 
    (edits uint))
    (let
        (
            (current-effort (default-to
                {
                    playlists-organized: u0,
                    time-spent-organizing: u0,
                    playlist-edits: u0,
                    song-arrangements: u0,
                    last-curation: u0
                }
                (map-get? curation-efforts { user: tx-sender })
            ))
        )
        (asserts! (> playlists-organized u0) ERR-INVALID-INPUT)
        
        (map-set curation-efforts
            { user: tx-sender }
            {
                playlists-organized: (+ (get playlists-organized current-effort) playlists-organized),
                time-spent-organizing: (+ (get time-spent-organizing current-effort) time-spent-minutes),
                playlist-edits: (+ (get playlist-edits current-effort) edits),
                song-arrangements: (+ (get song-arrangements current-effort) u1),
                last-curation: stacks-block-height
            }
        )
        
        (ok true)
    )
)

(define-public (update-playlist-count (new-count uint))
    (let
        (
            (current-behavior (unwrap! (map-get? user-behavior { user: tx-sender }) ERR-USER-NOT-FOUND))
        )
        (map-set user-behavior
            { user: tx-sender }
            (merge current-behavior { total-playlists-created: new-count })
        )
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-session (session-id uint))
    (ok (map-get? listening-sessions { session-id: session-id }))
)

(define-read-only (get-user-behavior (user principal))
    (ok (map-get? user-behavior { user: user }))
)

(define-read-only (get-curation-efforts (user principal))
    (ok (map-get? curation-efforts { user: user }))
)

(define-read-only (get-total-sessions)
    (ok (var-get total-sessions))
)

(define-read-only (get-total-shuffle-sessions)
    (ok (var-get total-shuffle-sessions))
)

(define-read-only (calculate-user-paradox (user principal))
    (let
        (
            (behavior (unwrap! (map-get? user-behavior { user: user }) ERR-USER-NOT-FOUND))
            (efforts (default-to
                {
                    playlists-organized: u0,
                    time-spent-organizing: u0,
                    playlist-edits: u0,
                    song-arrangements: u0,
                    last-curation: u0
                }
                (map-get? curation-efforts { user: user })
            ))
        )
        (ok {
            paradox-score: (get paradox-score behavior),
            is-paradoxical: (get is-paradoxical behavior),
            shuffle-ratio: (if (> (get total-sessions behavior) u0)
                (/ (* (get shuffle-sessions behavior) u100) (get total-sessions behavior))
                u0
            ),
            curation-time: (get time-spent-organizing efforts)
        })
    )
)

(define-read-only (is-user-paradoxical (user principal))
    (let
        (
            (behavior (unwrap! (map-get? user-behavior { user: user }) ERR-USER-NOT-FOUND))
        )
        (ok (get is-paradoxical behavior))
    )
)

(define-read-only (get-shuffle-preference-ratio (user principal))
    (let
        (
            (behavior (unwrap! (map-get? user-behavior { user: user }) ERR-USER-NOT-FOUND))
            (total (get total-sessions behavior))
            (shuffle (get shuffle-sessions behavior))
        )
        (ok (if (> total u0)
            (/ (* shuffle u100) total)
            u0
        ))
    )
)

(define-read-only (get-global-paradox-rate)
    (ok (if (> (var-get total-sessions) u0)
        (/ (* (var-get total-shuffle-sessions) u100) (var-get total-sessions))
        u0
    ))
)


