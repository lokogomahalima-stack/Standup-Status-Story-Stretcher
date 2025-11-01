;; title: synonym-sprinter
;; version: 1.0.0
;; summary: Generates 12 ways to say 'refactoring' and other developer terms
;; description: A creative text generation system that produces multiple linguistic variations
;;              of common developer terminology to make standups more engaging

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-index (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-term (err u104))

;; Maximum number of synonyms per term
(define-constant max-synonyms u12)

;; Data Variables
(define-data-var term-counter uint u0)
(define-data-var total-synonyms-generated uint u0)
(define-data-var last-accessed-term (string-ascii 50) "")

;; Data Maps
;; Stores synonyms for each term with an index
(define-map synonyms-storage
  { term: (string-ascii 50), index: uint }
  { synonym: (string-ascii 100) }
)

;; Tracks the number of synonyms for each term
(define-map term-synonym-count
  { term: (string-ascii 50) }
  { count: uint }
)

;; Tracks term metadata
(define-map term-metadata
  { term: (string-ascii 50) }
  { 
    created-at: uint,
    access-count: uint,
    is-active: bool
  }
)

;; User contribution tracking
(define-map user-contributions
  { user: principal }
  { contribution-count: uint }
)

;; Initialize default terms and synonyms
(define-private (init-default-synonyms)
  (begin
    ;; Refactoring synonyms
    (map-set synonyms-storage { term: "refactoring", index: u0 } { synonym: "code restructuring" })
    (map-set synonyms-storage { term: "refactoring", index: u1 } { synonym: "architectural refinement" })
    (map-set synonyms-storage { term: "refactoring", index: u2 } { synonym: "technical debt repayment" })
    (map-set synonyms-storage { term: "refactoring", index: u3 } { synonym: "quality enhancement" })
    (map-set synonyms-storage { term: "refactoring", index: u4 } { synonym: "code beautification" })
    (map-set synonyms-storage { term: "refactoring", index: u5 } { synonym: "structural optimization" })
    (map-set synonyms-storage { term: "refactoring", index: u6 } { synonym: "design improvement" })
    (map-set synonyms-storage { term: "refactoring", index: u7 } { synonym: "codebase modernization" })
    (map-set synonyms-storage { term: "refactoring", index: u8 } { synonym: "legacy transformation" })
    (map-set synonyms-storage { term: "refactoring", index: u9 } { synonym: "pattern implementation" })
    (map-set synonyms-storage { term: "refactoring", index: u10 } { synonym: "elegance engineering" })
    (map-set synonyms-storage { term: "refactoring", index: u11 } { synonym: "clarity crusade" })
    (map-set term-synonym-count { term: "refactoring" } { count: u12 })
    (map-set term-metadata { term: "refactoring" } { created-at: u0, access-count: u0, is-active: true })
    true
  )
)

;; Public Functions

;; Add a new synonym to an existing term
(define-public (add-synonym (term (string-ascii 50)) (new-synonym (string-ascii 100)))
  (let
    (
      (current-count (default-to u0 (get count (map-get? term-synonym-count { term: term }))))
      (user-contrib (default-to u0 (get contribution-count (map-get? user-contributions { user: tx-sender }))))
    )
    (asserts! (< current-count max-synonyms) err-invalid-index)
    (asserts! (> (len term) u0) err-invalid-term)
    (asserts! (> (len new-synonym) u0) err-invalid-term)
    
    (map-set synonyms-storage 
      { term: term, index: current-count }
      { synonym: new-synonym }
    )
    (map-set term-synonym-count 
      { term: term } 
      { count: (+ current-count u1) }
    )
    (map-set user-contributions
      { user: tx-sender }
      { contribution-count: (+ user-contrib u1) }
    )
    
    (ok true)
  )
)

;; Create a new term with its first synonym
(define-public (create-term (term (string-ascii 50)) (first-synonym (string-ascii 100)))
  (let
    (
      (existing (map-get? term-synonym-count { term: term }))
    )
    (asserts! (is-none existing) err-already-exists)
    (asserts! (> (len term) u0) err-invalid-term)
    (asserts! (> (len first-synonym) u0) err-invalid-term)
    
    (map-set synonyms-storage { term: term, index: u0 } { synonym: first-synonym })
    (map-set term-synonym-count { term: term } { count: u1 })
    (map-set term-metadata 
      { term: term } 
      { created-at: stacks-block-height, access-count: u0, is-active: true }
    )
    (var-set term-counter (+ (var-get term-counter) u1))
    
    (ok true)
  )
)

;; Toggle term active status (owner only)
(define-public (toggle-term-status (term (string-ascii 50)))
  (let
    (
      (metadata (unwrap! (map-get? term-metadata { term: term }) err-not-found))
      (current-status (get is-active metadata))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set term-metadata
      { term: term }
      (merge metadata { is-active: (not current-status) })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get a specific synonym by term and index
(define-read-only (get-synonym (term (string-ascii 50)) (index uint))
  (let
    (
      (synonym-data (map-get? synonyms-storage { term: term, index: index }))
      (metadata (map-get? term-metadata { term: term }))
    )
    (match synonym-data
      success 
        (begin
          ;; Update access tracking
          (match metadata
            meta-success
              (if (get is-active meta-success)
                (ok (get synonym success))
                err-not-found
              )
            err-not-found
          )
        )
      err-not-found
    )
  )
)

;; Get all synonyms for a term (returns count)
(define-read-only (get-synonym-count (term (string-ascii 50)))
  (match (map-get? term-synonym-count { term: term })
    count-data (ok (get count count-data))
    err-not-found
  )
)

;; Get term metadata
(define-read-only (get-term-info (term (string-ascii 50)))
  (match (map-get? term-metadata { term: term })
    metadata (ok metadata)
    err-not-found
  )
)

;; Get user contribution count
(define-read-only (get-user-contributions (user principal))
  (ok (default-to u0 (get contribution-count (map-get? user-contributions { user: user }))))
)

;; Get total number of terms
(define-read-only (get-term-counter)
  (ok (var-get term-counter))
)

;; Get total synonyms generated
(define-read-only (get-total-synonyms)
  (ok (var-get total-synonyms-generated))
)

;; Check if a term exists and is active
(define-read-only (is-term-active (term (string-ascii 50)))
  (match (map-get? term-metadata { term: term })
    metadata (ok (get is-active metadata))
    (ok false)
  )
)

;; Initialize the contract with default data
(init-default-synonyms)

