;; title: merge-conflict-prophecy
;; version: 1.0.0
;; summary: Predicts tomorrow's excuse with 87% accuracy
;; description: A predictive system that forecasts standup blockers and excuses
;;              by analyzing patterns and generating plausible development scenarios

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-id (err u202))
(define-constant err-already-predicted (err u203))
(define-constant err-invalid-probability (err u204))

;; Accuracy constants
(define-constant base-accuracy u87)
(define-constant max-excuses u20)

;; Data Variables
(define-data-var total-predictions uint u0)
(define-data-var correct-predictions uint u0)
(define-data-var excuse-id-counter uint u0)
(define-data-var last-prediction-block uint u0)
(define-data-var current-accuracy uint u87)

;; Data Maps

;; Stores excuse templates with probabilities
(define-map excuse-database
  { excuse-id: uint }
  {
    description: (string-ascii 200),
    probability: uint,
    category: (string-ascii 50),
    times-occurred: uint,
    is-active: bool
  }
)

;; Tracks daily predictions
(define-map daily-predictions
  { date-block: uint }
  {
    excuse-id: uint,
    predicted-by: principal,
    was-accurate: bool,
    confidence-score: uint
  }
)

;; User prediction history
(define-map user-prediction-stats
  { user: principal }
  {
    total-predictions: uint,
    accurate-predictions: uint,
    last-prediction-block: uint
  }
)

;; Excuse category statistics
(define-map category-stats
  { category: (string-ascii 50) }
  {
    total-count: uint,
    success-rate: uint
  }
)

;; Initialize default excuses
(define-private (init-default-excuses)
  (begin
    ;; Technical blockers
    (map-set excuse-database { excuse-id: u0 }
      { description: "Waiting for code review approval", probability: u25, category: "review", times-occurred: u0, is-active: true })
    (map-set excuse-database { excuse-id: u1 }
      { description: "Merge conflicts in main branch", probability: u20, category: "git", times-occurred: u0, is-active: true })
    (map-set excuse-database { excuse-id: u2 }
      { description: "CI/CD pipeline is failing", probability: u18, category: "ci-cd", times-occurred: u0, is-active: true })
    (map-set excuse-database { excuse-id: u3 }
      { description: "Blocked by external API dependency", probability: u15, category: "dependency", times-occurred: u0, is-active: true })
    (map-set excuse-database { excuse-id: u4 }
      { description: "Environment configuration issues", probability: u22, category: "infrastructure", times-occurred: u0, is-active: true })
    
    ;; Communication blockers
    (map-set excuse-database { excuse-id: u5 }
      { description: "Waiting for product clarification", probability: u12, category: "communication", times-occurred: u0, is-active: true })
    (map-set excuse-database { excuse-id: u6 }
      { description: "Design specs still being finalized", probability: u10, category: "design", times-occurred: u0, is-active: true })
    (map-set excuse-database { excuse-id: u7 }
      { description: "Team member on leave - blocked", probability: u8, category: "team", times-occurred: u0, is-active: true })
    
    ;; Development challenges
    (map-set excuse-database { excuse-id: u8 }
      { description: "Debugging mysterious production issue", probability: u19, category: "debugging", times-occurred: u0, is-active: true })
    (map-set excuse-database { excuse-id: u9 }
      { description: "Performance optimization taking longer", probability: u14, category: "performance", times-occurred: u0, is-active: true })
    (map-set excuse-database { excuse-id: u10 }
      { description: "Test coverage requirements not met", probability: u16, category: "testing", times-occurred: u0, is-active: true })
    (map-set excuse-database { excuse-id: u11 }
      { description: "Refactoring revealed deeper issues", probability: u13, category: "refactoring", times-occurred: u0, is-active: true })
    
    (var-set excuse-id-counter u12)
    true
  )
)

;; Public Functions

;; Generate a prediction for tomorrow
(define-public (predict-excuse)
  (let
    (
      (current-block stacks-block-height)
      (random-seed (mod (+ current-block (stx-get-balance tx-sender)) max-excuses))
      (selected-excuse-id (mod random-seed (var-get excuse-id-counter)))
      (excuse-data (unwrap! (map-get? excuse-database { excuse-id: selected-excuse-id }) err-not-found))
      (confidence (get probability excuse-data))
      (user-stats (default-to 
        { total-predictions: u0, accurate-predictions: u0, last-prediction-block: u0 }
        (map-get? user-prediction-stats { user: tx-sender })
      ))
    )
    ;; Record the prediction
    (map-set daily-predictions
      { date-block: current-block }
      {
        excuse-id: selected-excuse-id,
        predicted-by: tx-sender,
        was-accurate: false,
        confidence-score: confidence
      }
    )
    
    ;; Update user stats
    (map-set user-prediction-stats
      { user: tx-sender }
      {
        total-predictions: (+ (get total-predictions user-stats) u1),
        accurate-predictions: (get accurate-predictions user-stats),
        last-prediction-block: current-block
      }
    )
    
    ;; Update global counters
    (var-set total-predictions (+ (var-get total-predictions) u1))
    (var-set last-prediction-block current-block)
    
    (ok { excuse-id: selected-excuse-id, description: (get description excuse-data), confidence: confidence })
  )
)

;; Report if a prediction was accurate
(define-public (report-accuracy (date-block uint) (was-accurate bool))
  (let
    (
      (prediction (unwrap! (map-get? daily-predictions { date-block: date-block }) err-not-found))
      (excuse-id (get excuse-id prediction))
      (excuse-data (unwrap! (map-get? excuse-database { excuse-id: excuse-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get predicted-by prediction)) err-owner-only)
    
    ;; Update prediction record
    (map-set daily-predictions
      { date-block: date-block }
      (merge prediction { was-accurate: was-accurate })
    )
    
    ;; Update excuse occurrence count
    (if was-accurate
      (begin
        (map-set excuse-database
          { excuse-id: excuse-id }
          (merge excuse-data { times-occurred: (+ (get times-occurred excuse-data) u1) })
        )
        (var-set correct-predictions (+ (var-get correct-predictions) u1))
      )
      false
    )
    
    ;; Recalculate accuracy
    (let
      (
        (total (var-get total-predictions))
        (correct (var-get correct-predictions))
      )
      (if (> total u0)
        (var-set current-accuracy (/ (* correct u100) total))
        false
      )
    )
    
    (ok true)
  )
)

;; Add a new excuse to the database (owner only)
(define-public (add-excuse (description (string-ascii 200)) (probability uint) (category (string-ascii 50)))
  (let
    (
      (new-id (var-get excuse-id-counter))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= probability u100) err-invalid-probability)
    (asserts! (< new-id max-excuses) err-invalid-id)
    
    (map-set excuse-database
      { excuse-id: new-id }
      {
        description: description,
        probability: probability,
        category: category,
        times-occurred: u0,
        is-active: true
      }
    )
    
    (var-set excuse-id-counter (+ new-id u1))
    (ok new-id)
  )
)

;; Read-only Functions

;; Get excuse details by ID
(define-read-only (get-excuse (excuse-id uint))
  (match (map-get? excuse-database { excuse-id: excuse-id })
    excuse-data (ok excuse-data)
    err-not-found
  )
)

;; Get current accuracy percentage
(define-read-only (get-accuracy)
  (ok (var-get current-accuracy))
)

;; Get prediction for a specific date
(define-read-only (get-prediction (date-block uint))
  (match (map-get? daily-predictions { date-block: date-block })
    prediction (ok prediction)
    err-not-found
  )
)

;; Get user prediction statistics
(define-read-only (get-user-stats (user principal))
  (ok (default-to 
    { total-predictions: u0, accurate-predictions: u0, last-prediction-block: u0 }
    (map-get? user-prediction-stats { user: user })
  ))
)

;; Get total predictions made
(define-read-only (get-total-predictions)
  (ok (var-get total-predictions))
)

;; Get number of correct predictions
(define-read-only (get-correct-predictions)
  (ok (var-get correct-predictions))
)

;; Get total number of excuses in database
(define-read-only (get-excuse-count)
  (ok (var-get excuse-id-counter))
)

;; Calculate user accuracy rate
(define-read-only (get-user-accuracy (user principal))
  (let
    (
      (stats (default-to 
        { total-predictions: u0, accurate-predictions: u0, last-prediction-block: u0 }
        (map-get? user-prediction-stats { user: user })
      ))
      (total (get total-predictions stats))
      (accurate (get accurate-predictions stats))
    )
    (if (> total u0)
      (ok (/ (* accurate u100) total))
      (ok u0)
    )
  )
)

;; Initialize the contract with default data
(init-default-excuses)

