/// The API's stable error codes (`error.code`). Switch on these, never on the
/// message - messages are admin-editable. Mirrors `App\Support\Api\ErrorCode`.
abstract final class ErrorCode {
  static const validationFailed = 'VALIDATION_FAILED';
  static const unauthenticated = 'UNAUTHENTICATED';
  static const forbidden = 'FORBIDDEN';
  static const notFound = 'NOT_FOUND';
  static const rateLimited = 'RATE_LIMITED';
  static const serverError = 'SERVER_ERROR';
  static const serviceUnavailable = 'SERVICE_UNAVAILABLE';

  /// Sign-in: FLOREX generates the code and sends it on WhatsApp.
  static const otpInvalid = 'OTP_INVALID';
  static const otpExpired = 'OTP_EXPIRED';
  static const otpAttemptsExceeded = 'OTP_ATTEMPTS_EXCEEDED';

  /// Carries `error.retry_after`, in seconds, instead of a Retry-After header.
  static const otpThrottled = 'OTP_THROTTLED';

  static const customerDisabled = 'CUSTOMER_DISABLED';

  /// The account cannot be deleted while an order or a refund is open.
  static const accountHasOpenOrders = 'ACCOUNT_HAS_OPEN_ORDERS';

  /// Prices, the cart and ordering need a customer FLOREX has approved.
  static const approvalRequired = 'APPROVAL_REQUIRED';

  static const pinNotServiceable = 'PIN_NOT_SERVICEABLE';
  static const dateNotEligible = 'DATE_NOT_ELIGIBLE';
  static const slotUnavailable = 'SLOT_UNAVAILABLE';
  static const cartEmpty = 'CART_EMPTY';
  static const variantUnavailable = 'VARIANT_UNAVAILABLE';

  /// Carries `error.available`: how many the server can still supply (0 = none).
  static const outOfStock = 'OUT_OF_STOCK';

  /// Under the variant's minimum quantity, or between two steps.
  static const quantityNotAllowed = 'QUANTITY_NOT_ALLOWED';
  static const couponInvalid = 'COUPON_INVALID';
  static const reviewAlreadySubmitted = 'REVIEW_ALREADY_SUBMITTED';
  static const invalidReviewRating = 'INVALID_REVIEW_RATING';

  /// One report per customer for each review, question or answer.
  static const alreadyReported = 'ALREADY_REPORTED';
  static const invalidContactTopic = 'INVALID_CONTACT_TOPIC';
  static const priceChanged = 'PRICE_CHANGED';
  static const illegalStatusTransition = 'ILLEGAL_STATUS_TRANSITION';
  static const orderNotCancellable = 'ORDER_NOT_CANCELLABLE';
  static const paymentVerificationFailed = 'PAYMENT_VERIFICATION_FAILED';

  /// The payment is genuine but not captured yet: check again, never pay again.
  static const paymentPending = 'PAYMENT_PENDING';

  /// Pay now refused for good: there is nothing left to pay on this order.
  static const orderAlreadyPaid = 'ORDER_ALREADY_PAID';
  static const orderExpired = 'ORDER_EXPIRED';
  static const orderCancelled = 'ORDER_CANCELLED';
  static const orderNotPayable = 'ORDER_NOT_PAYABLE';
}
