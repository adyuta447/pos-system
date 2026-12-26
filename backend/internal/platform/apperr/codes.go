package apperr

// Catalog of machine-readable error codes. Add every new code here.
const (
	CodeBadRequest          = "BAD_REQUEST"
	CodeValidationFailed    = "VALIDATION_FAILED"
	CodeNotFound            = "NOT_FOUND"
	CodeConflict            = "CONFLICT"
	CodeReferenceConflict   = "REFERENCE_CONFLICT"
	CodeConstraintViolation = "CONSTRAINT_VIOLATION"
	CodeInvalidState        = "INVALID_STATE"
	CodePayloadTooLarge     = "PAYLOAD_TOO_LARGE"
	CodeRouteNotFound       = "ROUTE_NOT_FOUND"
	CodeMethodNotAllowed    = "METHOD_NOT_ALLOWED"
	CodeInternal            = "INTERNAL_ERROR"
	CodeServiceUnavailable  = "SERVICE_UNAVAILABLE"
	CodeExternalService     = "EXTERNAL_SERVICE_ERROR"
	CodeExternalTimeout     = "EXTERNAL_TIMEOUT"
	CodeExternalUnavailable = "EXTERNAL_UNAVAILABLE"

	CodeUnauthenticated    = "UNAUTHENTICATED"
	CodeInvalidCredentials = "INVALID_CREDENTIALS"
	CodeInvalidPassword    = "INVALID_PASSWORD"
	CodeForbidden          = "FORBIDDEN"
	CodeAccountInactive    = "ACCOUNT_INACTIVE"

	CodeLicenseInvalid = "LICENSE_INVALID"
	CodeLicenseRevoked = "LICENSE_REVOKED"
	CodeLicenseExpired = "LICENSE_EXPIRED"
	CodeBranchInactive = "BRANCH_INACTIVE"
)
