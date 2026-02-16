;; title: TelehealthX
;; version: 1.0.0
;; summary: Telemedicine adoption and digital health platform
;; description: A decentralized platform for managing telemedicine appointments,
;;              patient records, healthcare provider verification, and consultations

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-provider-not-verified (err u106))
(define-constant err-appointment-conflict (err u107))

;; data vars
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var total-appointments uint u0)
(define-data-var total-providers uint u0)
(define-data-var total-patients uint u0)

;; data maps
;; Patient profiles
(define-map patients
  principal
  {
    registered-at: uint,
    email-hash: (buff 32),
    active: bool
  }
)

;; Healthcare provider profiles
(define-map providers
  principal
  {
    registered-at: uint,
    specialty: (string-ascii 50),
    license-number-hash: (buff 32),
    consultation-fee: uint,
    verified: bool,
    active: bool,
    total-consultations: uint,
    rating-sum: uint,
    rating-count: uint
  }
)

;; Appointments
(define-map appointments
  uint
  {
    patient: principal,
    provider: principal,
    scheduled-time: uint,
    duration-minutes: uint,
    consultation-fee: uint,
    status: (string-ascii 20), ;; scheduled, completed, cancelled
    created-at: uint,
    completed-at: (optional uint),
    notes-hash: (optional (buff 32))
  }
)

;; Medical record access permissions
(define-map medical-record-access
  { patient: principal, provider: principal }
  {
    granted-at: uint,
    expires-at: (optional uint),
    access-level: (string-ascii 20) ;; read, write, full
  }
)

;; Provider verification requests
(define-map verification-requests
  principal
  {
    submitted-at: uint,
    credentials-hash: (buff 32),
    status: (string-ascii 20) ;; pending, approved, rejected
  }
)

;; public functions

;; Patient registration
(define-public (register-patient (email-hash (buff 32)))
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? patients caller)) err-already-exists)
    (map-set patients caller {
      registered-at: stacks-block-height,
      email-hash: email-hash,
      active: true
    })
    (var-set total-patients (+ (var-get total-patients) u1))
    (ok true)
  )
)

;; Provider registration
(define-public (register-provider
  (specialty (string-ascii 50))
  (license-hash (buff 32))
  (consultation-fee uint))
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? providers caller)) err-already-exists)
    (map-set providers caller {
      registered-at: stacks-block-height,
      specialty: specialty,
      license-number-hash: license-hash,
      consultation-fee: consultation-fee,
      verified: false,
      active: true,
      total-consultations: u0,
      rating-sum: u0,
      rating-count: u0
    })
    (map-set verification-requests caller {
      submitted-at: stacks-block-height,
      credentials-hash: license-hash,
      status: "pending"
    })
    (var-set total-providers (+ (var-get total-providers) u1))
    (ok true)
  )
)

;; Verify provider (admin only)
(define-public (verify-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? providers provider)
      provider-data
        (begin
          (map-set providers provider (merge provider-data { verified: true }))
          (match (map-get? verification-requests provider)
            request-data
              (begin
                (map-set verification-requests provider
                  (merge request-data { status: "approved" }))
                (ok true)
              )
            err-not-found
          )
        )
      err-not-found
    )
  )
)

;; Book an appointment
(define-public (book-appointment
  (provider principal)
  (scheduled-time uint)
  (duration-minutes uint))
  (let (
    (caller tx-sender)
    (appointment-id (+ (var-get total-appointments) u1))
  )
    ;; Verify patient is registered
    (asserts! (is-some (map-get? patients caller)) err-unauthorized)

    ;; Verify provider exists and is verified
    (match (map-get? providers provider)
      provider-data
        (begin
          (asserts! (get verified provider-data) err-provider-not-verified)
          (asserts! (get active provider-data) err-unauthorized)

          ;; Create appointment
          (map-set appointments appointment-id {
            patient: caller,
            provider: provider,
            scheduled-time: scheduled-time,
            duration-minutes: duration-minutes,
            consultation-fee: (get consultation-fee provider-data),
            status: "scheduled",
            created-at: stacks-block-height,
            completed-at: none,
            notes-hash: none
          })

          (var-set total-appointments appointment-id)
          (ok appointment-id)
        )
      err-not-found
    )
  )
)

;; Pay for consultation
(define-public (pay-consultation (appointment-id uint))
  (match (map-get? appointments appointment-id)
    appointment
      (let (
        (fee (get consultation-fee appointment))
        (platform-cut (/ (* fee (var-get platform-fee-percentage)) u100))
        (provider-payment (- fee platform-cut))
      )
        (asserts! (is-eq tx-sender (get patient appointment)) err-unauthorized)
        (asserts! (is-eq (get status appointment) "scheduled") err-invalid-status)

        ;; Transfer fee to provider
        (try! (stx-transfer? provider-payment tx-sender (get provider appointment)))

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-cut tx-sender contract-owner))

        (ok true)
      )
    err-not-found
  )
)

;; Complete appointment (provider only)
(define-public (complete-appointment
  (appointment-id uint)
  (notes-hash (buff 32)))
  (match (map-get? appointments appointment-id)
    appointment
      (begin
        (asserts! (is-eq tx-sender (get provider appointment)) err-unauthorized)
        (asserts! (is-eq (get status appointment) "scheduled") err-invalid-status)

        ;; Update appointment status
        (map-set appointments appointment-id
          (merge appointment {
            status: "completed",
            completed-at: (some stacks-block-height),
            notes-hash: (some notes-hash)
          })
        )

        ;; Update provider stats
        (match (map-get? providers tx-sender)
          provider-data
            (begin
              (map-set providers tx-sender
                (merge provider-data {
                  total-consultations: (+ (get total-consultations provider-data) u1)
                })
              )
              (ok true)
            )
          err-not-found
        )
      )
    err-not-found
  )
)

;; Cancel appointment
(define-public (cancel-appointment (appointment-id uint))
  (match (map-get? appointments appointment-id)
    appointment
      (begin
        ;; Only patient or provider can cancel
        (asserts!
          (or
            (is-eq tx-sender (get patient appointment))
            (is-eq tx-sender (get provider appointment))
          )
          err-unauthorized
        )
        (asserts! (is-eq (get status appointment) "scheduled") err-invalid-status)

        (map-set appointments appointment-id
          (merge appointment { status: "cancelled" })
        )
        (ok true)
      )
    err-not-found
  )
)

;; Grant medical record access
(define-public (grant-medical-access
  (provider principal)
  (access-level (string-ascii 20))
  (expires-at (optional uint)))
  (let ((caller tx-sender))
    ;; Verify caller is a patient
    (asserts! (is-some (map-get? patients caller)) err-unauthorized)

    ;; Verify provider exists and is verified
    (match (map-get? providers provider)
      provider-data
        (begin
          (asserts! (get verified provider-data) err-provider-not-verified)

          (map-set medical-record-access
            { patient: caller, provider: provider }
            {
              granted-at: stacks-block-height,
              expires-at: expires-at,
              access-level: access-level
            }
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Revoke medical record access
(define-public (revoke-medical-access (provider principal))
  (let ((caller tx-sender))
    (asserts! (is-some (map-get? patients caller)) err-unauthorized)
    (map-delete medical-record-access { patient: caller, provider: provider })
    (ok true)
  )
)

;; Rate provider
(define-public (rate-provider (provider principal) (rating uint))
  (let ((caller tx-sender))
    ;; Verify rating is between 1 and 5
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-status)

    ;; Verify caller is a patient
    (asserts! (is-some (map-get? patients caller)) err-unauthorized)

    ;; Update provider rating
    (match (map-get? providers provider)
      provider-data
        (begin
          (map-set providers provider
            (merge provider-data {
              rating-sum: (+ (get rating-sum provider-data) rating),
              rating-count: (+ (get rating-count provider-data) u1)
            })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Update consultation fee (provider only)
(define-public (update-consultation-fee (new-fee uint))
  (match (map-get? providers tx-sender)
    provider-data
      (begin
        (map-set providers tx-sender
          (merge provider-data { consultation-fee: new-fee })
        )
        (ok true)
      )
    err-not-found
  )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percentage u20) err-invalid-status) ;; Max 20%
    (var-set platform-fee-percentage new-fee-percentage)
    (ok true)
  )
)

;; read only functions

;; Get patient info
(define-read-only (get-patient (patient principal))
  (map-get? patients patient)
)

;; Get provider info
(define-read-only (get-provider (provider principal))
  (map-get? providers provider)
)

;; Get appointment info
(define-read-only (get-appointment (appointment-id uint))
  (map-get? appointments appointment-id)
)

;; Get medical record access
(define-read-only (get-medical-access (patient principal) (provider principal))
  (map-get? medical-record-access { patient: patient, provider: provider })
)

;; Check if provider has access to patient records
(define-read-only (has-medical-access (patient principal) (provider principal))
  (match (map-get? medical-record-access { patient: patient, provider: provider })
    access-data
      (match (get expires-at access-data)
        expiry
          (ok (> expiry stacks-block-height))
        (ok true) ;; No expiry means permanent access
      )
    (ok false)
  )
)

;; Get provider rating
(define-read-only (get-provider-rating (provider principal))
  (match (map-get? providers provider)
    provider-data
      (if (> (get rating-count provider-data) u0)
        (ok (/ (get rating-sum provider-data) (get rating-count provider-data)))
        (ok u0)
      )
    err-not-found
  )
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-appointments: (var-get total-appointments),
    total-providers: (var-get total-providers),
    total-patients: (var-get total-patients),
    platform-fee-percentage: (var-get platform-fee-percentage)
  })
)

;; Get verification request
(define-read-only (get-verification-request (provider principal))
  (map-get? verification-requests provider)
)
