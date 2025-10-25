;; Remote Work Wellness - Health Monitoring Contract
;; Comprehensive health monitoring system for remote workers with posture tracking,
;; break scheduling, eye strain detection, and activity reminders.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Posture analysis constants
(define-constant good-posture-score u85)
(define-constant warning-posture-score u60)
(define-constant critical-posture-score u40)

;; Break scheduling constants
(define-constant default-break-interval u3600) ;; 1 hour in seconds
(define-constant min-break-duration u300) ;; 5 minutes
(define-constant max-daily-screen-time u28800) ;; 8 hours

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var contract-active bool true)

;; Data Maps
(define-map user-profiles
  principal
  {
    created-at: uint,
    last-active: uint,
    total-sessions: uint,
    wellness-score: uint,
    preferred-break-interval: uint,
    break-reminder-enabled: bool,
    posture-monitoring-enabled: bool,
    eye-strain-protection: bool
  }
)

(define-map posture-sessions
  { user: principal, session-id: uint }
  {
    start-time: uint,
    end-time: uint,
    average-posture-score: uint,
    poor-posture-duration: uint,
    total-duration: uint,
    corrections-made: uint
  }
)

(define-map break-schedules
  { user: principal, date: uint }
  {
    scheduled-breaks: uint,
    completed-breaks: uint,
    total-break-duration: uint,
    missed-breaks: uint,
    break-efficiency-score: uint
  }
)

(define-map eye-strain-data
  { user: principal, session-id: uint }
  {
    blink-rate: uint,
    screen-distance: uint,
    brightness-level: uint,
    blue-light-exposure: uint,
    eye-strain-score: uint,
    rest-periods: uint
  }
)

(define-map activity-reminders
  { user: principal, reminder-id: uint }
  {
    reminder-type: (string-ascii 50),
    scheduled-time: uint,
    completed: bool,
    effectiveness-rating: uint,
    user-response-time: uint
  }
)

(define-map user-session-counter
  principal
  uint
)

(define-map user-reminder-counter
  principal
  uint
)

;; Read-only functions
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

(define-read-only (get-posture-session (user principal) (session-id uint))
  (map-get? posture-sessions { user: user, session-id: session-id })
)

(define-read-only (get-break-schedule (user principal) (date uint))
  (map-get? break-schedules { user: user, date: date })
)

(define-read-only (get-eye-strain-data (user principal) (session-id uint))
  (map-get? eye-strain-data { user: user, session-id: session-id })
)

(define-read-only (get-total-users)
  (var-get total-users)
)

(define-read-only (is-contract-active)
  (var-get contract-active)
)

(define-read-only (calculate-wellness-score (user principal))
  (match (get-user-profile user)
    profile
      (let
        (
          (base-score u100)
          (session-count (get total-sessions profile))
          (wellness-score (get wellness-score profile))
        )
        (if (> session-count u0)
          (ok wellness-score)
          (ok base-score)
        )
      )
    (err err-not-found)
  )
)

;; Private functions
(define-private (get-next-session-id (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? user-session-counter user)))
      (next-id (+ current-count u1))
    )
    (map-set user-session-counter user next-id)
    next-id
  )
)

(define-private (get-next-reminder-id (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? user-reminder-counter user)))
      (next-id (+ current-count u1))
    )
    (map-set user-reminder-counter user next-id)
    next-id
  )
)

(define-private (update-wellness-score (user principal) (new-score uint))
  (match (get-user-profile user)
    profile
      (begin
        (map-set user-profiles user
          (merge profile { wellness-score: new-score, last-active: burn-block-height })
        )
        (ok true)
      )
    (err err-not-found)
  )
)

;; Public functions
(define-public (register-user 
  (break-interval uint) 
  (enable-reminders bool) 
  (enable-posture-monitoring bool)
  (enable-eye-strain-protection bool)
)
  (let
    (
      (user tx-sender)
      (current-time burn-block-height)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-none (get-user-profile user)) (err err-already-exists))
    (asserts! (and (>= break-interval u1800) (<= break-interval u7200)) (err err-invalid-input))
    
    (map-set user-profiles user
      {
        created-at: current-time,
        last-active: current-time,
        total-sessions: u0,
        wellness-score: u100,
        preferred-break-interval: break-interval,
        break-reminder-enabled: enable-reminders,
        posture-monitoring-enabled: enable-posture-monitoring,
        eye-strain-protection: enable-eye-strain-protection
      }
    )
    
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (start-posture-session)
  (let
    (
      (user tx-sender)
      (session-id (get-next-session-id user))
      (current-time burn-block-height)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-some (get-user-profile user)) (err err-not-found))
    
    (map-set posture-sessions { user: user, session-id: session-id }
      {
        start-time: current-time,
        end-time: u0,
        average-posture-score: u0,
        poor-posture-duration: u0,
        total-duration: u0,
        corrections-made: u0
      }
    )
    
    (ok session-id)
  )
)

(define-public (end-posture-session 
  (session-id uint) 
  (avg-posture-score uint) 
  (poor-posture-duration uint)
  (corrections-made uint)
)
  (let
    (
      (user tx-sender)
      (current-time burn-block-height)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (<= avg-posture-score u100) (err err-invalid-input))
    
    (match (get-posture-session user session-id)
      session
        (let
          (
            (start-time (get start-time session))
            (total-duration (- current-time start-time))
          )
          (map-set posture-sessions { user: user, session-id: session-id }
            (merge session
              {
                end-time: current-time,
                average-posture-score: avg-posture-score,
                poor-posture-duration: poor-posture-duration,
                total-duration: total-duration,
                corrections-made: corrections-made
              }
            )
          )
          
          ;; Update user profile
          (match (get-user-profile user)
            profile
              (map-set user-profiles user
                (merge profile 
                  { 
                    total-sessions: (+ (get total-sessions profile) u1),
                    last-active: current-time
                  }
                )
              )
            false
          )
          
          (ok true)
        )
      (err err-not-found)
    )
  )
)

(define-public (schedule-break (date uint) (scheduled-breaks uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-some (get-user-profile user)) (err err-not-found))
    (asserts! (and (> scheduled-breaks u0) (<= scheduled-breaks u20)) (err err-invalid-input))
    
    (map-set break-schedules { user: user, date: date }
      {
        scheduled-breaks: scheduled-breaks,
        completed-breaks: u0,
        total-break-duration: u0,
        missed-breaks: u0,
        break-efficiency-score: u0
      }
    )
    
    (ok true)
  )
)

(define-public (complete-break (date uint) (break-duration uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (and (>= break-duration min-break-duration) (<= break-duration u3600)) (err err-invalid-input))
    
    (match (get-break-schedule user date)
      schedule
        (let
          (
            (completed (get completed-breaks schedule))
            (total-duration (get total-break-duration schedule))
            (new-completed (+ completed u1))
            (new-duration (+ total-duration break-duration))
          )
          (map-set break-schedules { user: user, date: date }
            (merge schedule
              {
                completed-breaks: new-completed,
                total-break-duration: new-duration
              }
            )
          )
          (ok true)
        )
      (err err-not-found)
    )
  )
)

(define-public (record-eye-strain-data 
  (session-id uint)
  (blink-rate uint)
  (screen-distance uint)
  (brightness-level uint)
  (blue-light-exposure uint)
  (rest-periods uint)
)
  (let
    (
      (user tx-sender)
      (eye-strain-score (calculate-eye-strain-score blink-rate screen-distance brightness-level blue-light-exposure))
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-some (get-user-profile user)) (err err-not-found))
    (asserts! (and (<= blink-rate u100) (<= brightness-level u100) (<= blue-light-exposure u100)) (err err-invalid-input))
    
    (map-set eye-strain-data { user: user, session-id: session-id }
      {
        blink-rate: blink-rate,
        screen-distance: screen-distance,
        brightness-level: brightness-level,
        blue-light-exposure: blue-light-exposure,
        eye-strain-score: eye-strain-score,
        rest-periods: rest-periods
      }
    )
    
    (ok eye-strain-score)
  )
)

(define-public (create-activity-reminder (reminder-type (string-ascii 50)) (scheduled-time uint))
  (let
    (
      (user tx-sender)
      (reminder-id (get-next-reminder-id user))
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-some (get-user-profile user)) (err err-not-found))
    (asserts! (> scheduled-time burn-block-height) (err err-invalid-input))
    
    (map-set activity-reminders { user: user, reminder-id: reminder-id }
      {
        reminder-type: reminder-type,
        scheduled-time: scheduled-time,
        completed: false,
        effectiveness-rating: u0,
        user-response-time: u0
      }
    )
    
    (ok reminder-id)
  )
)

(define-public (complete-activity-reminder 
  (reminder-id uint) 
  (effectiveness-rating uint)
  (response-time uint)
)
  (let
    (
      (user tx-sender)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (<= effectiveness-rating u10) (err err-invalid-input))
    
    (match (map-get? activity-reminders { user: user, reminder-id: reminder-id })
      reminder
        (begin
          (map-set activity-reminders { user: user, reminder-id: reminder-id }
            (merge reminder
              {
                completed: true,
                effectiveness-rating: effectiveness-rating,
                user-response-time: response-time
              }
            )
          )
          (ok true)
        )
      (err err-not-found)
    )
  )
)

(define-public (update-user-preferences 
  (break-interval uint)
  (enable-reminders bool)
  (enable-posture-monitoring bool)
  (enable-eye-strain-protection bool)
)
  (let
    (
      (user tx-sender)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (and (>= break-interval u1800) (<= break-interval u7200)) (err err-invalid-input))
    
    (match (get-user-profile user)
      profile
        (begin
          (map-set user-profiles user
            (merge profile
              {
                preferred-break-interval: break-interval,
                break-reminder-enabled: enable-reminders,
                posture-monitoring-enabled: enable-posture-monitoring,
                eye-strain-protection: enable-eye-strain-protection,
                last-active: burn-block-height
              }
            )
          )
          (ok true)
        )
      (err err-not-found)
    )
  )
)

;; Helper function to calculate eye strain score
(define-private (calculate-eye-strain-score 
  (blink-rate uint)
  (screen-distance uint) 
  (brightness uint)
  (blue-light uint)
)
  (let
    (
      (blink-score (if (>= blink-rate u15) u25 (/ (* blink-rate u25) u15)))
      (distance-score (if (>= screen-distance u60) u25 (/ (* screen-distance u25) u60)))
      (brightness-score (if (and (>= brightness u30) (<= brightness u70)) u25 u10))
      (blue-light-score (if (<= blue-light u30) u25 (- u25 (/ (* (- blue-light u30) u25) u70))))
    )
    (+ blink-score distance-score brightness-score blue-light-score)
  )
)

;; Admin functions
(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

