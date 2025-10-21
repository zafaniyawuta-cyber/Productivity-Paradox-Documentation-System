;; Notification Silencer Fatigue Monitor
;; Tracks notification dismissals and measures psychological fatigue impact

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u200))
(define-constant err-invalid-hour (err u201))
(define-constant err-invalid-source (err u202))
(define-constant err-record-not-found (err u203))
(define-constant err-future-date (err u204))
(define-constant err-source-too-long (err u205))

(define-constant base-fatigue-score u1)
(define-constant morning-multiplier u25) ;; 2.5x represented as u25 (divide by 10)
(define-constant volume-threshold u47)
(define-constant volume-multiplier u15) ;; 1.5x represented as u15 (divide by 10)
(define-constant morning-cutoff-hour u9)
(define-constant max-source-length u50)

;; Data Variables
(define-data-var total-dismissals uint u0)
(define-data-var total-fatigue-score uint u0)
(define-data-var highest-daily-count uint u0)
(define-data-var event-id-nonce uint u0)

;; Data Maps
(define-map dismissal-events
  { event-id: uint }
  {
    user: principal,
    timestamp: uint,
    hour: uint,
    source: (string-ascii 50),
    fatigue-contribution: uint
  }
)

(define-map daily-user-dismissals
  { user: principal, day: uint }
  { count: uint, total-fatigue: uint }
)

(define-map hourly-dismissals
  { user: principal, day: uint, hour: uint }
  { count: uint }
)

(define-map user-total-dismissals
  { user: principal }
  { count: uint, total-fatigue: uint }
)

(define-map source-statistics
  { source: (string-ascii 50) }
  { count: uint, total-fatigue: uint }
)

(define-map morning-fatigue-records
  { user: principal, day: uint }
  { count: uint, fatigue-score: uint, exceeded-threshold: bool }
)

;; Private Functions

(define-private (calculate-fatigue-score (hour uint) (daily-count uint))
  (let
    (
      (base-score base-fatigue-score)
      (time-adjusted (if (< hour morning-cutoff-hour)
        (/ (* base-score morning-multiplier) u10)
        base-score
      ))
      (volume-adjusted (if (> daily-count volume-threshold)
        (/ (* time-adjusted volume-multiplier) u10)
        time-adjusted
      ))
    )
    volume-adjusted
  )
)

(define-private (get-day-from-timestamp (timestamp uint))
  (/ timestamp u144) ;; Approximating 144 blocks per day
)

(define-private (update-source-stats (source (string-ascii 50)) (fatigue uint))
  (let
    (
      (current-stats (default-to { count: u0, total-fatigue: u0 }
        (map-get? source-statistics { source: source })))
    )
    (map-set source-statistics
      { source: source }
      {
        count: (+ (get count current-stats) u1),
        total-fatigue: (+ (get total-fatigue current-stats) fatigue)
      }
    )
  )
)

(define-private (update-user-totals (user principal) (fatigue uint))
  (let
    (
      (current-totals (default-to { count: u0, total-fatigue: u0 }
        (map-get? user-total-dismissals { user: user })))
    )
    (map-set user-total-dismissals
      { user: user }
      {
        count: (+ (get count current-totals) u1),
        total-fatigue: (+ (get total-fatigue current-totals) fatigue)
      }
    )
  )
)

(define-private (update-daily-stats (user principal) (day uint) (fatigue uint))
  (let
    (
      (current-daily (default-to { count: u0, total-fatigue: u0 }
        (map-get? daily-user-dismissals { user: user, day: day })))
      (new-count (+ (get count current-daily) u1))
    )
    (map-set daily-user-dismissals
      { user: user, day: day }
      {
        count: new-count,
        total-fatigue: (+ (get total-fatigue current-daily) fatigue)
      }
    )
    
    ;; Update highest daily count if needed
    (if (> new-count (var-get highest-daily-count))
      (var-set highest-daily-count new-count)
      true
    )
    
    new-count
  )
)

(define-private (update-hourly-stats (user principal) (day uint) (hour uint))
  (let
    (
      (current-hourly (default-to { count: u0 }
        (map-get? hourly-dismissals { user: user, day: day, hour: hour })))
    )
    (map-set hourly-dismissals
      { user: user, day: day, hour: hour }
      { count: (+ (get count current-hourly) u1) }
    )
  )
)

(define-private (update-morning-fatigue (user principal) (day uint) (hour uint) (fatigue uint))
  (if (< hour morning-cutoff-hour)
    (let
      (
        (current-morning (default-to { count: u0, fatigue-score: u0, exceeded-threshold: false }
          (map-get? morning-fatigue-records { user: user, day: day })))
        (new-count (+ (get count current-morning) u1))
        (new-fatigue (+ (get fatigue-score current-morning) fatigue))
      )
      (map-set morning-fatigue-records
        { user: user, day: day }
        {
          count: new-count,
          fatigue-score: new-fatigue,
          exceeded-threshold: (>= new-count volume-threshold)
        }
      )
      true
    )
    true
  )
)

;; Public Functions

(define-public (log-dismissal (source (string-ascii 50)) (hour uint))
  (let
    (
      (timestamp stacks-block-height)
      (day (get-day-from-timestamp timestamp))
      (new-event-id (+ (var-get event-id-nonce) u1))
      (source-length (len source))
    )
    (asserts! (< hour u24) err-invalid-hour)
    (asserts! (<= source-length max-source-length) err-source-too-long)
    (asserts! (> source-length u0) err-invalid-source)
    
    ;; Get current daily count before update
    (let
      (
        (current-daily-count (default-to u0
          (get count (map-get? daily-user-dismissals { user: tx-sender, day: day }))))
        (fatigue-score (calculate-fatigue-score hour current-daily-count))
      )
      
      ;; Record the event
      (map-set dismissal-events
        { event-id: new-event-id }
        {
          user: tx-sender,
          timestamp: timestamp,
          hour: hour,
          source: source,
          fatigue-contribution: fatigue-score
        }
      )
      
      ;; Update all statistics
      (update-daily-stats tx-sender day fatigue-score)
      (update-hourly-stats tx-sender day hour)
      (update-user-totals tx-sender fatigue-score)
      (update-source-stats source fatigue-score)
      (update-morning-fatigue tx-sender day hour fatigue-score)
      
      ;; Update global counters
      (var-set event-id-nonce new-event-id)
      (var-set total-dismissals (+ (var-get total-dismissals) u1))
      (var-set total-fatigue-score (+ (var-get total-fatigue-score) fatigue-score))
      
      (ok new-event-id)
    )
  )
)

;; Read-only Functions

(define-read-only (get-dismissal-event (event-id uint))
  (ok (map-get? dismissal-events { event-id: event-id }))
)

(define-read-only (get-daily-dismissal-count (user principal) (day uint))
  (ok (default-to u0
    (get count (map-get? daily-user-dismissals { user: user, day: day }))))
)

(define-read-only (get-daily-fatigue-score (user principal) (day uint))
  (ok (default-to u0
    (get total-fatigue (map-get? daily-user-dismissals { user: user, day: day }))))
)

(define-read-only (get-hourly-dismissal-count (user principal) (day uint) (hour uint))
  (ok (default-to u0
    (get count (map-get? hourly-dismissals { user: user, day: day, hour: hour }))))
)

(define-read-only (get-user-total-dismissals (user principal))
  (ok (default-to u0
    (get count (map-get? user-total-dismissals { user: user }))))
)

(define-read-only (get-user-total-fatigue (user principal))
  (ok (default-to u0
    (get total-fatigue (map-get? user-total-dismissals { user: user }))))
)

(define-read-only (get-source-statistics (source (string-ascii 50)))
  (ok (map-get? source-statistics { source: source }))
)

(define-read-only (get-morning-fatigue (user principal) (day uint))
  (ok (map-get? morning-fatigue-records { user: user, day: day }))
)

(define-read-only (check-morning-threshold (user principal))
  (let
    (
      (current-day (get-day-from-timestamp stacks-block-height))
      (morning-data (map-get? morning-fatigue-records { user: user, day: current-day }))
    )
    (match morning-data
      data (ok (get exceeded-threshold data))
      (ok false)
    )
  )
)

(define-read-only (get-total-dismissals)
  (ok (var-get total-dismissals))
)

(define-read-only (get-total-fatigue-score)
  (ok (var-get total-fatigue-score))
)

(define-read-only (get-highest-daily-count)
  (ok (var-get highest-daily-count))
)

(define-read-only (get-current-event-id)
  (ok (var-get event-id-nonce))
)

(define-read-only (calculate-average-fatigue-per-dismissal)
  (let
    (
      (total-events (var-get total-dismissals))
      (total-fatigue (var-get total-fatigue-score))
    )
    (if (is-eq total-events u0)
      (ok u0)
      (ok (/ total-fatigue total-events))
    )
  )
)

(define-read-only (get-user-average-fatigue (user principal))
  (let
    (
      (user-data (map-get? user-total-dismissals { user: user }))
    )
    (match user-data
      data
        (if (is-eq (get count data) u0)
          (ok u0)
          (ok (/ (get total-fatigue data) (get count data)))
        )
      (ok u0)
    )
  )
)

(define-read-only (is-high-fatigue-day (user principal) (day uint))
  (let
    (
      (daily-data (map-get? daily-user-dismissals { user: user, day: day }))
    )
    (match daily-data
      data (ok (> (get count data) volume-threshold))
      (ok false)
    )
  )
)

(define-read-only (get-current-day)
  (ok (get-day-from-timestamp stacks-block-height))
)

;; title: notification-silencer-fatigue-monitor
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

