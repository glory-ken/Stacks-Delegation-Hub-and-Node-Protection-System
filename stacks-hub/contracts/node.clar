;; Stacks Delegation Hub & Node Protection System
;; Combines delegation pool optimization with node slashing protection

;; Constants
(define-constant PROTOCOL_ADMIN tx-sender)
(define-constant ERR_ACCESS_DENIED (err u100))
(define-constant ERR_BALANCE_TOO_LOW (err u101))
(define-constant ERR_INVALID_INPUT (err u102))
(define-constant ERR_HUB_NOT_EXISTS (err u103))
(define-constant ERR_REQUEST_NOT_FOUND (err u104))
(define-constant ERR_REQUEST_PROCESSED (err u105))
(define-constant ERR_COVERAGE_INSUFFICIENT (err u106))
(define-constant ERR_NODE_NOT_SUPPORTED (err u107))
(define-constant ERR_BATCH_SIZE_EXCEEDED (err u108))
(define-constant ERR_REQUEST_TIMEOUT (err u109))
(define-constant ERR_INVALID_NODE (err u110))

;; Data Variables
(define-data-var total-funds-locked uint u0)
(define-data-var protection-fund-balance uint u0)
(define-data-var service-fee-percentage uint u25) ;; 0.25% in basis points
(define-data-var request-id-counter uint u0)
(define-data-var operation-batch-counter uint u0)
(define-data-var maximum-batch-operations uint u50)
(define-data-var request-timeout-blocks uint u144) ;; ~24 hours in blocks

;; Data Maps
(define-map participant-deposits principal uint)
(define-map participant-protection-stakes principal uint)
(define-map participant-delegation-shares principal uint)
(define-map node-distributions 
  {node-id: (string-ascii 32)} 
  {distribution-rate: uint, last-update: uint, delegated-total: uint, yield-percentage: uint})
(define-map protection-requests 
  uint 
  {
    requester: principal,
    request-amount: uint,
    request-category: (string-ascii 32),
    target-node: (string-ascii 32),
    created-at: uint,
    processing-status: (string-ascii 16),
    proof-data: (buff 32)
  })
(define-map participant-request-log principal (list 10 uint))
(define-map operation-batches 
  uint 
  {
    target-nodes: (list 10 (string-ascii 32)),
    operation-amounts: (list 10 uint),
    batch-timestamp: uint,
    batch-status: (string-ascii 16),
    efficiency-gain: uint
  })
(define-map node-security-ratings (string-ascii 32) uint)

;; Read-only functions
(define-read-only (get-total-funds-locked)
  (var-get total-funds-locked))

(define-read-only (get-protection-fund-balance)
  (var-get protection-fund-balance))

(define-read-only (get-participant-deposit (user principal))
  (default-to u0 (map-get? participant-deposits user)))

(define-read-only (get-participant-protection-stake (user principal))
  (default-to u0 (map-get? participant-protection-stakes user)))

(define-read-only (get-participant-delegation-shares (user principal))
  (default-to u0 (map-get? participant-delegation-shares user)))

(define-read-only (get-node-distribution (node-id (string-ascii 32)))
  (map-get? node-distributions {node-id: node-id}))

(define-read-only (get-protection-request (request-id uint))
  (map-get? protection-requests request-id))

(define-read-only (get-participant-estimated-yield (user principal))
  (let ((user-shares (get-participant-delegation-shares user))
        (total-shares (var-get total-funds-locked)))
    (if (> total-shares u0)
        (/ (* user-shares (calculate-aggregate-yield-rate)) u10000)
        u0)))

(define-read-only (calculate-aggregate-yield-rate)
  (fold calculate-weighted-yield (list 
    "friedger-hub" "planbetter-hub" "xverse-hub" "boom-hub" "pool-together-hub" 
    "kiln-hub" "rockx-hub" "figment-hub" "chorus-hub" "everstake-hub") u0))

(define-read-only (get-node-security-rating (node-id (string-ascii 32)))
  (default-to u500 (map-get? node-security-ratings node-id))) ;; Default 50% security rating

(define-read-only (get-optimal-distribution)
  (let ((nodes (list "friedger-hub" "planbetter-hub" "xverse-hub" "boom-hub" "pool-together-hub")))
    (map get-node-performance-data nodes)))

;; Private functions
(define-private (calculate-weighted-yield (node-id (string-ascii 32)) (accumulator uint))
  (match (get-node-distribution node-id)
    distribution (+ accumulator (/ (* (get distribution-rate distribution) (get yield-percentage distribution)) u100))
    accumulator))

(define-private (get-node-performance-data (node-id (string-ascii 32)))
  {
    node-id: node-id,
    yield-percentage: (default-to u0 (get yield-percentage (get-node-distribution node-id))),
    security-rating: (get-node-security-rating node-id),
    distribution: (default-to u0 (get distribution-rate (get-node-distribution node-id)))
  })

(define-private (verify-node-validity (node-id (string-ascii 32)))
  (or (is-eq node-id "friedger-hub")
      (or (is-eq node-id "planbetter-hub")
          (or (is-eq node-id "xverse-hub")
              (or (is-eq node-id "boom-hub")
                  (or (is-eq node-id "pool-together-hub")
                      (or (is-eq node-id "kiln-hub")
                          (or (is-eq node-id "rockx-hub")
                              (or (is-eq node-id "figment-hub")
                                  (or (is-eq node-id "chorus-hub")
                                      (is-eq node-id "everstake-hub")))))))))))

(define-private (calculate-protection-cost (amount uint) (node-id (string-ascii 32)))
  (let ((security-rating (get-node-security-rating node-id)))
    (/ (* amount security-rating) u10000)))

(define-private (modify-node-distribution (node-id (string-ascii 32)) (new-distribution uint))
  (begin
    (asserts! (verify-node-validity node-id) ERR_INVALID_NODE)
    (match (get-node-distribution node-id)
      existing-data (map-set node-distributions 
        {node-id: node-id}
        (merge existing-data {distribution-rate: new-distribution}))
      (map-set node-distributions 
        {node-id: node-id}
        {distribution-rate: new-distribution, last-update: block-height, delegated-total: u0, yield-percentage: u0}))
    (ok true)))

;; Public functions

;; Delegation Functions
(define-public (deposit-for-delegation (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_INPUT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (let ((current-deposit (get-participant-deposit tx-sender))
          (current-shares (get-participant-delegation-shares tx-sender))
          (new-shares (+ current-shares amount)))
      (map-set participant-deposits tx-sender (+ current-deposit amount))
      (map-set participant-delegation-shares tx-sender new-shares)
      (var-set total-funds-locked (+ (var-get total-funds-locked) amount))
      (try! (auto-rebalance-nodes))
      (ok new-shares))))

(define-public (withdraw-delegation (amount uint))
  (let ((user-deposit (get-participant-deposit tx-sender))
        (user-shares (get-participant-delegation-shares tx-sender)))
    (asserts! (>= user-shares amount) ERR_BALANCE_TOO_LOW)
    (asserts! (> amount u0) ERR_INVALID_INPUT)
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (map-set participant-deposits tx-sender (- user-deposit amount))
    (map-set participant-delegation-shares tx-sender (- user-shares amount))
    (var-set total-funds-locked (- (var-get total-funds-locked) amount))
    (ok amount)))

(define-public (claim-delegation-yields (target-nodes (list 10 (string-ascii 32))))
  (begin
    (asserts! (<= (len target-nodes) (var-get maximum-batch-operations)) ERR_BATCH_SIZE_EXCEEDED)
    (let ((batch-id (+ (var-get operation-batch-counter) u1))
          (efficiency-estimate (calculate-efficiency-gains target-nodes)))
      (var-set operation-batch-counter batch-id)
      (map-set operation-batches batch-id
        {
          target-nodes: target-nodes,
          operation-amounts: (map get-node-delegated-amount target-nodes),
          batch-timestamp: block-height,
          batch-status: "processing",
          efficiency-gain: efficiency-estimate
        })
      (try! (execute-claim-batch target-nodes))
      (map-set operation-batches batch-id
        (merge (unwrap-panic (map-get? operation-batches batch-id)) {batch-status: "completed"}))
      (ok batch-id))))

(define-public (auto-rebalance-nodes)
  (let ((total-balance (var-get total-funds-locked)))
    (if (> total-balance u0)
        (begin
          ;; Rebalance based on yield rates and security ratings
          (try! (modify-node-distribution "friedger-hub" u20))
          (try! (modify-node-distribution "planbetter-hub" u15))
          (try! (modify-node-distribution "xverse-hub" u25))
          (try! (modify-node-distribution "boom-hub" u20))
          (try! (modify-node-distribution "pool-together-hub" u20))
          (ok true))
        (ok false))))

;; Protection Functions
(define-public (stake-for-protection (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_INPUT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (let ((current-stake (get-participant-protection-stake tx-sender)))
      (map-set participant-protection-stakes tx-sender (+ current-stake amount))
      (var-set protection-fund-balance (+ (var-get protection-fund-balance) amount))
      (ok (+ current-stake amount)))))

(define-public (unstake-protection (amount uint))
  (let ((user-stake (get-participant-protection-stake tx-sender)))
    (asserts! (>= user-stake amount) ERR_BALANCE_TOO_LOW)
    (asserts! (> amount u0) ERR_INVALID_INPUT)
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (map-set participant-protection-stakes tx-sender (- user-stake amount))
    (var-set protection-fund-balance (- (var-get protection-fund-balance) amount))
    (ok amount)))

(define-public (submit-protection-request (amount uint) (request-category (string-ascii 32)) (target-node (string-ascii 32)) (proof-data (buff 32)))
  (begin
    (asserts! (> amount u0) ERR_INVALID_INPUT)
    (asserts! (verify-node-validity target-node) ERR_INVALID_NODE)
    (asserts! (<= amount (var-get protection-fund-balance)) ERR_COVERAGE_INSUFFICIENT)
    (let ((request-id (+ (var-get request-id-counter) u1))
          (cost (calculate-protection-cost amount target-node)))
      (var-set request-id-counter request-id)
      (map-set protection-requests request-id
        {
          requester: tx-sender,
          request-amount: amount,
          request-category: request-category,
          target-node: target-node,
          created-at: block-height,
          processing-status: "pending",
          proof-data: proof-data
        })
      ;; Update participant request log
      (let ((current-log (default-to (list) (map-get? participant-request-log tx-sender))))
        (map-set participant-request-log tx-sender (unwrap-panic (as-max-len? (append current-log request-id) u10))))
      (ok request-id))))

(define-public (process-protection-request (request-id uint) (approved bool))
  (begin
    (asserts! (is-eq tx-sender PROTOCOL_ADMIN) ERR_ACCESS_DENIED)
    (match (get-protection-request request-id)
      request-data
      (begin
        (asserts! (is-eq (get processing-status request-data) "pending") ERR_REQUEST_PROCESSED)
        (asserts! (< (- block-height (get created-at request-data)) (var-get request-timeout-blocks)) ERR_REQUEST_TIMEOUT)
        (if approved
            (begin
              (try! (as-contract (stx-transfer? (get request-amount request-data) tx-sender (get requester request-data))))
              (var-set protection-fund-balance (- (var-get protection-fund-balance) (get request-amount request-data)))
              (map-set protection-requests request-id (merge request-data {processing-status: "approved"}))
              (ok "request-approved"))
            (begin
              (map-set protection-requests request-id (merge request-data {processing-status: "rejected"}))
              (ok "request-rejected"))))
      ERR_REQUEST_NOT_FOUND)))

;; Administrative Functions
(define-public (update-node-yield-percentage (node-id (string-ascii 32)) (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender PROTOCOL_ADMIN) ERR_ACCESS_DENIED)
    (asserts! (verify-node-validity node-id) ERR_INVALID_NODE)
    (match (get-node-distribution node-id)
      current-data (begin
        (map-set node-distributions {node-id: node-id} 
          (merge current-data {yield-percentage: new-rate}))
        (ok true))
      (begin
        (map-set node-distributions {node-id: node-id}
          {distribution-rate: u0, last-update: block-height, delegated-total: u0, yield-percentage: new-rate})
        (ok true)))))

(define-public (update-node-security-rating (node-id (string-ascii 32)) (security-rating uint))
  (begin
    (asserts! (is-eq tx-sender PROTOCOL_ADMIN) ERR_ACCESS_DENIED)
    (asserts! (verify-node-validity node-id) ERR_INVALID_NODE)
    (asserts! (<= security-rating u1000) ERR_INVALID_INPUT) ;; Max 100% security
    (map-set node-security-ratings node-id security-rating)
    (ok true)))

(define-public (emergency-halt)
  (begin
    (asserts! (is-eq tx-sender PROTOCOL_ADMIN) ERR_ACCESS_DENIED)
    ;; Emergency halt functionality would be implemented here
    (ok true)))

;; Helper functions for batch processing
(define-private (get-node-delegated-amount (node-id (string-ascii 32)))
  (match (get-node-distribution node-id)
    distribution (get delegated-total distribution)
    u0))

(define-private (calculate-efficiency-gains (target-nodes (list 10 (string-ascii 32))))
  ;; Simplified efficiency calculation - in practice this would be more complex
  (* (len target-nodes) u1000))

(define-private (execute-claim-batch (target-nodes (list 10 (string-ascii 32))))
  (begin
    (asserts! (> (len target-nodes) u0) ERR_INVALID_INPUT)
    ;; This would interact with delegation pools to claim yields
    ;; For this example, we'll simulate the process
    (ok (fold process-single-node-claim target-nodes u0))))

(define-private (process-single-node-claim (node-id (string-ascii 32)) (accumulator uint))
  (match (get-node-distribution node-id)
    distribution (begin
      (map-set node-distributions {node-id: node-id}
        (merge distribution {last-update: block-height}))
      (+ accumulator u1))
    accumulator))

;; Initialize default node security ratings
(map-set node-security-ratings "friedger-hub" u200)     ;; 20% security
(map-set node-security-ratings "planbetter-hub" u250)   ;; 25% security
(map-set node-security-ratings "xverse-hub" u180)       ;; 18% security
(map-set node-security-ratings "boom-hub" u300)         ;; 30% security
(map-set node-security-ratings "pool-together-hub" u220) ;; 22% security
(map-set node-security-ratings "kiln-hub" u350)         ;; 35% security
(map-set node-security-ratings "rockx-hub" u280)        ;; 28% security
(map-set node-security-ratings "figment-hub" u300)      ;; 30% security
(map-set node-security-ratings "chorus-hub" u320)       ;; 32% security
(map-set node-security-ratings "everstake-hub" u400)    ;; 40% security