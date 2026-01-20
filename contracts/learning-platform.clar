(define-constant err-invalid-amount (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-course-not-found (err u102))
(define-constant err-invalid-score (err u103))

(define-data-var course-counter uint u0)

(define-map courses
  { course-id: uint }
  {
    developer: principal,
    course-title: (string-ascii 70),
    content-modules: uint,
    engagement-rate: uint,
    creation-date: uint,
    optimization-level: uint
  }
)

(define-map student-progress
  { student: principal, course-id: uint }
  {
    modules-completed: uint,
    current-score: uint,
    time-spent-minutes: uint,
    last-activity: uint
  }
)

(define-map engagement-metrics
  { course-id: uint, metric-period: uint }
  {
    daily-active-users: uint,
    average-session-duration: uint,
    completion-rate: uint,
    satisfaction-score: uint
  }
)

(define-public (create-course
  (title (string-ascii 70))
  (modules uint))
  (let ((course-id (var-get course-counter)))
    (asserts! (> modules u0) err-invalid-amount)
    (map-set courses
      { course-id: course-id }
      {
        developer: tx-sender,
        course-title: title,
        content-modules: modules,
        engagement-rate: u0,
        creation-date: burn-block-height,
        optimization-level: u1
      }
    )
    (var-set course-counter (+ course-id u1))
    (ok course-id)
  )
)

(define-public (enroll-student
  (course-id uint)
  (student principal))
  (let ((course (map-get? courses { course-id: course-id })))
    (asserts! (is-some course) err-course-not-found)
    (asserts! (is-eq tx-sender (get developer (unwrap-panic course))) err-unauthorized)
    (map-set student-progress
      { student: student, course-id: course-id }
      {
        modules-completed: u0,
        current-score: u0,
        time-spent-minutes: u0,
        last-activity: burn-block-height
      }
    )
    (ok true)
  )
)

(define-public (record-student-progress
  (course-id uint)
  (student principal)
  (modules-done uint)
  (score uint)
  (time-minutes uint))
  (let ((course (map-get? courses { course-id: course-id }))
        (progress (map-get? student-progress { student: student, course-id: course-id })))
    (asserts! (is-some course) err-course-not-found)
    (asserts! (is-some progress) err-invalid-score)
    (asserts! (and (>= score u0) (<= score u100)) err-invalid-score)
    (map-set student-progress
      { student: student, course-id: course-id }
      {
        modules-completed: modules-done,
        current-score: score,
        time-spent-minutes: time-minutes,
        last-activity: burn-block-height
      }
    )
    (ok true)
  )
)

(define-public (log-engagement-data
  (course-id uint)
  (period uint)
  (dau uint)
  (avg-duration uint)
  (completion-pct uint)
  (satisfaction uint))
  (let ((course (map-get? courses { course-id: course-id })))
    (asserts! (is-some course) err-course-not-found)
    (asserts! (is-eq tx-sender (get developer (unwrap-panic course))) err-unauthorized)
    (asserts! (and (>= completion-pct u0) (<= completion-pct u100)) err-invalid-amount)
    (map-set engagement-metrics
      { course-id: course-id, metric-period: period }
      {
        daily-active-users: dau,
        average-session-duration: avg-duration,
        completion-rate: completion-pct,
        satisfaction-score: satisfaction
      }
    )
    (ok true)
  )
)

(define-public (optimize-platform
  (course-id uint)
  (optimization-level uint))
  (let ((course (map-get? courses { course-id: course-id })))
    (asserts! (is-some course) err-course-not-found)
    (asserts! (is-eq tx-sender (get developer (unwrap-panic course))) err-unauthorized)
    (asserts! (and (>= optimization-level u1) (<= optimization-level u5)) err-invalid-amount)
    (map-set courses
      { course-id: course-id }
      (merge (unwrap-panic course) { optimization-level: optimization-level })
    )
    (ok true)
  )
)

(define-read-only (get-course (course-id uint))
  (map-get? courses { course-id: course-id })
)

(define-read-only (get-student-progress
  (student principal)
  (course-id uint))
  (map-get? student-progress { student: student, course-id: course-id })
)

(define-read-only (get-engagement
  (course-id uint)
  (period uint))
  (map-get? engagement-metrics { course-id: course-id, metric-period: period })
)
