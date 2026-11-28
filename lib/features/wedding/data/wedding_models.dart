class WeddingOverview {
  const WeddingOverview({
    required this.wedding,
    required this.stats,
  });

  final Wedding wedding;
  final WeddingStats stats;

  factory WeddingOverview.fromJson(Map<String, dynamic> json) {
    return WeddingOverview(
      wedding: Wedding.fromJson(json['wedding'] as Map<String, dynamic>),
      stats: WeddingStats.fromJson(json['stats'] as Map<String, dynamic>),
    );
  }
}

class WeddingStats {
  const WeddingStats({
    required this.countdownDays,
    required this.totalTasks,
    required this.completedTasks,
    required this.progressPercentage,
    required this.totalPlannedBudget,
    required this.totalActualExpense,
    required this.remainingBudget,
    required this.totalDepositsPaid,
    required this.outstandingPayments,
    required this.budgetUtilizationPct,
    required this.totalGuests,
    required this.totalAttendingPax,
    required this.rsvpAttendingCount,
    required this.rsvpPendingCount,
    required this.rsvpDeclinedCount,
    required this.totalVendors,
    required this.bookedVendorsCount,
    required this.upcomingEventsCount,
  });

  final int countdownDays;
  final int totalTasks;
  final int completedTasks;
  final double progressPercentage;
  final double totalPlannedBudget;
  final double totalActualExpense;
  final double remainingBudget;
  final double totalDepositsPaid;
  final double outstandingPayments;
  final double budgetUtilizationPct;
  final int totalGuests;
  final int totalAttendingPax;
  final int rsvpAttendingCount;
  final int rsvpPendingCount;
  final int rsvpDeclinedCount;
  final int totalVendors;
  final int bookedVendorsCount;
  final int upcomingEventsCount;

  factory WeddingStats.fromJson(Map<String, dynamic> json) {
    return WeddingStats(
      countdownDays: (json['countdown_days'] as num?)?.toInt() ?? 0,
      totalTasks: (json['total_tasks'] as num?)?.toInt() ?? 0,
      completedTasks: (json['completed_tasks'] as num?)?.toInt() ?? 0,
      progressPercentage:
          (json['progress_percentage'] as num?)?.toDouble() ?? 0.0,
      totalPlannedBudget:
          (json['total_planned_budget'] as num?)?.toDouble() ?? 0.0,
      totalActualExpense:
          (json['total_actual_expense'] as num?)?.toDouble() ?? 0.0,
      remainingBudget: (json['remaining_budget'] as num?)?.toDouble() ?? 0.0,
      totalDepositsPaid:
          (json['total_deposits_paid'] as num?)?.toDouble() ?? 0.0,
      outstandingPayments:
          (json['outstanding_payments'] as num?)?.toDouble() ?? 0.0,
      budgetUtilizationPct:
          (json['budget_utilization_pct'] as num?)?.toDouble() ?? 0.0,
      totalGuests: (json['total_guests'] as num?)?.toInt() ?? 0,
      totalAttendingPax: (json['total_attending_pax'] as num?)?.toInt() ?? 0,
      rsvpAttendingCount: (json['rsvp_attending_count'] as num?)?.toInt() ?? 0,
      rsvpPendingCount: (json['rsvp_pending_count'] as num?)?.toInt() ?? 0,
      rsvpDeclinedCount: (json['rsvp_declined_count'] as num?)?.toInt() ?? 0,
      totalVendors: (json['total_vendors'] as num?)?.toInt() ?? 0,
      bookedVendorsCount: (json['booked_vendors_count'] as num?)?.toInt() ?? 0,
      upcomingEventsCount:
          (json['upcoming_events_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class Wedding {
  const Wedding({
    required this.id,
    required this.title,
    required this.brideName,
    required this.groomName,
    required this.weddingDate,
    this.venueName,
    required this.totalBudget,
    this.notes,
    required this.status,
    this.checklists = const [],
    this.budgets = const [],
    this.guests = const [],
    this.vendors = const [],
    this.timelines = const [],
    this.members = const [],
  });

  final String id;
  final String title;
  final String brideName;
  final String groomName;
  final DateTime weddingDate;
  final String? venueName;
  final double totalBudget;
  final String? notes;
  final String status;
  final List<WeddingChecklist> checklists;
  final List<WeddingBudget> budgets;
  final List<WeddingGuest> guests;
  final List<WeddingVendor> vendors;
  final List<WeddingTimelineEvent> timelines;
  final List<WeddingMember> members;

  factory Wedding.fromJson(Map<String, dynamic> json) {
    return Wedding(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      brideName: json['bride_name'] as String? ?? '',
      groomName: json['groom_name'] as String? ?? '',
      weddingDate: DateTime.tryParse(json['wedding_date'] as String? ?? '') ??
          DateTime.now(),
      venueName: json['venue_name'] as String?,
      totalBudget: (json['total_budget'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes'] as String?,
      status: json['status'] as String? ?? 'planning',
      checklists: (json['checklists'] as List<dynamic>?)
              ?.map((e) => WeddingChecklist.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      budgets: (json['budgets'] as List<dynamic>?)
              ?.map((e) => WeddingBudget.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      guests: (json['guests'] as List<dynamic>?)
              ?.map((e) => WeddingGuest.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      vendors: (json['vendors'] as List<dynamic>?)
              ?.map((e) => WeddingVendor.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      timelines: (json['timelines'] as List<dynamic>?)
              ?.map((e) =>
                  WeddingTimelineEvent.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      members: (json['members'] as List<dynamic>?)
              ?.map((e) => WeddingMember.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class WeddingChecklist {
  const WeddingChecklist({
    required this.id,
    required this.weddingId,
    required this.title,
    this.description,
    required this.category,
    this.dueDate,
    required this.priority,
    required this.status,
    this.estimatedCost,
    this.notes,
  });

  final String id;
  final String weddingId;
  final String title;
  final String? description;
  final String category;
  final DateTime? dueDate;
  final String priority; // low, medium, high
  final String status; // pending, in_progress, completed
  final double? estimatedCost;
  final String? notes;

  factory WeddingChecklist.fromJson(Map<String, dynamic> json) {
    return WeddingChecklist(
      id: json['id'] as String? ?? '',
      weddingId: json['wedding_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      category: json['category'] as String? ?? 'General',
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'] as String)
          : null,
      priority: json['priority'] as String? ?? 'medium',
      status: json['status'] as String? ?? 'pending',
      estimatedCost: (json['estimated_cost'] as num?)?.toDouble(),
      notes: json['notes'] as String?,
    );
  }
}

class WeddingBudget {
  const WeddingBudget({
    required this.id,
    required this.weddingId,
    this.vendorId,
    required this.itemName,
    required this.category,
    required this.plannedCost,
    required this.actualCost,
    required this.depositPaid,
    this.dueDate,
    required this.paymentStatus, // unpaid, deposit_paid, paid
    this.notes,
  });

  final String id;
  final String weddingId;
  final String? vendorId;
  final String itemName;
  final String category;
  final double plannedCost;
  final double actualCost;
  final double depositPaid;
  final DateTime? dueDate;
  final String paymentStatus;
  final String? notes;

  factory WeddingBudget.fromJson(Map<String, dynamic> json) {
    return WeddingBudget(
      id: json['id'] as String? ?? '',
      weddingId: json['wedding_id'] as String? ?? '',
      vendorId: json['vendor_id'] as String?,
      itemName: json['item_name'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      plannedCost: (json['planned_cost'] as num?)?.toDouble() ?? 0.0,
      actualCost: (json['actual_cost'] as num?)?.toDouble() ?? 0.0,
      depositPaid: (json['deposit_paid'] as num?)?.toDouble() ?? 0.0,
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'] as String)
          : null,
      paymentStatus: json['payment_status'] as String? ?? 'unpaid',
      notes: json['notes'] as String?,
    );
  }
}

class WeddingGuest {
  const WeddingGuest({
    required this.id,
    required this.weddingId,
    required this.name,
    this.contact,
    required this.side, // bride, groom, both
    required this.invitationStatus, // not_sent, sent, delivered
    required this.rsvpStatus, // pending, attending, declined
    required this.attendeesCount,
    this.mealPreference,
    this.notes,
  });

  final String id;
  final String weddingId;
  final String name;
  final String? contact;
  final String side;
  final String invitationStatus;
  final String rsvpStatus;
  final int attendeesCount;
  final String? mealPreference;
  final String? notes;

  factory WeddingGuest.fromJson(Map<String, dynamic> json) {
    return WeddingGuest(
      id: json['id'] as String? ?? '',
      weddingId: json['wedding_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      contact: json['contact'] as String?,
      side: json['side'] as String? ?? 'both',
      invitationStatus: json['invitation_status'] as String? ?? 'not_sent',
      rsvpStatus: json['rsvp_status'] as String? ?? 'pending',
      attendeesCount: (json['attendees_count'] as num?)?.toInt() ?? 1,
      mealPreference: json['meal_preference'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

class WeddingVendor {
  const WeddingVendor({
    required this.id,
    required this.weddingId,
    required this.name,
    required this.category,
    this.contactPerson,
    this.phone,
    this.email,
    required this.quotedPrice,
    required this.bookingStatus, // in_discussion, quoted, booked, completed, cancelled
    required this.depositAmount,
    required this.remainingBalance,
    this.contractRef,
    this.notes,
  });

  final String id;
  final String weddingId;
  final String name;
  final String category;
  final String? contactPerson;
  final String? phone;
  final String? email;
  final double quotedPrice;
  final String bookingStatus;
  final double depositAmount;
  final double remainingBalance;
  final String? contractRef;
  final String? notes;

  factory WeddingVendor.fromJson(Map<String, dynamic> json) {
    return WeddingVendor(
      id: json['id'] as String? ?? '',
      weddingId: json['wedding_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      contactPerson: json['contact_person'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      quotedPrice: (json['quoted_price'] as num?)?.toDouble() ?? 0.0,
      bookingStatus: json['booking_status'] as String? ?? 'in_discussion',
      depositAmount: (json['deposit_amount'] as num?)?.toDouble() ?? 0.0,
      remainingBalance: (json['remaining_balance'] as num?)?.toDouble() ?? 0.0,
      contractRef: json['contract_ref'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

class WeddingTimelineEvent {
  const WeddingTimelineEvent({
    required this.id,
    required this.weddingId,
    required this.title,
    required this.category,
    required this.eventDate,
    this.startTime,
    this.endTime,
    this.location,
    required this.status,
    this.notes,
  });

  final String id;
  final String weddingId;
  final String title;
  final String category;
  final DateTime eventDate;
  final String? startTime;
  final String? endTime;
  final String? location;
  final String status;
  final String? notes;

  factory WeddingTimelineEvent.fromJson(Map<String, dynamic> json) {
    return WeddingTimelineEvent(
      id: json['id'] as String? ?? '',
      weddingId: json['wedding_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? 'ceremony',
      eventDate: DateTime.tryParse(json['event_date'] as String? ?? '') ??
          DateTime.now(),
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      location: json['location'] as String?,
      status: json['status'] as String? ?? 'upcoming',
      notes: json['notes'] as String?,
    );
  }
}

class WeddingMember {
  const WeddingMember({
    required this.weddingId,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.role,
    required this.createdAt,
  });

  final String weddingId;
  final String userId;
  final String userName;
  final String userEmail;
  final String role; // owner, member
  final DateTime createdAt;

  factory WeddingMember.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? {};
    return WeddingMember(
      weddingId: json['wedding_id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      userName: user['name'] as String? ?? 'Unknown',
      userEmail: user['email'] as String? ?? '',
      role: json['role'] as String? ?? 'member',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
