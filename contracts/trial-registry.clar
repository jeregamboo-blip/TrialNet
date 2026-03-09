;; TrialNet - Decentralized Clinical Trials Registry
;; A transparent blockchain-based platform for clinical trial registration and results

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-trial-exists (err u104))
(define-constant err-institution-not-verified (err u105))
(define-constant err-invalid-phase (err u106))
(define-constant err-results-already-recorded (err u107))
(define-constant err-trial-not-completed (err u108))
(define-constant err-invalid-parameters (err u109))

;; Trial status constants
(define-constant status-registered u1)
(define-constant status-ongoing u2)
(define-constant status-completed u3)
(define-constant status-terminated u4)
(define-constant status-suspended u5)

;; Trial phases
(define-constant phase-preclinical u0)
(define-constant phase-1 u1)
(define-constant phase-2 u2)
(define-constant phase-3 u3)
(define-constant phase-4 u4)

;; Data Variables
(define-data-var next-trial-id uint u1)
(define-data-var total-trials uint u0)
(define-data-var total-institutions uint u0)
(define-data-var registry-active bool true)

;; Data Maps

;; Institution registry - tracks verified research institutions
(define-map institutions
  { institution-address: principal }
  {
    name: (string-ascii 100),
    country: (string-ascii 50),
    verification-date: uint,
    verified: bool,
    active: bool
  }
)

;; Trial registry - main trial data storage
(define-map trials
  { trial-id: uint }
  {
    title: (string-utf8 200),
    description: (string-utf8 1000),
    institution: principal,
    principal-investigator: (string-ascii 100),
    registration-date: uint,
    start-date: (optional uint),
    end-date: (optional uint),
    phase: uint,
    status: uint,
    participant-count-target: uint,
    participant-count-actual: (optional uint),
    primary-endpoint: (string-utf8 500),
    secondary-endpoints: (string-utf8 1000),
    inclusion-criteria: (string-utf8 500),
    exclusion-criteria: (string-utf8 500),
    study-type: (string-ascii 50),
    intervention: (string-utf8 300),
    control-group: (string-utf8 200),
    randomized: bool,
    blinded: bool,
    multicenter: bool,
    international: bool
  }
)

;; Trial results storage
(define-map trial-results
  { trial-id: uint }
  {
    primary-outcome: (string-utf8 1000),
    secondary-outcomes: (string-utf8 2000),
    statistical-significance: bool,
    p-value: (optional (string-ascii 20)),
    confidence-interval: (optional (string-ascii 50)),
    adverse-events: (string-utf8 1000),
    serious-adverse-events: uint,
    dropout-rate: uint,
    completion-rate: uint,
    publication-reference: (optional (string-utf8 200)),
    data-availability: bool,
    results-submitted-date: uint,
    peer-reviewed: bool
  }
)

;; Institution trial mapping - tracks trials per institution
(define-map institution-trials
  { institution: principal, trial-index: uint }
  { trial-id: uint }
)

;; Institution trial counts
(define-map institution-trial-counts
  { institution: principal }
  { count: uint }
)

;; Trial status history for audit trail
(define-map trial-status-history
  { trial-id: uint, status-index: uint }
  {
    previous-status: uint,
    new-status: uint,
    changed-by: principal,
    change-date: uint,
    reason: (string-utf8 200)
  }
)

;; Trial investigators - track multiple investigators per trial
(define-map trial-investigators
  { trial-id: uint, investigator-index: uint }
  {
    name: (string-ascii 100),
    role: (string-ascii 50),
    affiliation: (string-ascii 100)
  }
)

;; Public Functions

;; Register a new institution
(define-public (register-institution 
    (name (string-ascii 100))
    (country (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len name) u0) err-invalid-parameters)
    (asserts! (> (len country) u0) err-invalid-parameters)
    
    (map-set institutions
      { institution-address: tx-sender }
      {
        name: name,
        country: country,
        verification-date: stacks-block-height,
        verified: true,
        active: true
      }
    )
    
    (var-set total-institutions (+ (var-get total-institutions) u1))
    (ok true)
  )
)

;; Verify an institution (only contract owner)
(define-public (verify-institution (institution principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? institutions { institution-address: institution })) err-not-found)
    
    (map-set institutions
      { institution-address: institution }
      (merge 
        (unwrap-panic (map-get? institutions { institution-address: institution }))
        { verified: true, verification-date: stacks-block-height }
      )
    )
    (ok true)
  )
)

;; Register a new clinical trial
(define-public (register-trial
    (title (string-utf8 200))
    (description (string-utf8 1000))
    (principal-investigator (string-ascii 100))
    (phase uint)
    (participant-count-target uint)
    (primary-endpoint (string-utf8 500))
    (secondary-endpoints (string-utf8 1000))
    (inclusion-criteria (string-utf8 500))
    (exclusion-criteria (string-utf8 500))
    (study-type (string-ascii 50))
    (intervention (string-utf8 300))
    (control-group (string-utf8 200))
    (randomized bool)
    (blinded bool)
    (multicenter bool)
    (international bool))
  (let
    (
      (trial-id (var-get next-trial-id))
      (institution-data (unwrap! (map-get? institutions { institution-address: tx-sender }) err-institution-not-verified))
      (institution-count (default-to u0 (get count (map-get? institution-trial-counts { institution: tx-sender }))))
    )
    
    ;; Validate institution is verified and active
    (asserts! (get verified institution-data) err-institution-not-verified)
    (asserts! (get active institution-data) err-institution-not-verified)
    
    ;; Validate parameters
    (asserts! (> (len title) u0) err-invalid-parameters)
    (asserts! (> (len description) u0) err-invalid-parameters)
    (asserts! (> (len principal-investigator) u0) err-invalid-parameters)
    (asserts! (<= phase phase-4) err-invalid-phase)
    (asserts! (> participant-count-target u0) err-invalid-parameters)
    (asserts! (> (len primary-endpoint) u0) err-invalid-parameters)
    (asserts! (var-get registry-active) err-unauthorized)
    
    ;; Register the trial
    (map-set trials
      { trial-id: trial-id }
      {
        title: title,
        description: description,
        institution: tx-sender,
        principal-investigator: principal-investigator,
        registration-date: stacks-block-height,
        start-date: none,
        end-date: none,
        phase: phase,
        status: status-registered,
        participant-count-target: participant-count-target,
        participant-count-actual: none,
        primary-endpoint: primary-endpoint,
        secondary-endpoints: secondary-endpoints,
        inclusion-criteria: inclusion-criteria,
        exclusion-criteria: exclusion-criteria,
        study-type: study-type,
        intervention: intervention,
        control-group: control-group,
        randomized: randomized,
        blinded: blinded,
        multicenter: multicenter,
        international: international
      }
    )
    
    ;; Update institution trial mapping
    (map-set institution-trials
      { institution: tx-sender, trial-index: institution-count }
      { trial-id: trial-id }
    )
    
    ;; Update counters
    (map-set institution-trial-counts
      { institution: tx-sender }
      { count: (+ institution-count u1) }
    )
    
    (var-set next-trial-id (+ trial-id u1))
    (var-set total-trials (+ (var-get total-trials) u1))
    
    ;; Record initial status
    (map-set trial-status-history
      { trial-id: trial-id, status-index: u0 }
      {
        previous-status: u0,
        new-status: status-registered,
        changed-by: tx-sender,
        change-date: stacks-block-height,
        reason: u"Initial registration"
      }
    )
    
    (ok trial-id)
  )
)

;; Update trial status
(define-public (update-trial-status
    (trial-id uint)
    (new-status uint)
    (reason (string-utf8 200)))
  (let
    (
      (trial-data (unwrap! (map-get? trials { trial-id: trial-id }) err-not-found))
      (current-status (get status trial-data))
    )
    
    ;; Only trial institution can update status
    (asserts! (is-eq tx-sender (get institution trial-data)) err-unauthorized)
    (asserts! (<= new-status status-suspended) err-invalid-status)
    (asserts! (not (is-eq current-status new-status)) err-invalid-status)
    
    ;; Update trial status
    (map-set trials
      { trial-id: trial-id }
      (merge trial-data { status: new-status })
    )
    
    ;; Record status change in history
    (let ((status-count (get-trial-status-count trial-id)))
      (map-set trial-status-history
        { trial-id: trial-id, status-index: status-count }
        {
          previous-status: current-status,
          new-status: new-status,
          changed-by: tx-sender,
          change-date: stacks-block-height,
          reason: reason
        }
      )
    )
    
    (ok true)
  )
)

;; Start a trial
(define-public (start-trial (trial-id uint))
  (let
    ((trial-data (unwrap! (map-get? trials { trial-id: trial-id }) err-not-found)))
    
    (asserts! (is-eq tx-sender (get institution trial-data)) err-unauthorized)
    (asserts! (is-eq (get status trial-data) status-registered) err-invalid-status)
    
    (map-set trials
      { trial-id: trial-id }
      (merge trial-data 
        { 
          status: status-ongoing,
          start-date: (some stacks-block-height)
        }
      )
    )
    
    (ok true)
  )
)

;; Complete a trial
(define-public (complete-trial 
    (trial-id uint)
    (actual-participant-count uint))
  (let
    ((trial-data (unwrap! (map-get? trials { trial-id: trial-id }) err-not-found)))
    
    (asserts! (is-eq tx-sender (get institution trial-data)) err-unauthorized)
    (asserts! (is-eq (get status trial-data) status-ongoing) err-invalid-status)
    (asserts! (> actual-participant-count u0) err-invalid-parameters)
    
    (map-set trials
      { trial-id: trial-id }
      (merge trial-data 
        { 
          status: status-completed,
          end-date: (some stacks-block-height),
          participant-count-actual: (some actual-participant-count)
        }
      )
    )
    
    (ok true)
  )
)

;; Record trial results
(define-public (record-results
    (trial-id uint)
    (primary-outcome (string-utf8 1000))
    (secondary-outcomes (string-utf8 2000))
    (statistical-significance bool)
    (p-value (optional (string-ascii 20)))
    (confidence-interval (optional (string-ascii 50)))
    (adverse-events (string-utf8 1000))
    (serious-adverse-events uint)
    (dropout-rate uint)
    (completion-rate uint)
    (publication-reference (optional (string-utf8 200)))
    (data-availability bool)
    (peer-reviewed bool))
  (let
    ((trial-data (unwrap! (map-get? trials { trial-id: trial-id }) err-not-found)))
    
    ;; Only trial institution can record results
    (asserts! (is-eq tx-sender (get institution trial-data)) err-unauthorized)
    ;; Trial must be completed to record results
    (asserts! (is-eq (get status trial-data) status-completed) err-trial-not-completed)
    ;; Results cannot already exist
    (asserts! (is-none (map-get? trial-results { trial-id: trial-id })) err-results-already-recorded)
    ;; Validate completion rate
    (asserts! (<= completion-rate u100) err-invalid-parameters)
    (asserts! (<= dropout-rate u100) err-invalid-parameters)
    
    (map-set trial-results
      { trial-id: trial-id }
      {
        primary-outcome: primary-outcome,
        secondary-outcomes: secondary-outcomes,
        statistical-significance: statistical-significance,
        p-value: p-value,
        confidence-interval: confidence-interval,
        adverse-events: adverse-events,
        serious-adverse-events: serious-adverse-events,
        dropout-rate: dropout-rate,
        completion-rate: completion-rate,
        publication-reference: publication-reference,
        data-availability: data-availability,
        results-submitted-date: stacks-block-height,
        peer-reviewed: peer-reviewed
      }
    )
    
    (ok true)
  )
)

;; Add investigator to trial
(define-public (add-investigator
    (trial-id uint)
    (name (string-ascii 100))
    (role (string-ascii 50))
    (affiliation (string-ascii 100)))
  (let
    (
      (trial-data (unwrap! (map-get? trials { trial-id: trial-id }) err-not-found))
      (investigator-count (get-trial-investigator-count trial-id))
    )
    
    (asserts! (is-eq tx-sender (get institution trial-data)) err-unauthorized)
    (asserts! (> (len name) u0) err-invalid-parameters)
    (asserts! (> (len role) u0) err-invalid-parameters)
    
    (map-set trial-investigators
      { trial-id: trial-id, investigator-index: investigator-count }
      {
        name: name,
        role: role,
        affiliation: affiliation
      }
    )
    
    (ok investigator-count)
  )
)

;; Read-only Functions

;; Get trial information
(define-read-only (get-trial (trial-id uint))
  (map-get? trials { trial-id: trial-id })
)

;; Get trial results
(define-read-only (get-trial-results (trial-id uint))
  (map-get? trial-results { trial-id: trial-id })
)

;; Get institution information
(define-read-only (get-institution (institution principal))
  (map-get? institutions { institution-address: institution })
)

;; Check if institution is verified
(define-read-only (is-institution-verified (institution principal))
  (match (map-get? institutions { institution-address: institution })
    institution-data (get verified institution-data)
    false
  )
)

;; Get registry statistics
(define-read-only (get-registry-stats)
  {
    total-trials: (var-get total-trials),
    total-institutions: (var-get total-institutions),
    registry-active: (var-get registry-active),
    next-trial-id: (var-get next-trial-id)
  }
)

;; Get trials by institution
(define-read-only (get-institution-trial (institution principal) (trial-index uint))
  (map-get? institution-trials { institution: institution, trial-index: trial-index })
)

;; Get institution trial count
(define-read-only (get-institution-trial-count (institution principal))
  (default-to u0 (get count (map-get? institution-trial-counts { institution: institution })))
)

;; Get trial status history
(define-read-only (get-trial-status-history (trial-id uint) (status-index uint))
  (map-get? trial-status-history { trial-id: trial-id, status-index: status-index })
)

;; Get trial investigator
(define-read-only (get-trial-investigator (trial-id uint) (investigator-index uint))
  (map-get? trial-investigators { trial-id: trial-id, investigator-index: investigator-index })
)

;; Helper function to count trial status changes
(define-read-only (get-trial-status-count (trial-id uint))
  (let ((count u0))
    (if (is-some (map-get? trial-status-history { trial-id: trial-id, status-index: count }))
      (+ count u1)
      count
    )
  )
)

;; Helper function to count trial investigators
(define-read-only (get-trial-investigator-count (trial-id uint))
  (let ((count u0))
    (if (is-some (map-get? trial-investigators { trial-id: trial-id, investigator-index: count }))
      (+ count u1)
      count
    )
  )
)

;; Search trials by status
(define-read-only (get-trials-by-status (status uint))
  (ok status) ;; Simplified - in practice would need iteration
)

;; Admin Functions (Contract Owner Only)

;; Pause/unpause registry
(define-public (toggle-registry)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registry-active (not (var-get registry-active)))
    (ok (var-get registry-active))
  )
)

;; Deactivate institution
(define-public (deactivate-institution (institution principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? institutions { institution-address: institution })) err-not-found)
    
    (map-set institutions
      { institution-address: institution }
      (merge 
        (unwrap-panic (map-get? institutions { institution-address: institution }))
        { active: false }
      )
    )
    (ok true)
  )
)

