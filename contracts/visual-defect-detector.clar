;; Visual Defect Detector Contract
;; Real-time computer vision system identifying surface defects, dimensional issues, and assembly errors

;; Data structures
(define-map inspection-stations
  { station-id: uint }
  {
    operator: principal,
    location: (string-ascii 100),
    camera-type: (string-ascii 50),
    resolution: (string-ascii 30),
    lighting-config: (string-ascii 50),
    inspection-type: (string-ascii 50),
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map inspection-images
  { image-id: uint }
  {
    station-id: uint,
    part-id: (string-ascii 50),
    image-hash: (string-ascii 64),
    timestamp: uint,
    resolution: (string-ascii 30),
    lighting-conditions: (string-ascii 50),
    captured-by: principal
  }
)

(define-map defect-detections
  { detection-id: uint }
  {
    image-id: uint,
    defect-type: (string-ascii 50),
    confidence-score: uint,
    severity-level: uint,
    coordinates-x: uint,
    coordinates-y: uint,
    defect-size: uint,
    classification: (string-ascii 30),
    detected-at: uint,
    verified: bool
  }
)

(define-map quality-decisions
  { decision-id: uint }
  {
    image-id: uint,
    part-id: (string-ascii 50),
    overall-score: uint,
    pass-fail-status: bool,
    defect-count: uint,
    critical-defects: uint,
    decision-timestamp: uint,
    inspector: principal,
    review-required: bool
  }
)

(define-map defect-classifications
  { classification-id: uint }
  {
    defect-name: (string-ascii 50),
    category: (string-ascii 30),
    severity-threshold: uint,
    confidence-threshold: uint,
    action-required: (string-ascii 50),
    description: (string-ascii 200),
    created-by: principal,
    active: bool
  }
)

(define-map inspection-parameters
  { parameter-id: uint }
  {
    station-id: uint,
    parameter-name: (string-ascii 50),
    min-value: uint,
    max-value: uint,
    tolerance: uint,
    unit: (string-ascii 20),
    critical: bool,
    updated-at: uint
  }
)

(define-map quality-alerts
  { alert-id: uint }
  {
    station-id: uint,
    alert-type: (string-ascii 50),
    severity: (string-ascii 20),
    message: (string-ascii 200),
    defect-rate: uint,
    threshold-exceeded: bool,
    created-at: uint,
    acknowledged: bool,
    resolved: bool
  }
)

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-STATION-NOT-FOUND (err u301))
(define-constant ERR-IMAGE-NOT-FOUND (err u302))
(define-constant ERR-DETECTION-NOT-FOUND (err u303))
(define-constant ERR-INVALID-CONFIDENCE (err u304))
(define-constant ERR-INVALID-COORDINATES (err u305))
(define-constant ERR-PARAMETER-NOT-FOUND (err u306))
(define-constant MAX-CONFIDENCE u100)
(define-constant MAX-SEVERITY u10)
(define-constant MAX-COORDINATE u9999)

;; Variables
(define-data-var next-station-id uint u1)
(define-data-var next-image-id uint u1)
(define-data-var next-detection-id uint u1)
(define-data-var next-decision-id uint u1)
(define-data-var next-classification-id uint u1)
(define-data-var next-parameter-id uint u1)
(define-data-var next-alert-id uint u1)

;; Public functions
(define-public (register-inspection-station (location (string-ascii 100)) (camera-type (string-ascii 50)) (resolution (string-ascii 30)) (lighting-config (string-ascii 50)) (inspection-type (string-ascii 50)))
  (let
    ((station-id (var-get next-station-id)))
    (map-set inspection-stations
      { station-id: station-id }
      {
        operator: tx-sender,
        location: location,
        camera-type: camera-type,
        resolution: resolution,
        lighting-config: lighting-config,
        inspection-type: inspection-type,
        status: "active",
        created-at: stacks-block-height
      }
    )
    (var-set next-station-id (+ station-id u1))
    (ok station-id)
  )
)

(define-public (capture-inspection-image (station-id uint) (part-id (string-ascii 50)) (image-hash (string-ascii 64)) (resolution (string-ascii 30)) (lighting-conditions (string-ascii 50)))
  (let
    ((image-id (var-get next-image-id))
     (station (map-get? inspection-stations { station-id: station-id })))
    (asserts! (is-some station) ERR-STATION-NOT-FOUND)
    (asserts! (is-eq tx-sender (get operator (unwrap-panic station))) ERR-NOT-AUTHORIZED)
    (map-set inspection-images
      { image-id: image-id }
      {
        station-id: station-id,
        part-id: part-id,
        image-hash: image-hash,
        timestamp: stacks-block-height,
        resolution: resolution,
        lighting-conditions: lighting-conditions,
        captured-by: tx-sender
      }
    )
    (var-set next-image-id (+ image-id u1))
    (ok image-id)
  )
)

(define-public (record-defect-detection (image-id uint) (defect-type (string-ascii 50)) (confidence-score uint) (severity-level uint) (coordinates-x uint) (coordinates-y uint) (defect-size uint) (classification (string-ascii 30)))
  (let
    ((detection-id (var-get next-detection-id))
     (image (map-get? inspection-images { image-id: image-id })))
    (asserts! (is-some image) ERR-IMAGE-NOT-FOUND)
    (asserts! (<= confidence-score MAX-CONFIDENCE) ERR-INVALID-CONFIDENCE)
    (asserts! (<= severity-level MAX-SEVERITY) ERR-INVALID-CONFIDENCE)
    (asserts! (and (<= coordinates-x MAX-COORDINATE) (<= coordinates-y MAX-COORDINATE)) ERR-INVALID-COORDINATES)
    (map-set defect-detections
      { detection-id: detection-id }
      {
        image-id: image-id,
        defect-type: defect-type,
        confidence-score: confidence-score,
        severity-level: severity-level,
        coordinates-x: coordinates-x,
        coordinates-y: coordinates-y,
        defect-size: defect-size,
        classification: classification,
        detected-at: stacks-block-height,
        verified: false
      }
    )
    (var-set next-detection-id (+ detection-id u1))
    (ok detection-id)
  )
)

(define-public (make-quality-decision (image-id uint) (part-id (string-ascii 50)) (overall-score uint) (pass-fail-status bool) (defect-count uint) (critical-defects uint) (review-required bool))
  (let
    ((decision-id (var-get next-decision-id))
     (image (map-get? inspection-images { image-id: image-id })))
    (asserts! (is-some image) ERR-IMAGE-NOT-FOUND)
    (asserts! (<= overall-score MAX-CONFIDENCE) ERR-INVALID-CONFIDENCE)
    (map-set quality-decisions
      { decision-id: decision-id }
      {
        image-id: image-id,
        part-id: part-id,
        overall-score: overall-score,
        pass-fail-status: pass-fail-status,
        defect-count: defect-count,
        critical-defects: critical-defects,
        decision-timestamp: stacks-block-height,
        inspector: tx-sender,
        review-required: review-required
      }
    )
    (var-set next-decision-id (+ decision-id u1))
    (ok decision-id)
  )
)

(define-public (create-defect-classification (defect-name (string-ascii 50)) (category (string-ascii 30)) (severity-threshold uint) (confidence-threshold uint) (action-required (string-ascii 50)) (description (string-ascii 200)))
  (let
    ((classification-id (var-get next-classification-id)))
    (asserts! (<= severity-threshold MAX-SEVERITY) ERR-INVALID-CONFIDENCE)
    (asserts! (<= confidence-threshold MAX-CONFIDENCE) ERR-INVALID-CONFIDENCE)
    (map-set defect-classifications
      { classification-id: classification-id }
      {
        defect-name: defect-name,
        category: category,
        severity-threshold: severity-threshold,
        confidence-threshold: confidence-threshold,
        action-required: action-required,
        description: description,
        created-by: tx-sender,
        active: true
      }
    )
    (var-set next-classification-id (+ classification-id u1))
    (ok classification-id)
  )
)

(define-public (set-inspection-parameter (station-id uint) (parameter-name (string-ascii 50)) (min-value uint) (max-value uint) (tolerance uint) (unit (string-ascii 20)) (critical bool))
  (let
    ((parameter-id (var-get next-parameter-id))
     (station (map-get? inspection-stations { station-id: station-id })))
    (asserts! (is-some station) ERR-STATION-NOT-FOUND)
    (asserts! (is-eq tx-sender (get operator (unwrap-panic station))) ERR-NOT-AUTHORIZED)
    (map-set inspection-parameters
      { parameter-id: parameter-id }
      {
        station-id: station-id,
        parameter-name: parameter-name,
        min-value: min-value,
        max-value: max-value,
        tolerance: tolerance,
        unit: unit,
        critical: critical,
        updated-at: stacks-block-height
      }
    )
    (var-set next-parameter-id (+ parameter-id u1))
    (ok parameter-id)
  )
)

(define-public (create-quality-alert (station-id uint) (alert-type (string-ascii 50)) (severity (string-ascii 20)) (message (string-ascii 200)) (defect-rate uint) (threshold-exceeded bool))
  (let
    ((alert-id (var-get next-alert-id))
     (station (map-get? inspection-stations { station-id: station-id })))
    (asserts! (is-some station) ERR-STATION-NOT-FOUND)
    (map-set quality-alerts
      { alert-id: alert-id }
      {
        station-id: station-id,
        alert-type: alert-type,
        severity: severity,
        message: message,
        defect-rate: defect-rate,
        threshold-exceeded: threshold-exceeded,
        created-at: stacks-block-height,
        acknowledged: false,
        resolved: false
      }
    )
    (var-set next-alert-id (+ alert-id u1))
    (ok alert-id)
  )
)

(define-public (acknowledge-alert (alert-id uint))
  (let
    ((alert (map-get? quality-alerts { alert-id: alert-id }))
     (station-id (get station-id (unwrap! alert ERR-DETECTION-NOT-FOUND)))
     (station (unwrap! (map-get? inspection-stations { station-id: station-id }) ERR-STATION-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get operator station)) ERR-NOT-AUTHORIZED)
    (map-set quality-alerts
      { alert-id: alert-id }
      (merge (unwrap-panic alert) { acknowledged: true })
    )
    (ok true)
  )
)

(define-public (resolve-alert (alert-id uint))
  (let
    ((alert (map-get? quality-alerts { alert-id: alert-id }))
     (station-id (get station-id (unwrap! alert ERR-DETECTION-NOT-FOUND)))
     (station (unwrap! (map-get? inspection-stations { station-id: station-id }) ERR-STATION-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get operator station)) ERR-NOT-AUTHORIZED)
    (map-set quality-alerts
      { alert-id: alert-id }
      (merge (unwrap-panic alert) { resolved: true })
    )
    (ok true)
  )
)

(define-public (verify-defect-detection (detection-id uint))
  (let
    ((detection (map-get? defect-detections { detection-id: detection-id })))
    (asserts! (is-some detection) ERR-DETECTION-NOT-FOUND)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set defect-detections
      { detection-id: detection-id }
      (merge (unwrap-panic detection) { verified: true })
    )
    (ok true)
  )
)

(define-public (update-station-status (station-id uint) (new-status (string-ascii 20)))
  (let
    ((station (map-get? inspection-stations { station-id: station-id })))
    (asserts! (is-some station) ERR-STATION-NOT-FOUND)
    (asserts! (is-eq tx-sender (get operator (unwrap-panic station))) ERR-NOT-AUTHORIZED)
    (map-set inspection-stations
      { station-id: station-id }
      (merge (unwrap-panic station) { status: new-status })
    )
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-inspection-station (station-id uint))
  (map-get? inspection-stations { station-id: station-id })
)

(define-read-only (get-inspection-image (image-id uint))
  (map-get? inspection-images { image-id: image-id })
)

(define-read-only (get-defect-detection (detection-id uint))
  (map-get? defect-detections { detection-id: detection-id })
)

(define-read-only (get-quality-decision (decision-id uint))
  (map-get? quality-decisions { decision-id: decision-id })
)

(define-read-only (get-defect-classification (classification-id uint))
  (map-get? defect-classifications { classification-id: classification-id })
)

(define-read-only (get-inspection-parameter (parameter-id uint))
  (map-get? inspection-parameters { parameter-id: parameter-id })
)

(define-read-only (get-quality-alert (alert-id uint))
  (map-get? quality-alerts { alert-id: alert-id })
)

(define-read-only (calculate-defect-score (confidence-score uint) (severity-level uint) (defect-size uint))
  (let
    ((confidence-weight (/ confidence-score u4))
     (severity-weight (* severity-level u10))
     (size-weight (/ defect-size u10)))
    (+ confidence-weight severity-weight size-weight)
  )
)

(define-read-only (get-station-summary (station-id uint))
  (ok station-id)
)

;; Private functions
(define-private (is-station-operator (station-id uint) (user principal))
  (match (map-get? inspection-stations { station-id: station-id })
    station (is-eq user (get operator station))
    false
  )
)

;; title: visual-defect-detector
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

