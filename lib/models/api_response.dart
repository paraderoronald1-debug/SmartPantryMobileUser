import 'package:flutter/foundation.dart';

import 'app_user.dart';

/// Generic API response wrapper
@immutable
class ApiTokenResponse {
  final String accessToken;
  final String? refreshToken;
  final String tokenType;
  final AppUser user;

  const ApiTokenResponse({
    required this.accessToken,
    this.refreshToken,
    required this.tokenType,
    required this.user,
  });

  /// Create from JSON response
  factory ApiTokenResponse.fromJson(Map<String, dynamic> json) {
    return ApiTokenResponse(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String?,
      tokenType: json['token_type'] as String? ?? 'bearer',
      user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'token_type': tokenType,
    'user': user,
  };
}

/// Paginated response for list endpoints
@immutable
class PaginatedResponse<T> {
  final List<T> items;
  final PaginationMeta meta;

  const PaginatedResponse({required this.items, required this.meta});
}

/// Pagination metadata
@immutable
class PaginationMeta {
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  const PaginationMeta({
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  /// Create from JSON response
  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      total: json['total'] as int? ?? 0,
      page: json['page'] as int? ?? 1,
      pageSize: json['page_size'] as int? ?? 20,
      totalPages: json['total_pages'] as int? ?? 1,
    );
  }

  /// Check if there's a next page
  bool get hasNextPage => page < totalPages;

  /// Check if there's a previous page
  bool get hasPreviousPage => page > 1;

  /// Get next page number
  int get nextPage => page + 1;

  /// Get previous page number
  int get previousPage => (page - 1).clamp(1, totalPages);
}
