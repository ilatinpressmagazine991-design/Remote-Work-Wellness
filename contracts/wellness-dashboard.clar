;; Remote Work Wellness - Wellness Dashboard Contract
;; Comprehensive wellness dashboard for mood tracking, productivity metrics,
;; health insights, goal setting, and team wellness reporting.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-goal-not-active (err u205))

;; Mood and productivity constants
(define-constant mood-excellent u5)
(define-constant mood-good u4)
(define-constant mood-neutral u3)
(define-constant mood-poor u2)
(define-constant mood-terrible u1)

(define-constant productivity-high u3)
(define-constant productivity-medium u2)
(define-constant productivity-low u1)

;; Goal tracking constants
(define-constant max-goals-per-user u10)
(define-constant goal-active u1)
(define-constant goal-completed u2)
(define-constant goal-paused u3)
(define-constant goal-cancelled u4)

;; Data Variables
(define-data-var total-dashboard-users uint u0)
(define-data-var total-mood-entries uint u0)
(define-data-var total-goals-created uint u0)
(define-data-var contract-active bool true)

;; Data Maps
(define-map user-dashboard-profiles
  principal
  {
    created-at: uint,
    last-updated: uint,
    total-mood-entries: uint,
    average-mood-score: uint,
    total-productivity-entries: uint,
    average-productivity-score: uint,
    active-goals: uint,
    completed-goals: uint,
    wellness-streak: uint,
    team-id: (optional (string-ascii 50))
  }
)

(define-map mood-tracking
  { user: principal, entry-id: uint }
  {
    timestamp: uint,
    mood-score: uint,
    energy-level: uint,
    stress-level: uint,
    notes: (string-ascii 200),
    productivity-correlation: uint,
    environmental-factors: (string-ascii 100)
  }
)

(define-map productivity-metrics
  { user: principal, date: uint }
  {
    focus-time: uint,
    break-time: uint,
    task-completion-rate: uint,
    productivity-score: uint,
    distraction-count: uint,
    deep-work-sessions: uint,
    overall-satisfaction: uint
  }
)

(define-map health-insights
  { user: principal, insight-id: uint }
  {
    insight-type: (string-ascii 50),
    generated-date: uint,
    insight-data: (string-ascii 500),
    confidence-score: uint,
    recommendation: (string-ascii 300),
    user-feedback: (optional uint),
    implemented: bool
  }
)

(define-map wellness-goals
  { user: principal, goal-id: uint }
  {
    goal-title: (string-ascii 100),
    goal-description: (string-ascii 300),
    target-value: uint,
    current-progress: uint,
    goal-type: (string-ascii 50),
    deadline: uint,
    status: uint,
    created-at: uint,
    last-updated: uint,
    milestone-rewards: (list 5 uint)
  }
)

(define-map team-wellness-reports
  { team-id: (string-ascii 50), report-date: uint }
  {
    team-size: uint,
    average-mood: uint,
    average-productivity: uint,
    wellness-trend: int,
    engagement-score: uint,
    recommendations: (string-ascii 500),
    risk-indicators: (list 5 (string-ascii 50))
  }
)

(define-map user-mood-counter
  principal
  uint
)

(define-map user-insight-counter
  principal
  uint
)

(define-map user-goal-counter
  principal
  uint
)

;; Read-only functions
(define-read-only (get-user-dashboard-profile (user principal))
  (map-get? user-dashboard-profiles user)
)

(define-read-only (get-mood-entry (user principal) (entry-id uint))
  (map-get? mood-tracking { user: user, entry-id: entry-id })
)

(define-read-only (get-productivity-metrics (user principal) (date uint))
  (map-get? productivity-metrics { user: user, date: date })
)

(define-read-only (get-health-insight (user principal) (insight-id uint))
  (map-get? health-insights { user: user, insight-id: insight-id })
)

(define-read-only (get-wellness-goal (user principal) (goal-id uint))
  (map-get? wellness-goals { user: user, goal-id: goal-id })
)

(define-read-only (get-team-wellness-report (team-id (string-ascii 50)) (report-date uint))
  (map-get? team-wellness-reports { team-id: team-id, report-date: report-date })
)

(define-read-only (get-contract-stats)
  {
    total-users: (var-get total-dashboard-users),
    total-mood-entries: (var-get total-mood-entries),
    total-goals: (var-get total-goals-created),
    contract-active: (var-get contract-active)
  }
)

(define-read-only (calculate-user-wellness-score (user principal))
  (match (get-user-dashboard-profile user)
    profile
      (let
        (
          (mood-score (get average-mood-score profile))
          (productivity-score (get average-productivity-score profile))
          (goal-progress-bonus (if (> (get active-goals profile) u0) u10 u0))
          (streak-bonus (if (> (* (get wellness-streak profile) u2) u20) u20 (* (get wellness-streak profile) u2)))
        )
        (ok (+ (/ (+ mood-score productivity-score) u2) goal-progress-bonus streak-bonus))
      )
    (err err-not-found)
  )
)

;; Private functions
(define-private (get-next-mood-id (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? user-mood-counter user)))
      (next-id (+ current-count u1))
    )
    (map-set user-mood-counter user next-id)
    next-id
  )
)

(define-private (get-next-insight-id (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? user-insight-counter user)))
      (next-id (+ current-count u1))
    )
    (map-set user-insight-counter user next-id)
    next-id
  )
)

(define-private (get-next-goal-id (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? user-goal-counter user)))
      (next-id (+ current-count u1))
    )
    (map-set user-goal-counter user next-id)
    next-id
  )
)

(define-private (update-wellness-streak (user principal) (mood-score uint))
  (match (get-user-dashboard-profile user)
    profile
      (let
        (
          (current-streak (get wellness-streak profile))
          (new-streak (if (>= mood-score mood-good) (+ current-streak u1) u0))
        )
        (map-set user-dashboard-profiles user
          (merge profile { wellness-streak: new-streak })
        )
        (ok new-streak)
      )
    (err err-not-found)
  )
)

;; Public functions
(define-public (create-dashboard-profile (team-id (optional (string-ascii 50))))
  (let
    (
      (user tx-sender)
      (current-time burn-block-height)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-none (get-user-dashboard-profile user)) (err err-already-exists))
    
    (map-set user-dashboard-profiles user
      {
        created-at: current-time,
        last-updated: current-time,
        total-mood-entries: u0,
        average-mood-score: u0,
        total-productivity-entries: u0,
        average-productivity-score: u0,
        active-goals: u0,
        completed-goals: u0,
        wellness-streak: u0,
        team-id: team-id
      }
    )
    
    (var-set total-dashboard-users (+ (var-get total-dashboard-users) u1))
    (ok true)
  )
)

(define-public (log-mood-entry 
  (mood-score uint)
  (energy-level uint)
  (stress-level uint)
  (notes (string-ascii 200))
  (environmental-factors (string-ascii 100))
)
  (let
    (
      (user tx-sender)
      (entry-id (get-next-mood-id user))
      (current-time burn-block-height)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-some (get-user-dashboard-profile user)) (err err-not-found))
    (asserts! (and (<= mood-score mood-excellent) (>= mood-score mood-terrible)) (err err-invalid-input))
    (asserts! (and (<= energy-level u10) (<= stress-level u10)) (err err-invalid-input))
    
    (map-set mood-tracking { user: user, entry-id: entry-id }
      {
        timestamp: current-time,
        mood-score: mood-score,
        energy-level: energy-level,
        stress-level: stress-level,
        notes: notes,
        productivity-correlation: u0,
        environmental-factors: environmental-factors
      }
    )
    
    ;; Update profile statistics
    (match (get-user-dashboard-profile user)
      profile
        (let
          (
            (total-entries (get total-mood-entries profile))
            (current-avg (get average-mood-score profile))
            (new-total (+ total-entries u1))
            (new-avg (/ (+ (* current-avg total-entries) mood-score) new-total))
          )
          (map-set user-dashboard-profiles user
            (merge profile
              {
                total-mood-entries: new-total,
                average-mood-score: new-avg,
                last-updated: current-time
              }
            )
          )
        )
      false
    )
    
    ;; Update wellness streak
    (unwrap! (update-wellness-streak user mood-score) (err err-invalid-input))
    
    (var-set total-mood-entries (+ (var-get total-mood-entries) u1))
    (ok entry-id)
  )
)

(define-public (record-productivity-metrics
  (date uint)
  (focus-time uint)
  (break-time uint)
  (task-completion-rate uint)
  (distraction-count uint)
  (deep-work-sessions uint)
  (satisfaction uint)
)
  (let
    (
      (user tx-sender)
      (productivity-score (calculate-productivity-score focus-time task-completion-rate deep-work-sessions distraction-count))
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-some (get-user-dashboard-profile user)) (err err-not-found))
    (asserts! (and (<= task-completion-rate u100) (<= satisfaction u10)) (err err-invalid-input))
    
    (map-set productivity-metrics { user: user, date: date }
      {
        focus-time: focus-time,
        break-time: break-time,
        task-completion-rate: task-completion-rate,
        productivity-score: productivity-score,
        distraction-count: distraction-count,
        deep-work-sessions: deep-work-sessions,
        overall-satisfaction: satisfaction
      }
    )
    
    ;; Update user profile with productivity data
    (match (get-user-dashboard-profile user)
      profile
        (let
          (
            (total-entries (get total-productivity-entries profile))
            (current-avg (get average-productivity-score profile))
            (new-total (+ total-entries u1))
            (new-avg (/ (+ (* current-avg total-entries) productivity-score) new-total))
          )
          (map-set user-dashboard-profiles user
            (merge profile
              {
                total-productivity-entries: new-total,
                average-productivity-score: new-avg,
                last-updated: burn-block-height
              }
            )
          )
        )
      false
    )
    
    (ok productivity-score)
  )
)

(define-public (generate-health-insight
  (insight-type (string-ascii 50))
  (insight-data (string-ascii 500))
  (confidence-score uint)
  (recommendation (string-ascii 300))
)
  (let
    (
      (user tx-sender)
      (insight-id (get-next-insight-id user))
      (current-time burn-block-height)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-some (get-user-dashboard-profile user)) (err err-not-found))
    (asserts! (<= confidence-score u100) (err err-invalid-input))
    
    (map-set health-insights { user: user, insight-id: insight-id }
      {
        insight-type: insight-type,
        generated-date: current-time,
        insight-data: insight-data,
        confidence-score: confidence-score,
        recommendation: recommendation,
        user-feedback: none,
        implemented: false
      }
    )
    
    (ok insight-id)
  )
)

(define-public (create-wellness-goal
  (title (string-ascii 100))
  (description (string-ascii 300))
  (target-value uint)
  (goal-type (string-ascii 50))
  (deadline uint)
  (milestones (list 5 uint))
)
  (let
    (
      (user tx-sender)
      (goal-id (get-next-goal-id user))
      (current-time burn-block-height)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-some (get-user-dashboard-profile user)) (err err-not-found))
    (asserts! (> deadline current-time) (err err-invalid-input))
    (asserts! (> target-value u0) (err err-invalid-input))
    
    ;; Check if user has reached max goals
    (let
      (
        (user-profile (unwrap! (get-user-dashboard-profile user) (err err-not-found)))
      )
      (asserts! (< (get active-goals user-profile) max-goals-per-user) (err err-invalid-input))
    )
    
    (map-set wellness-goals { user: user, goal-id: goal-id }
      {
        goal-title: title,
        goal-description: description,
        target-value: target-value,
        current-progress: u0,
        goal-type: goal-type,
        deadline: deadline,
        status: goal-active,
        created-at: current-time,
        last-updated: current-time,
        milestone-rewards: milestones
      }
    )
    
    ;; Update user profile
    (match (get-user-dashboard-profile user)
      profile
        (map-set user-dashboard-profiles user
          (merge profile { active-goals: (+ (get active-goals profile) u1) })
        )
      false
    )
    
    (var-set total-goals-created (+ (var-get total-goals-created) u1))
    (ok goal-id)
  )
)

(define-public (update-goal-progress (goal-id uint) (progress uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    
    (match (get-wellness-goal user goal-id)
      goal
        (let
          (
            (target (get target-value goal))
            (current-status (get status goal))
          )
          (asserts! (is-eq current-status goal-active) (err err-goal-not-active))
          (asserts! (<= progress target) (err err-invalid-input))
          
          (let
            (
              (new-status (if (is-eq progress target) goal-completed goal-active))
            )
            (map-set wellness-goals { user: user, goal-id: goal-id }
              (merge goal
                {
                  current-progress: progress,
                  status: new-status,
                  last-updated: burn-block-height
                }
              )
            )
            
            ;; Update user profile if goal completed
            (if (is-eq new-status goal-completed)
              (match (get-user-dashboard-profile user)
                profile
                  (map-set user-dashboard-profiles user
                    (merge profile
                      {
                        active-goals: (- (get active-goals profile) u1),
                        completed-goals: (+ (get completed-goals profile) u1)
                      }
                    )
                  )
                false
              )
              true
            )
            
            (ok new-status)
          )
        )
      (err err-not-found)
    )
  )
)

(define-public (provide-insight-feedback (insight-id uint) (feedback uint) (implemented bool))
  (let
    (
      (user tx-sender)
    )
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (<= feedback u5) (err err-invalid-input))
    
    (match (get-health-insight user insight-id)
      insight
        (begin
          (map-set health-insights { user: user, insight-id: insight-id }
            (merge insight
              {
                user-feedback: (some feedback),
                implemented: implemented
              }
            )
          )
          (ok true)
        )
      (err err-not-found)
    )
  )
)

(define-public (generate-team-wellness-report
  (team-id (string-ascii 50))
  (report-date uint)
  (team-size uint)
  (avg-mood uint)
  (avg-productivity uint)
  (trend int)
  (engagement uint)
  (recommendations (string-ascii 500))
  (risk-factors (list 5 (string-ascii 50)))
)
  (begin
    (asserts! (var-get contract-active) (err err-unauthorized))
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (asserts! (and (<= avg-mood mood-excellent) (<= avg-productivity productivity-high)) (err err-invalid-input))
    (asserts! (<= engagement u100) (err err-invalid-input))
    
    (map-set team-wellness-reports { team-id: team-id, report-date: report-date }
      {
        team-size: team-size,
        average-mood: avg-mood,
        average-productivity: avg-productivity,
        wellness-trend: trend,
        engagement-score: engagement,
        recommendations: recommendations,
        risk-indicators: risk-factors
      }
    )
    
    (ok true)
  )
)

;; Helper function to calculate productivity score
(define-private (calculate-productivity-score
  (focus-time uint)
  (completion-rate uint)
  (deep-work-sessions uint)
  (distractions uint)
)
  (let
    (
      (focus-score (if (> (/ focus-time u30) u30) u30 (/ focus-time u30))) ;; Max 30 points for focus time
      (completion-score (/ (* completion-rate u25) u100)) ;; Max 25 points for completion rate
      (deep-work-score (if (> (* deep-work-sessions u10) u25) u25 (* deep-work-sessions u10))) ;; Max 25 points for deep work
      (distraction-penalty (if (> (* distractions u2) u20) u20 (* distractions u2))) ;; Max 20 point penalty
    )
    (- (+ focus-score completion-score deep-work-score) distraction-penalty)
  )
)

;; Admin functions
(define-public (toggle-dashboard-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

