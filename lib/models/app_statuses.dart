class AppStatuses {
  // Service Statuses
  static const String servicePending = 'service_pending';
  static const String serviceActive = 'service_active';
  static const String serviceRejected = 'service_rejected';
  static const String servicePaused = 'service_paused';

  // Booking Statuses
  static const String bookingRequested = 'booking_requested';
  static const String bookingConfirmed = 'booking_confirmed';
  static const String bookingInProgress = 'booking_in_progress';
  static const String bookingCompleted = 'booking_completed';
  static const String bookingCancelled = 'booking_cancelled';

  // Complaint Statuses
  static const String complaintSubmitted = 'complaint_submitted';
  static const String complaintUnderReview = 'complaint_under_review';
  static const String complaintResolved = 'complaint_resolved';
  static const String complaintClosed = 'complaint_closed';
  
  // Payment Statuses
  static const String paymentPending = 'payment_pending';
  static const String paymentCompleted = 'payment_completed';
  static const String paymentRefunded = 'payment_refunded';
  static const String paymentFailed = 'payment_failed';
}
