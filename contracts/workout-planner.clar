;; title: workout-planner
;; version: 1.0.0
;; summary: Smart contract for designing and managing personalized workout programs
;; description: AI-based personal trainer system for creating workout plans and tracking enrollment

;; constants
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-enrolled (err u103))
(define-constant err-not-enrolled (err u104))
(define-constant err-program-not-published (err u105))
(define-constant err-invalid-difficulty (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-session-exists (err u108))
(define-constant err-invalid-duration (err u109))

;; data vars
(define-data-var contract-owner principal tx-sender)
(define-data-var program-id-nonce uint u0)
(define-data-var session-id-nonce uint u0)

;; data maps
(define-map workout-programs
  { program-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 300),
    creator: principal,
    difficulty: uint,
    duration-weeks: uint,
    target-goals: (list 5 (string-ascii 50)),
    equipment-needed: (list 10 (string-ascii 50)),
    created-at: uint,
    is-published: bool,
    total-enrollments: uint,
    category: (string-ascii 50)
  }
)

(define-map program-enrollments
  { program-id: uint, user: principal }
  {
    enrolled-at: uint,
    current-week: uint,
    sessions-completed: uint,
    is-active: bool,
    completion-percentage: uint
  }
)

(define-map workout-sessions
  { session-id: uint }
  {
    program-id: uint,
    week-number: uint,
    session-name: (string-ascii 100),
    exercises: (list 10 (string-ascii 50)),
    target-duration: uint,
    difficulty: uint,
    focus-area: (string-ascii 50),
    instructions: (string-ascii 500)
  }
)

(define-map session-completions
  { program-id: uint, user: principal, session-id: uint }
  {
    completed-at: uint,
    duration-minutes: uint,
    difficulty-rating: uint,
    notes: (string-ascii 200),
    satisfaction-score: uint
  }
)

(define-map user-fitness-profiles
  { user: principal }
  {
    fitness-level: uint,
    goals: (list 5 (string-ascii 50)),
    available-equipment: (list 10 (string-ascii 50)),
    workout-frequency: uint,
    preferred-duration: uint,
    medical-restrictions: (list 5 (string-ascii 50))
  }
)

(define-map program-ratings
  { program-id: uint, user: principal }
  {
    rating: uint,
    review: (string-ascii 300),
    rated-at: uint
  }
)

;; public functions
(define-public (create-workout-program 
    (name (string-ascii 100))
    (description (string-ascii 300))
    (difficulty uint)
    (duration-weeks uint)
    (target-goals (list 5 (string-ascii 50)))
    (equipment-needed (list 10 (string-ascii 50)))
    (category (string-ascii 50))
  )
  (let
    (
      (program-id (+ (var-get program-id-nonce) u1))
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (and (>= difficulty u1) (<= difficulty u5)) err-invalid-difficulty)
    (asserts! (and (>= duration-weeks u1) (<= duration-weeks u52)) err-invalid-duration)
    (asserts! (> (len category) u0) err-invalid-input)
    
    (map-set workout-programs
      { program-id: program-id }
      {
        name: name,
        description: description,
        creator: tx-sender,
        difficulty: difficulty,
        duration-weeks: duration-weeks,
        target-goals: target-goals,
        equipment-needed: equipment-needed,
        created-at: stacks-block-height,
        is-published: false,
        total-enrollments: u0,
        category: category
      }
    )
    
    (var-set program-id-nonce program-id)
    (ok program-id)
  )
)

(define-public (publish-program (program-id uint))
  (let
    (
      (program-data (unwrap! (map-get? workout-programs { program-id: program-id }) err-not-found))
    )
    (asserts! (is-eq (get creator program-data) tx-sender) err-unauthorized)
    
    (map-set workout-programs
      { program-id: program-id }
      (merge program-data { is-published: true })
    )
    (ok true)
  )
)

(define-public (enroll-in-program (program-id uint))
  (let
    (
      (program-data (unwrap! (map-get? workout-programs { program-id: program-id }) err-not-found))
      (existing-enrollment (map-get? program-enrollments { program-id: program-id, user: tx-sender }))
    )
    (asserts! (get is-published program-data) err-program-not-published)
    (asserts! (is-none existing-enrollment) err-already-enrolled)
    
    (map-set program-enrollments
      { program-id: program-id, user: tx-sender }
      {
        enrolled-at: stacks-block-height,
        current-week: u1,
        sessions-completed: u0,
        is-active: true,
        completion-percentage: u0
      }
    )
    
    (map-set workout-programs
      { program-id: program-id }
      (merge program-data { total-enrollments: (+ (get total-enrollments program-data) u1) })
    )
    
    (ok true)
  )
)

(define-public (create-session 
    (program-id uint)
    (week-number uint)
    (session-name (string-ascii 100))
    (exercises (list 10 (string-ascii 50)))
    (target-duration uint)
    (difficulty uint)
    (focus-area (string-ascii 50))
    (instructions (string-ascii 500))
  )
  (let
    (
      (program-data (unwrap! (map-get? workout-programs { program-id: program-id }) err-not-found))
      (session-id (+ (var-get session-id-nonce) u1))
    )
    (asserts! (is-eq (get creator program-data) tx-sender) err-unauthorized)
    (asserts! (<= week-number (get duration-weeks program-data)) err-invalid-input)
    (asserts! (> (len session-name) u0) err-invalid-input)
    
    (map-set workout-sessions
      { session-id: session-id }
      {
        program-id: program-id,
        week-number: week-number,
        session-name: session-name,
        exercises: exercises,
        target-duration: target-duration,
        difficulty: difficulty,
        focus-area: focus-area,
        instructions: instructions
      }
    )
    
    (var-set session-id-nonce session-id)
    (ok session-id)
  )
)

(define-public (complete-session 
    (program-id uint)
    (session-id uint)
    (duration-minutes uint)
    (difficulty-rating uint)
    (notes (string-ascii 200))
    (satisfaction-score uint)
  )
  (let
    (
      (enrollment-data (unwrap! (map-get? program-enrollments { program-id: program-id, user: tx-sender }) err-not-enrolled))
      (existing-completion (map-get? session-completions { program-id: program-id, user: tx-sender, session-id: session-id }))
    )
    (asserts! (is-none existing-completion) err-session-exists)
    (asserts! (get is-active enrollment-data) err-not-enrolled)
    (asserts! (<= difficulty-rating u10) err-invalid-input)
    (asserts! (<= satisfaction-score u10) err-invalid-input)
    
    (map-set session-completions
      { program-id: program-id, user: tx-sender, session-id: session-id }
      {
        completed-at: stacks-block-height,
        duration-minutes: duration-minutes,
        difficulty-rating: difficulty-rating,
        notes: notes,
        satisfaction-score: satisfaction-score
      }
    )
    
    (map-set program-enrollments
      { program-id: program-id, user: tx-sender }
      (merge enrollment-data { sessions-completed: (+ (get sessions-completed enrollment-data) u1) })
    )
    
    (ok true)
  )
)

(define-public (update-fitness-profile 
    (fitness-level uint)
    (goals (list 5 (string-ascii 50)))
    (available-equipment (list 10 (string-ascii 50)))
    (workout-frequency uint)
    (preferred-duration uint)
    (medical-restrictions (list 5 (string-ascii 50)))
  )
  (begin
    (asserts! (and (>= fitness-level u1) (<= fitness-level u5)) err-invalid-input)
    (asserts! (<= workout-frequency u7) err-invalid-input)
    
    (map-set user-fitness-profiles
      { user: tx-sender }
      {
        fitness-level: fitness-level,
        goals: goals,
        available-equipment: available-equipment,
        workout-frequency: workout-frequency,
        preferred-duration: preferred-duration,
        medical-restrictions: medical-restrictions
      }
    )
    (ok true)
  )
)

(define-public (rate-program (program-id uint) (rating uint) (review (string-ascii 300)))
  (let
    (
      (enrollment-data (unwrap! (map-get? program-enrollments { program-id: program-id, user: tx-sender }) err-not-enrolled))
    )
    (asserts! (>= (get sessions-completed enrollment-data) u1) err-invalid-input)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-input)
    
    (map-set program-ratings
      { program-id: program-id, user: tx-sender }
      {
        rating: rating,
        review: review,
        rated-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-workout-program (program-id uint))
  (map-get? workout-programs { program-id: program-id })
)

(define-read-only (get-program-enrollment (program-id uint) (user principal))
  (map-get? program-enrollments { program-id: program-id, user: user })
)

(define-read-only (get-workout-session (session-id uint))
  (map-get? workout-sessions { session-id: session-id })
)

(define-read-only (get-session-completion (program-id uint) (user principal) (session-id uint))
  (map-get? session-completions { program-id: program-id, user: user, session-id: session-id })
)

(define-read-only (get-user-fitness-profile (user principal))
  (default-to { fitness-level: u1, goals: (list), available-equipment: (list), workout-frequency: u3, preferred-duration: u30, medical-restrictions: (list) }
             (map-get? user-fitness-profiles { user: user }))
)

(define-read-only (get-program-rating (program-id uint) (user principal))
  (map-get? program-ratings { program-id: program-id, user: user })
)

(define-read-only (get-current-program-id)
  (var-get program-id-nonce)
)

(define-read-only (get-current-session-id)
  (var-get session-id-nonce)
)

(define-read-only (is-user-enrolled (program-id uint) (user principal))
  (is-some (map-get? program-enrollments { program-id: program-id, user: user }))
)

