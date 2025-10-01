;; title: performance-analyzer
;; version: 1.0.0
;; summary: Smart contract for analyzing workout performance and providing insights
;; description: Performance tracking and analytics for AI-based personal trainer system

;; constants
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-score (err u204))
(define-constant err-invalid-metric (err u205))
(define-constant err-duplicate-entry (err u206))
(define-constant err-insufficient-data (err u207))

;; data vars
(define-data-var contract-owner principal tx-sender)
(define-data-var metric-id-nonce uint u0)
(define-data-var assessment-id-nonce uint u0)

;; data maps
(define-map performance-metrics
  { metric-id: uint }
  {
    user: principal,
    exercise-name: (string-ascii 100),
    metric-type: (string-ascii 50),
    value: uint,
    unit: (string-ascii 20),
    recorded-date: uint,
    session-id: (optional uint),
    notes: (string-ascii 200)
  }
)

(define-map user-performance-summary
  { user: principal }
  {
    total-workouts: uint,
    total-duration: uint,
    average-satisfaction: uint,
    current-streak: uint,
    longest-streak: uint,
    last-workout: uint,
    favorite-exercise: (string-ascii 100),
    fitness-trend: (string-ascii 20)
  }
)

(define-map exercise-records
  { user: principal, exercise-name: (string-ascii 100) }
  {
    best-weight: uint,
    best-reps: uint,
    best-time: uint,
    total-sessions: uint,
    improvement-rate: uint,
    last-performed: uint
  }
)

(define-map monthly-analytics
  { user: principal, month: uint, year: uint }
  {
    workouts-completed: uint,
    total-time: uint,
    calories-burned: uint,
    average-intensity: uint,
    goals-achieved: uint,
    consistency-score: uint
  }
)

(define-map fitness-assessments
  { assessment-id: uint }
  {
    user: principal,
    assessment-type: (string-ascii 50),
    scores: (list 10 uint),
    overall-score: uint,
    recommendations: (list 5 (string-ascii 100)),
    assessed-at: uint,
    next-assessment: uint
  }
)

(define-map goal-tracking
  { user: principal, goal-type: (string-ascii 50) }
  {
    target-value: uint,
    current-value: uint,
    target-date: uint,
    progress-percentage: uint,
    is-achieved: bool,
    milestones: (list 5 uint)
  }
)

(define-map workout-insights
  { user: principal }
  {
    optimal-workout-time: uint,
    preferred-intensity: uint,
    recovery-pattern: (string-ascii 50),
    strength-areas: (list 5 (string-ascii 50)),
    improvement-areas: (list 5 (string-ascii 50)),
    motivation-factors: (list 5 (string-ascii 50))
  }
)

;; public functions
(define-public (record-performance-metric 
    (exercise-name (string-ascii 100))
    (metric-type (string-ascii 50))
    (value uint)
    (unit (string-ascii 20))
    (session-id (optional uint))
    (notes (string-ascii 200))
  )
  (let
    (
      (metric-id (+ (var-get metric-id-nonce) u1))
    )
    (asserts! (> (len exercise-name) u0) err-invalid-input)
    (asserts! (> (len metric-type) u0) err-invalid-input)
    (asserts! (> value u0) err-invalid-metric)
    
    (map-set performance-metrics
      { metric-id: metric-id }
      {
        user: tx-sender,
        exercise-name: exercise-name,
        metric-type: metric-type,
        value: value,
        unit: unit,
        recorded-date: stacks-block-height,
        session-id: session-id,
        notes: notes
      }
    )
    
    ;; Update exercise records
    (unwrap-panic (update-exercise-record exercise-name metric-type value))
    
    (var-set metric-id-nonce metric-id)
    (ok metric-id)
  )
)

(define-public (update-performance-summary 
    (total-workouts uint)
    (total-duration uint)
    (average-satisfaction uint)
    (current-streak uint)
    (favorite-exercise (string-ascii 100))
  )
  (let
    (
      (existing-summary (default-to { total-workouts: u0, total-duration: u0, average-satisfaction: u0, current-streak: u0, longest-streak: u0, last-workout: u0, favorite-exercise: "", fitness-trend: "stable" }
                                   (map-get? user-performance-summary { user: tx-sender })))
      (new-longest-streak (if (> current-streak (get longest-streak existing-summary))
                             current-streak
                             (get longest-streak existing-summary)))
    )
    (asserts! (<= average-satisfaction u10) err-invalid-score)
    (asserts! (> (len favorite-exercise) u0) err-invalid-input)
    
    (map-set user-performance-summary
      { user: tx-sender }
      {
        total-workouts: total-workouts,
        total-duration: total-duration,
        average-satisfaction: average-satisfaction,
        current-streak: current-streak,
        longest-streak: new-longest-streak,
        last-workout: stacks-block-height,
        favorite-exercise: favorite-exercise,
        fitness-trend: (calculate-fitness-trend total-workouts current-streak)
      }
    )
    (ok true)
  )
)

(define-public (log-monthly-analytics 
    (month uint)
    (year uint)
    (workouts-completed uint)
    (total-time uint)
    (calories-burned uint)
    (average-intensity uint)
    (goals-achieved uint)
  )
  (begin
    (asserts! (and (>= month u1) (<= month u12)) err-invalid-input)
    (asserts! (>= year u2020) err-invalid-input)
    (asserts! (<= average-intensity u10) err-invalid-metric)
    
    (let
      (
        (consistency-score (if (> workouts-completed u0) 
                             (/ (* workouts-completed u100) u31)
                             u0))
      )
      (map-set monthly-analytics
        { user: tx-sender, month: month, year: year }
        {
          workouts-completed: workouts-completed,
          total-time: total-time,
          calories-burned: calories-burned,
          average-intensity: average-intensity,
          goals-achieved: goals-achieved,
          consistency-score: (if (> consistency-score u100) u100 consistency-score)
        }
      )
    )
    (ok true)
  )
)

(define-public (create-fitness-assessment 
    (assessment-type (string-ascii 50))
    (scores (list 10 uint))
    (recommendations (list 5 (string-ascii 100)))
    (next-assessment-days uint)
  )
  (let
    (
      (assessment-id (+ (var-get assessment-id-nonce) u1))
      (overall-score (calculate-overall-score scores))
    )
    (asserts! (> (len assessment-type) u0) err-invalid-input)
    (asserts! (> (len scores) u0) err-invalid-input)
    
    (map-set fitness-assessments
      { assessment-id: assessment-id }
      {
        user: tx-sender,
        assessment-type: assessment-type,
        scores: scores,
        overall-score: overall-score,
        recommendations: recommendations,
        assessed-at: stacks-block-height,
        next-assessment: (+ stacks-block-height next-assessment-days)
      }
    )
    
    (var-set assessment-id-nonce assessment-id)
    (ok assessment-id)
  )
)

(define-public (set-goal 
    (goal-type (string-ascii 50))
    (target-value uint)
    (target-date uint)
    (milestones (list 5 uint))
  )
  (begin
    (asserts! (> (len goal-type) u0) err-invalid-input)
    (asserts! (> target-value u0) err-invalid-metric)
    (asserts! (> target-date stacks-block-height) err-invalid-input)
    
    (map-set goal-tracking
      { user: tx-sender, goal-type: goal-type }
      {
        target-value: target-value,
        current-value: u0,
        target-date: target-date,
        progress-percentage: u0,
        is-achieved: false,
        milestones: milestones
      }
    )
    (ok true)
  )
)

(define-public (update-goal-progress (goal-type (string-ascii 50)) (current-value uint))
  (let
    (
      (goal-data (unwrap! (map-get? goal-tracking { user: tx-sender, goal-type: goal-type }) err-not-found))
      (progress-pct (/ (* current-value u100) (get target-value goal-data)))
      (is-achieved (>= current-value (get target-value goal-data)))
    )
    (map-set goal-tracking
      { user: tx-sender, goal-type: goal-type }
      (merge goal-data {
        current-value: current-value,
        progress-percentage: (if (> progress-pct u100) u100 progress-pct),
        is-achieved: is-achieved
      })
    )
    (ok is-achieved)
  )
)

(define-public (generate-workout-insights 
    (optimal-workout-time uint)
    (preferred-intensity uint)
    (recovery-pattern (string-ascii 50))
    (strength-areas (list 5 (string-ascii 50)))
    (improvement-areas (list 5 (string-ascii 50)))
    (motivation-factors (list 5 (string-ascii 50)))
  )
  (begin
    (asserts! (<= preferred-intensity u10) err-invalid-metric)
    (asserts! (> (len recovery-pattern) u0) err-invalid-input)
    
    (map-set workout-insights
      { user: tx-sender }
      {
        optimal-workout-time: optimal-workout-time,
        preferred-intensity: preferred-intensity,
        recovery-pattern: recovery-pattern,
        strength-areas: strength-areas,
        improvement-areas: improvement-areas,
        motivation-factors: motivation-factors
      }
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-performance-metric (metric-id uint))
  (map-get? performance-metrics { metric-id: metric-id })
)

(define-read-only (get-user-performance-summary (user principal))
  (default-to { total-workouts: u0, total-duration: u0, average-satisfaction: u0, current-streak: u0, longest-streak: u0, last-workout: u0, favorite-exercise: "", fitness-trend: "stable" }
             (map-get? user-performance-summary { user: user }))
)

(define-read-only (get-exercise-record (user principal) (exercise-name (string-ascii 100)))
  (default-to { best-weight: u0, best-reps: u0, best-time: u0, total-sessions: u0, improvement-rate: u0, last-performed: u0 }
             (map-get? exercise-records { user: user, exercise-name: exercise-name }))
)

(define-read-only (get-monthly-analytics (user principal) (month uint) (year uint))
  (default-to { workouts-completed: u0, total-time: u0, calories-burned: u0, average-intensity: u0, goals-achieved: u0, consistency-score: u0 }
             (map-get? monthly-analytics { user: user, month: month, year: year }))
)

(define-read-only (get-fitness-assessment (assessment-id uint))
  (map-get? fitness-assessments { assessment-id: assessment-id })
)

(define-read-only (get-goal-tracking (user principal) (goal-type (string-ascii 50)))
  (map-get? goal-tracking { user: user, goal-type: goal-type })
)

(define-read-only (get-workout-insights (user principal))
  (default-to { optimal-workout-time: u60, preferred-intensity: u5, recovery-pattern: "moderate", strength-areas: (list), improvement-areas: (list), motivation-factors: (list) }
             (map-get? workout-insights { user: user }))
)

(define-read-only (get-current-metric-id)
  (var-get metric-id-nonce)
)

(define-read-only (get-current-assessment-id)
  (var-get assessment-id-nonce)
)

(define-read-only (calculate-improvement-rate (user principal) (exercise-name (string-ascii 100)))
  (let
    (
      (record (get-exercise-record user exercise-name))
    )
    (if (> (get total-sessions record) u1)
        (/ (* (get best-weight record) u100) (get total-sessions record))
        u0)
  )
)

;; private functions
(define-private (update-exercise-record (exercise-name (string-ascii 100)) (metric-type (string-ascii 50)) (value uint))
  (let
    (
      (current-record (default-to { best-weight: u0, best-reps: u0, best-time: u0, total-sessions: u0, improvement-rate: u0, last-performed: u0 }
                                 (map-get? exercise-records { user: tx-sender, exercise-name: exercise-name })))
      (new-best-weight (if (is-eq metric-type "weight") (if (> value (get best-weight current-record)) value (get best-weight current-record)) (get best-weight current-record)))
      (new-best-reps (if (is-eq metric-type "reps") (if (> value (get best-reps current-record)) value (get best-reps current-record)) (get best-reps current-record)))
      (new-best-time (if (is-eq metric-type "time") (if (> value (get best-time current-record)) value (get best-time current-record)) (get best-time current-record)))
    )
    (map-set exercise-records
      { user: tx-sender, exercise-name: exercise-name }
      {
        best-weight: new-best-weight,
        best-reps: new-best-reps,
        best-time: new-best-time,
        total-sessions: (+ (get total-sessions current-record) u1),
        improvement-rate: u0, ;; Simplified calculation
        last-performed: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-private (calculate-fitness-trend (total-workouts uint) (current-streak uint))
  (if (and (> total-workouts u10) (> current-streak u3))
      "improving"
      (if (and (> total-workouts u5) (> current-streak u1))
          "stable"
          "declining"))
)

(define-private (calculate-overall-score (scores (list 10 uint)))
  ;; Simplified average calculation
  (if (> (len scores) u0)
      (/ (fold + scores u0) (len scores))
      u0)
)

