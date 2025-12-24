enum JobStatus {
  active,
  filled,
  closed,
  paused,
  expired,
  deleted,
  completed,
  draft;

  static JobStatus fromString(String value) {
    final normalized = value.toLowerCase();
    switch (normalized) {
      case 'active':
      case 'open':
      case 'published':
      case 'ready':
        return JobStatus.active;
      case 'filled':
      case 'hired':
        return JobStatus.filled;
      case 'closed':
      case 'inactive':
      case 'archived':
        return JobStatus.closed;
      case 'paused':
        return JobStatus.paused;
      case 'expired':
        return JobStatus.expired;
      case 'deleted':
      case 'removed':
        return JobStatus.deleted;
      case 'completed':
      case 'finished':
        return JobStatus.completed;
      case 'draft':
      case 'unpublished':
        return JobStatus.draft;
      default:
        try {
          return JobStatus.values.firstWhere(
            (status) => status.name.toLowerCase() == normalized,
          );
        } catch (_) {
          return JobStatus.active;
        }
    }
  }
}

enum ApplicationStatus {
  pending,
  hired,
  rejected, 
  withdrawn;

  static ApplicationStatus fromString(String value) {
    final normalized = value.toLowerCase();
    switch (normalized) {
      case 'hired':
        return ApplicationStatus.hired;
      case 'rejected':
        return ApplicationStatus.rejected;
      default:
        return ApplicationStatus.pending;
    }
  }
}

enum UserRole {
  worker,
  employer,
  admin;

  static UserRole fromString(String value) {
    final normalized = value.toLowerCase();
    switch (normalized) {
      case 'worker':
      case 'employee':
      case 'applicant':
        return UserRole.worker;
      case 'employer':
      case 'business':
      case 'company':
        return UserRole.employer;
      case 'admin':
      case 'administrator':
        return UserRole.admin;
      default:
        return UserRole.worker;
    }
  }
}
