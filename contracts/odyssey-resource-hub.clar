;; odyssey-resource-hub: Decentralized Resource Management Protocol
;; 
;; Advanced cryptographic framework for autonomous digital resource administration
;; Enables secure asset cataloging with distributed ownership verification protocols
;; Built using Clarity blockchain language for immutable transparency guarantees

;; Error constants for transaction validation and state management

(define-constant ERR-AUTHENTICATION-FAILED (err u305))
(define-constant ERR-PERMISSION-DENIED (err u306))
(define-constant ERR-RESOURCE-MISSING (err u301))
(define-constant ERR-ENTRY-EXISTS (err u302))
(define-constant ERR-IDENTIFIER-MALFORMED (err u303))
(define-constant ERR-PARAMETER-BOUNDS (err u304))
(define-constant ERR-ADMINISTRATOR-REQUIRED (err u307))
(define-constant ERR-OPERATION-BLOCKED (err u308))

;; Protocol administrator designation and system state trackers
(define-constant PROTOCOL-ADMINISTRATOR tx-sender)
(define-data-var vault-registry-index uint u0)
(define-data-var constellation-registry-index uint u0)

;; Primary asset registry with comprehensive metadata tracking
(define-map vault-registry
    {resource-identifier: uint}
    {
        display-label: (string-ascii 64),
        originator-name: (string-ascii 32),
        ownership-principal: principal,
        temporal-dimension: uint,
        genesis-timestamp: uint,
        taxonomy-category: (string-ascii 32),
        metadata-descriptors: (list 8 (string-ascii 24))
    }
)

;; Authorization matrix for resource access control
(define-map resource-authorization
    {resource-identifier: uint, accessor-principal: principal}
    {authorized: bool}
)

;; Constellation grouping system for thematic resource organization
(define-map constellation-registry
    {constellation-identifier: uint}
    {
        designation: (string-ascii 64),
        narrative: (string-ascii 256),
        architect: principal,
        thematic-domain: (string-ascii 32),
        formation-block: uint,
        revision-block: uint,
        member-quantity: uint,
        collaborative-enabled: bool
    }
)

;; Constellation membership tracking and participation records
(define-map constellation-membership
    {constellation-identifier: uint, member-principal: principal}
    {
        membership-active: bool,
        enrollment-block: uint,
        architect-status: bool
    }
)

;; Resource inclusion within constellation structures
(define-map constellation-resources
    {constellation-identifier: uint, resource-identifier: uint}
    {
        incorporator: principal,
        integration-block: uint
    }
)

;; Authorization audit trail for comprehensive permission tracking
(define-map authorization-chronicle
    {resource-identifier: uint, authorizer: principal, beneficiary: principal}
    {
        authorization-block: uint,
        revocation-block: uint,
        current-status: bool
    }
)

;; Community evaluation system for resource quality assessment
(define-map community-evaluations
    {resource-identifier: uint, evaluator: principal}
    {
        quality-score: uint,
        commentary: (optional (string-ascii 256)),
        final-update-block: uint,
        initial-evaluation-block: uint
    }
)

;; Aggregated metrics for community feedback analytics
(define-map evaluation-analytics
    {resource-identifier: uint}
    {
        total-evaluations: uint,
        most-recent-evaluation: uint
    }
)

;; Personal collection management system
(define-map curator-collection-trackers
    {collection-curator: principal}
    {current-collection-identifier: uint}
)

;; Individual collection repositories with metadata
(define-map personal-collections
    {collection-curator: principal, collection-identifier: uint}
    {
        collection-title: (string-ascii 64),
        collection-summary: (string-ascii 128),
        creation-timestamp: uint,
        modification-timestamp: uint,
        resource-total: uint,
        public-visibility: bool
    }
)

;; Resource membership within personal collections
(define-map collection-resources
    {collection-curator: principal, collection-identifier: uint, resource-identifier: uint}
    {
        addition-timestamp: uint,
        sequence-position: uint
    }
)

;; Validation utility for resource existence verification
(define-private (resource-registered (resource-identifier uint))
    (is-some (map-get? vault-registry {resource-identifier: resource-identifier}))
)

;; Ownership validation for resource modification rights
(define-private (validate-ownership (resource-identifier uint) (claimant principal))
    (match (map-get? vault-registry {resource-identifier: resource-identifier})
        resource-data (is-eq (get ownership-principal resource-data) claimant)
        false
    )
)

;; Temporal dimension extraction utility function
(define-private (extract-temporal-dimension (resource-identifier uint))
    (default-to u0 
        (get temporal-dimension 
            (map-get? vault-registry {resource-identifier: resource-identifier})
        )
    )
)

;; Single descriptor validation for metadata compliance
(define-private (validate-descriptor (descriptor (string-ascii 24)))
    (and 
        (> (len descriptor) u0)
        (< (len descriptor) u25)
    )
)

;; Comprehensive descriptor list validation
(define-private (validate-descriptor-collection (descriptors (list 8 (string-ascii 24))))
    (and
        (> (len descriptors) u0)
        (<= (len descriptors) u8)
        (is-eq (len (filter validate-descriptor descriptors)) (len descriptors))
    )
)

;; Collection identifier retrieval for curator operations
(define-private (retrieve-current-collection-id (curator-principal principal))
    (get current-collection-identifier (default-to {current-collection-identifier: u0} 
        (map-get? curator-collection-trackers {collection-curator: curator-principal})))
)

;; Resource identifier preparation for batch processing
(define-private (format-resource-identifier (resource-identifier uint))
    {resource-identifier: resource-identifier}
)

;; Constellation resource integration during bulk operations
(define-private (integrate-constellation-resource (resource-data {resource-identifier: uint}))
    (let
        ((resource-identifier (get resource-identifier resource-data)))
        (and 
            (resource-registered resource-identifier)
            (map-insert constellation-resources
                {constellation-identifier: (var-get constellation-registry-index), resource-identifier: resource-identifier}
                {
                    incorporator: tx-sender,
                    integration-block: block-height
                }
            )
        )
    )
)

;; Core resource registration with comprehensive metadata capture
(define-public (establish-vault-resource 
        (display-label (string-ascii 64))
        (originator-name (string-ascii 32))
        (temporal-dimension uint)
        (taxonomy-category (string-ascii 32))
        (metadata-descriptors (list 8 (string-ascii 24)))
    )
    (let
        ((fresh-resource-id (+ (var-get vault-registry-index) u1)))

        ;; Comprehensive input parameter validation
        (asserts! (and (> (len display-label) u0) (< (len display-label) u65)) ERR-IDENTIFIER-MALFORMED)
        (asserts! (and (> (len originator-name) u0) (< (len originator-name) u33)) ERR-IDENTIFIER-MALFORMED)
        (asserts! (and (> temporal-dimension u0) (< temporal-dimension u10000)) ERR-PARAMETER-BOUNDS)
        (asserts! (and (> (len taxonomy-category) u0) (< (len taxonomy-category) u33)) ERR-IDENTIFIER-MALFORMED)
        (asserts! (validate-descriptor-collection metadata-descriptors) ERR-IDENTIFIER-MALFORMED)

        ;; Resource registration in primary vault
        (map-insert vault-registry
            {resource-identifier: fresh-resource-id}
            {
                display-label: display-label,
                originator-name: originator-name,
                ownership-principal: tx-sender,
                temporal-dimension: temporal-dimension,
                genesis-timestamp: block-height,
                taxonomy-category: taxonomy-category,
                metadata-descriptors: metadata-descriptors
            }
        )

        ;; Default authorization establishment for creator
        (map-insert resource-authorization
            {resource-identifier: fresh-resource-id, accessor-principal: tx-sender}
            {authorized: true}
        )

        ;; Registry index advancement and identifier return
        (var-set vault-registry-index fresh-resource-id)
        (ok fresh-resource-id)
    )
)

;; Resource elimination with ownership verification
(define-public (eliminate-vault-resource (resource-identifier uint))
    (let
        ((resource-data (unwrap! (map-get? vault-registry {resource-identifier: resource-identifier}) ERR-RESOURCE-MISSING)))

        ;; Existence and ownership validation
        (asserts! (resource-registered resource-identifier) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal resource-data) tx-sender) ERR-AUTHENTICATION-FAILED)

        ;; Complete resource data purging
        (map-delete vault-registry {resource-identifier: resource-identifier})
        (map-delete resource-authorization {resource-identifier: resource-identifier, accessor-principal: tx-sender})
        (ok true)
    )
)

;; Ownership transfer with comprehensive validation
(define-public (transfer-resource-ownership (resource-identifier uint) (recipient-principal principal))
    (let
        ((resource-data (unwrap! (map-get? vault-registry {resource-identifier: resource-identifier}) ERR-RESOURCE-MISSING)))

        ;; State and permission validation
        (asserts! (resource-registered resource-identifier) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal resource-data) tx-sender) ERR-AUTHENTICATION-FAILED)

        ;; Ownership principal modification
        (map-set vault-registry
            {resource-identifier: resource-identifier}
            (merge resource-data {ownership-principal: recipient-principal})
        )
        (ok true)
    )
)

;; Resource metadata modification with validation
(define-public (modify-resource-metadata 
        (resource-identifier uint) 
        (updated-label (string-ascii 64)) 
        (updated-dimension uint) 
        (updated-category (string-ascii 32)) 
        (updated-descriptors (list 8 (string-ascii 24)))
    )
    (let
        ((resource-data (unwrap! (map-get? vault-registry {resource-identifier: resource-identifier}) ERR-RESOURCE-MISSING)))

        ;; State and authorization validation
        (asserts! (resource-registered resource-identifier) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal resource-data) tx-sender) ERR-AUTHENTICATION-FAILED)
        (asserts! (and (> (len updated-label) u0) (< (len updated-label) u65)) ERR-IDENTIFIER-MALFORMED)
        (asserts! (and (> updated-dimension u0) (< updated-dimension u10000)) ERR-PARAMETER-BOUNDS)
        (asserts! (and (> (len updated-category) u0) (< (len updated-category) u33)) ERR-IDENTIFIER-MALFORMED)
        (asserts! (validate-descriptor-collection updated-descriptors) ERR-IDENTIFIER-MALFORMED)

        ;; Comprehensive metadata update
        (map-set vault-registry
            {resource-identifier: resource-identifier}
            (merge resource-data {
                display-label: updated-label,
                temporal-dimension: updated-dimension,
                taxonomy-category: updated-category,
                metadata-descriptors: updated-descriptors
            })
        )
        (ok true)
    )
)

;; Personal collection resource integration
(define-public (integrate-collection-resource 
        (collection-identifier uint)
        (resource-identifier uint)
    )
    (let
        ((collection-data (unwrap! (map-get? personal-collections {collection-curator: tx-sender, collection-identifier: collection-identifier}) ERR-RESOURCE-MISSING))
         (resource-data (unwrap! (map-get? vault-registry {resource-identifier: resource-identifier}) ERR-RESOURCE-MISSING))
         (access-permissions (default-to {authorized: false} (map-get? resource-authorization {resource-identifier: resource-identifier, accessor-principal: tx-sender}))))

        ;; Comprehensive state validation
        (asserts! (resource-registered resource-identifier) ERR-RESOURCE-MISSING)
        (asserts! (or 
                    (is-eq (get ownership-principal resource-data) tx-sender)
                    (get authorized access-permissions)
                  ) 
                ERR-PERMISSION-DENIED)

        ;; Duplicate entry prevention
        (asserts! (is-none (map-get? collection-resources {collection-curator: tx-sender, collection-identifier: collection-identifier, resource-identifier: resource-identifier})) 
                 ERR-ENTRY-EXISTS)

        (ok true)
    )
)

;; Access authorization establishment with audit trail
(define-public (establish-resource-authorization 
        (resource-identifier uint)
        (beneficiary-principal principal)
    )
    (let
        ((resource-data (unwrap! (map-get? vault-registry {resource-identifier: resource-identifier}) ERR-RESOURCE-MISSING)))

        ;; Comprehensive validation protocol
        (asserts! (resource-registered resource-identifier) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal resource-data) tx-sender) ERR-AUTHENTICATION-FAILED)
        (asserts! (not (is-eq tx-sender beneficiary-principal)) ERR-IDENTIFIER-MALFORMED)

        ;; Duplicate authorization prevention
        (asserts! (is-none (map-get? resource-authorization {resource-identifier: resource-identifier, accessor-principal: beneficiary-principal})) 
                 ERR-ENTRY-EXISTS)

        ;; Authorization establishment
        (map-insert resource-authorization
            {resource-identifier: resource-identifier, accessor-principal: beneficiary-principal}
            {authorized: true}
        )

        ;; Audit trail documentation
        (map-insert authorization-chronicle
            {resource-identifier: resource-identifier, authorizer: tx-sender, beneficiary: beneficiary-principal}
            {
                authorization-block: block-height,
                revocation-block: u0,
                current-status: true
            }
        )

        (ok true)
    )
)

;; Authorization revocation with audit trail maintenance
(define-public (revoke-resource-authorization 
        (resource-identifier uint)
        (target-principal principal)
    )
    (let
        ((resource-data (unwrap! (map-get? vault-registry {resource-identifier: resource-identifier}) ERR-RESOURCE-MISSING))
         (authorization-record (unwrap! (map-get? authorization-chronicle {resource-identifier: resource-identifier, authorizer: tx-sender, beneficiary: target-principal}) ERR-RESOURCE-MISSING)))

        ;; State and permission validation
        (asserts! (resource-registered resource-identifier) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal resource-data) tx-sender) ERR-AUTHENTICATION-FAILED)
        (asserts! (get current-status authorization-record) ERR-PERMISSION-DENIED)

        (ok true)
    )
)

;; Community evaluation submission with comprehensive validation
(define-public (submit-community-evaluation 
        (resource-identifier uint)
        (quality-assessment uint)
        (evaluation-commentary (optional (string-ascii 256)))
    )
    (let
        ((resource-data (unwrap! (map-get? vault-registry {resource-identifier: resource-identifier}) ERR-RESOURCE-MISSING))
         (access-permissions (default-to {authorized: false} (map-get? resource-authorization {resource-identifier: resource-identifier, accessor-principal: tx-sender})))
         (previous-evaluation (map-get? community-evaluations {resource-identifier: resource-identifier, evaluator: tx-sender})))

        ;; Comprehensive access validation
        (asserts! (resource-registered resource-identifier) ERR-RESOURCE-MISSING)
        (asserts! (or 
                    (is-eq (get ownership-principal resource-data) tx-sender)
                    (get authorized access-permissions)
                  ) 
                ERR-PERMISSION-DENIED)
        (asserts! (and (>= quality-assessment u1) (<= quality-assessment u5)) ERR-IDENTIFIER-MALFORMED)

        ;; Commentary length validation when provided
        (if (is-some evaluation-commentary)
            (asserts! (and 
                        (> (len (default-to "" evaluation-commentary)) u0) 
                        (< (len (default-to "" evaluation-commentary)) u257)
                      ) 
                    ERR-IDENTIFIER-MALFORMED)
            true
        )

        ;; Evaluation storage or modification
        (if (is-some previous-evaluation)
            ;; Update existing evaluation
            (map-set community-evaluations
                {resource-identifier: resource-identifier, evaluator: tx-sender}
                {
                    quality-score: quality-assessment,
                    commentary: evaluation-commentary,
                    final-update-block: block-height,
                    initial-evaluation-block: (get initial-evaluation-block (unwrap! previous-evaluation ERR-RESOURCE-MISSING))
                }
            )
            ;; Create fresh evaluation
            (map-insert community-evaluations
                {resource-identifier: resource-identifier, evaluator: tx-sender}
                {
                    quality-score: quality-assessment,
                    commentary: evaluation-commentary,
                    final-update-block: block-height,
                    initial-evaluation-block: block-height
                }
            )
        )

        ;; Analytics update for aggregate tracking
        (match (map-get? evaluation-analytics {resource-identifier: resource-identifier})
            current-metrics (map-set evaluation-analytics
                {resource-identifier: resource-identifier}
                (merge current-metrics {
                    total-evaluations: (if (is-some previous-evaluation) 
                                           (get total-evaluations current-metrics) 
                                           (+ (get total-evaluations current-metrics) u1)),
                    most-recent-evaluation: block-height
                })
            )
            (map-insert evaluation-analytics
                {resource-identifier: resource-identifier}
                {
                    total-evaluations: u1,
                    most-recent-evaluation: block-height
                }
            )
        )

        (ok true)
    )
)

;; Constellation establishment with thematic organization
(define-public (establish-thematic-constellation
        (constellation-designation (string-ascii 64))
        (constellation-narrative (string-ascii 256))
        (thematic-classification (string-ascii 32))
        (founding-resources (list 20 uint))
        (collaborative-mode bool)
    )
    (let
        ((fresh-constellation-id (+ (var-get constellation-registry-index) u1))
         (verified-resources (filter resource-registered founding-resources)))

        ;; Comprehensive parameter validation
        (asserts! (and (> (len constellation-designation) u0) (< (len constellation-designation) u65)) ERR-IDENTIFIER-MALFORMED)
        (asserts! (and (> (len constellation-narrative) u0) (< (len constellation-narrative) u257)) ERR-IDENTIFIER-MALFORMED)
        (asserts! (and (> (len thematic-classification) u0) (< (len thematic-classification) u33)) ERR-IDENTIFIER-MALFORMED)

        ;; Architect membership establishment
        (map-insert constellation-membership
            {constellation-identifier: fresh-constellation-id, member-principal: tx-sender}
            {
                membership-active: true,
                enrollment-block: block-height,
                architect-status: true
            }
        )

        ;; Verified resource integration
        (map integrate-constellation-resource (map format-resource-identifier verified-resources))

        ;; Constellation index advancement
        (var-set constellation-registry-index fresh-constellation-id)

        (ok fresh-constellation-id)
    )
)

