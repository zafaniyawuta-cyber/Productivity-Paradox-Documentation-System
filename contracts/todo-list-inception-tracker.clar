;; Todo List Inception Tracker
;; Monitors nested to-do list creation and tracks productivity paradox metrics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-task-not-found (err u101))
(define-constant err-invalid-parent (err u102))
(define-constant err-already-completed (err u103))
(define-constant err-invalid-depth (err u104))
(define-constant err-description-too-long (err u105))
(define-constant err-task-already-exists (err u106))

(define-constant max-description-length u500)
(define-constant max-depth-allowed u50)

;; Data Variables
(define-data-var task-id-nonce uint u0)
(define-data-var total-tasks-created uint u0)
(define-data-var total-tasks-completed uint u0)
(define-data-var deepest-nesting-level uint u0)

;; Data Maps
(define-map tasks
  { task-id: uint }
  {
    parent-id: uint,
    description: (string-utf8 500),
    creator: principal,
    created-at: uint,
    completed: bool,
    completed-at: (optional uint),
    depth: uint,
    children-count: uint
  }
)

(define-map user-task-count
  { user: principal }
  { count: uint }
)

(define-map user-completed-count
  { user: principal }
  { count: uint }
)

(define-map depth-statistics
  { depth: uint }
  { task-count: uint }
)

(define-map task-children
  { parent-id: uint, index: uint }
  { child-id: uint }
)

;; Private Functions

(define-private (calculate-depth (parent-id uint))
  (if (is-eq parent-id u0)
    u0
    (match (map-get? tasks { task-id: parent-id })
      parent-task (+ (get depth parent-task) u1)
      u0
    )
  )
)

(define-private (update-parent-children-count (parent-id uint))
  (if (> parent-id u0)
    (match (map-get? tasks { task-id: parent-id })
      parent-task
        (begin
          (map-set tasks
            { task-id: parent-id }
            (merge parent-task { children-count: (+ (get children-count parent-task) u1) })
          )
          true
        )
      false
    )
    true
  )
)

(define-private (update-depth-stats (depth uint))
  (let
    (
      (current-count (default-to u0 (get task-count (map-get? depth-statistics { depth: depth }))))
    )
    (map-set depth-statistics
      { depth: depth }
      { task-count: (+ current-count u1) }
    )
  )
)

(define-private (increment-user-task-count (user principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-task-count { user: user }))))
    )
    (map-set user-task-count
      { user: user }
      { count: (+ current-count u1) }
    )
  )
)

(define-private (increment-user-completed-count (user principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-completed-count { user: user }))))
    )
    (map-set user-completed-count
      { user: user }
      { count: (+ current-count u1) }
    )
  )
)

(define-private (validate-parent-exists (parent-id uint))
  (or
    (is-eq parent-id u0)
    (is-some (map-get? tasks { task-id: parent-id }))
  )
)

;; Public Functions

(define-public (create-task (parent-id uint) (description (string-utf8 500)))
  (let
    (
      (new-task-id (+ (var-get task-id-nonce) u1))
      (task-depth (calculate-depth parent-id))
      (description-length (len description))
    )
    (asserts! (<= description-length max-description-length) err-description-too-long)
    (asserts! (validate-parent-exists parent-id) err-invalid-parent)
    (asserts! (<= task-depth max-depth-allowed) err-invalid-depth)
    (asserts! (is-none (map-get? tasks { task-id: new-task-id })) err-task-already-exists)
    
    ;; Create the task
    (map-set tasks
      { task-id: new-task-id }
      {
        parent-id: parent-id,
        description: description,
        creator: tx-sender,
        created-at: stacks-block-height,
        completed: false,
        completed-at: none,
        depth: task-depth,
        children-count: u0
      }
    )
    
    ;; Update parent's children count
    (update-parent-children-count parent-id)
    
    ;; Update statistics
    (update-depth-stats task-depth)
    (increment-user-task-count tx-sender)
    (var-set task-id-nonce new-task-id)
    (var-set total-tasks-created (+ (var-get total-tasks-created) u1))
    
    ;; Update deepest nesting level if needed
    (if (> task-depth (var-get deepest-nesting-level))
      (var-set deepest-nesting-level task-depth)
      true
    )
    
    (ok new-task-id)
  )
)

(define-public (complete-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
    )
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (asserts! (not (get completed task)) err-already-completed)
    
    (map-set tasks
      { task-id: task-id }
      (merge task {
        completed: true,
        completed-at: (some stacks-block-height)
      })
    )
    
    (increment-user-completed-count tx-sender)
    (var-set total-tasks-completed (+ (var-get total-tasks-completed) u1))
    
    (ok true)
  )
)

(define-public (update-task-description (task-id uint) (new-description (string-utf8 500)))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (description-length (len new-description))
    )
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (asserts! (<= description-length max-description-length) err-description-too-long)
    
    (map-set tasks
      { task-id: task-id }
      (merge task { description: new-description })
    )
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-task (task-id uint))
  (ok (map-get? tasks { task-id: task-id }))
)

(define-read-only (get-task-depth (task-id uint))
  (match (map-get? tasks { task-id: task-id })
    task (ok (get depth task))
    err-task-not-found
  )
)

(define-read-only (get-task-info (task-id uint))
  (map-get? tasks { task-id: task-id })
)

(define-read-only (get-user-task-count (user principal))
  (ok (default-to u0 (get count (map-get? user-task-count { user: user }))))
)

(define-read-only (get-user-completed-count (user principal))
  (ok (default-to u0 (get count (map-get? user-completed-count { user: user }))))
)

(define-read-only (get-depth-task-count (depth uint))
  (ok (default-to u0 (get task-count (map-get? depth-statistics { depth: depth }))))
)

(define-read-only (get-total-tasks-created)
  (ok (var-get total-tasks-created))
)

(define-read-only (get-total-tasks-completed)
  (ok (var-get total-tasks-completed))
)

(define-read-only (get-deepest-nesting-level)
  (ok (var-get deepest-nesting-level))
)

(define-read-only (get-current-task-id)
  (ok (var-get task-id-nonce))
)

(define-read-only (calculate-productivity-paradox (user principal))
  (let
    (
      (total (default-to u0 (get count (map-get? user-task-count { user: user }))))
      (completed (default-to u0 (get count (map-get? user-completed-count { user: user }))))
    )
    (if (is-eq completed u0)
      (ok u0)
      (ok (/ (* (- total completed) u100) completed))
    )
  )
)

(define-read-only (is-task-completed (task-id uint))
  (match (map-get? tasks { task-id: task-id })
    task (ok (get completed task))
    err-task-not-found
  )
)

(define-read-only (get-task-children-count (task-id uint))
  (match (map-get? tasks { task-id: task-id })
    task (ok (get children-count task))
    err-task-not-found
  )
)

(define-read-only (get-completion-rate)
  (let
    (
      (total (var-get total-tasks-created))
      (completed (var-get total-tasks-completed))
    )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ (* completed u100) total))
    )
  )
)

;; title: todo-list-inception-tracker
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

