import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';

class ErrorHandler {
  static void showError(BuildContext context, Object error) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(messageFor(error)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static void showMessage(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  static String messageFor(Object error) {
    if (error is AuthServiceException) {
      return error.message;
    }

    if (error is AuthException) {
      return error.message;
    }

    if (error is StorageException) {
      return error.message;
    }

    if (error is DioException) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return 'Network timeout. Please check your connection and try again.';
      }
      if (error.type == DioExceptionType.badCertificate ||
          error.type == DioExceptionType.connectionError) {
        return 'Unable to reach the network. Please verify your internet connection.';
      }
      final message = error.message;
      return (message != null && message.isNotEmpty)
          ? message
          : 'Network error. Please try again.';
    }

    if (error is SocketException) {
      return 'No internet connection. Please reconnect and try again.';
    }

    if (error is TimeoutException) {
      return 'The request timed out. Please try again later.';
    }

    final message = error.toString().replaceFirst('Exception: ', '').trim();

    if (message.isEmpty) {
      return 'Something went wrong. Please try again.';
    }

    return message;
  }
}
