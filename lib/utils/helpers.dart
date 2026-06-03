// ============================================
// Apple.NET - Utility / Helper Functions
// ============================================

import 'dart:convert';
import 'dart:math';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:intl/intl.dart';

// ============================================
// Date Formatting
// ============================================

/// Formats a millisecond timestamp into a full Arabic date string.
/// Example: "١٥ فبراير ٢٠٢٥، ٠٣:٤٥ م"
String formatDate(int timestamp) {
  final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
  return DateFormat.yMMMMd('ar_YE').add_jm().format(date);
}

/// Formats a millisecond timestamp into a short Arabic date string.
/// Example: "١٥ فبراير"
String formatDateShort(int timestamp) {
  final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
  return DateFormat.MMMd('ar_YE').format(date);
}

// ============================================
// Currency Formatting
// ============================================

/// Formats an integer amount as "amount ريال".
/// Example: formatCurrency(500) → "500 ريال"
String formatCurrency(int amount) {
  return '$amount ريال';
}

// ============================================
// Code Normalization
// ============================================

/// Normalizes an input code by:
///   1. Converting Arabic (٠-٩) and Persian (۰-۹) numerals to Latin (0-9)
///   2. Stripping all whitespace
///   3. Converting to uppercase
String normalizeCode(String code) {
  // Map of Arabic/Persian digits → Latin digits
  const digitMap = {
    0x0660: '0', // Arabic-Indic ٠
    0x0661: '1', // Arabic-Indic ١
    0x0662: '2', // Arabic-Indic ٢
    0x0663: '3', // Arabic-Indic ٣
    0x0664: '4', // Arabic-Indic ٤
    0x0665: '5', // Arabic-Indic ٥
    0x0666: '6', // Arabic-Indic ٦
    0x0667: '7', // Arabic-Indic ٧
    0x0668: '8', // Arabic-Indic ٨
    0x0669: '9', // Arabic-Indic ٩
    0x06F0: '0', // Extended Arabic-Indic ۰
    0x06F1: '1', // Extended Arabic-Indic ۱
    0x06F2: '2', // Extended Arabic-Indic ۲
    0x06F3: '3', // Extended Arabic-Indic ۳
    0x06F4: '4', // Extended Arabic-Indic ۴
    0x06F5: '5', // Extended Arabic-Indic ۵
    0x06F6: '6', // Extended Arabic-Indic ۶
    0x06F7: '7', // Extended Arabic-Indic ۷
    0x06F8: '8', // Extended Arabic-Indic ۸
    0x06F9: '9', // Extended Arabic-Indic ۹
  };

  final buffer = StringBuffer();
  for (final rune in code.runes) {
    if (digitMap.containsKey(rune)) {
      buffer.write(digitMap[rune]);
    } else if (rune != 0x20 && // space
        rune != 0x09 && // tab
        rune != 0x0A && // newline
        rune != 0x0D) {
      // carriage return
      buffer.write(String.fromCharCode(rune));
    }
    // else: skip whitespace
  }
  return buffer.toString().toUpperCase();
}

// ============================================
// Validation
// ============================================

/// Basic email validation using a standard regex pattern.
bool validateEmail(String email) {
  final regex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  return regex.hasMatch(email);
}

/// Validates a Yemen phone number.
/// Accepts formats:
///   - +967 7XX XXX XXX
///   - 967 7XX XXX XXX
///   - 07XX XXX XXX
///   - 7XX XXX XXX
/// After stripping non-digits, must match: 9677XXXXXXXX or 7XXXXXXXX
/// (i.e. 7 followed by 8 digits, optionally preceded by 967)
bool validateYemenPhone(String phone) {
  // Strip all non-digit characters
  final digits = phone.replaceAll(RegExp(r'\D'), '');

  // Must end with 7 + 8 digits = 9 digits total
  // Optional 967 prefix makes it 12 digits
  if (digits.length == 9 && digits.startsWith('7')) {
    return true;
  }
  if (digits.length == 12 && digits.startsWith('9677')) {
    return true;
  }
  // Also handle 10 digits starting with 07 (the 0 was kept)
  if (digits.length == 10 && digits.startsWith('07')) {
    return true;
  }
  return false;
}

// ============================================
// Input Sanitization
// ============================================

/// Strips HTML tags from the input string.
String sanitizeInput(String input) {
  return input.replaceAll(RegExp(r'<[^>]*>'), '');
}

// ============================================
// Rate Limiting
// ============================================

/// Checks whether an action is allowed based on recent attempt timestamps.
///
/// [attempts] is a list of millisecond timestamps of previous attempts.
/// [maxAttempts] is the maximum number of allowed attempts within the window.
/// [windowMs] is the time window in milliseconds.
///
/// Returns a record with:
///   - `allowed`: whether the action is permitted
///   - `remainingMs`: milliseconds until the oldest attempt expires (0 if allowed)
({bool allowed, int remainingMs}) checkRateLimit(
  List<int> attempts,
  int maxAttempts,
  int windowMs,
) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final recentAttempts = attempts.where((t) => now - t < windowMs).toList();

  if (recentAttempts.length >= maxAttempts) {
    final oldestInWindow = recentAttempts.first;
    final remainingMs = windowMs - (now - oldestInWindow);
    return (allowed: false, remainingMs: remainingMs);
  }
  return (allowed: true, remainingMs: 0);
}

// ============================================
// Image Compression
// ============================================

/// Compresses an image at [imagePath] and returns its Base64 representation.
///
/// Compresses to JPEG with quality 70 and max dimension 800px.
Future<String> compressImageToBase64(String imagePath) async {
  final compressed = await FlutterImageCompress.compressWithFile(
    imagePath,
    quality: 70,
    minWidth: 800,
    minHeight: 800,
    format: CompressFormat.jpeg,
  );

  if (compressed == null) {
    throw Exception('Failed to compress image: $imagePath');
  }

  return base64Encode(compressed);
}

// ============================================
// ID Generation
// ============================================

const _idChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
final _random = Random.secure();

/// Generates a random 20-character ID string using cryptographically secure random.
String generateId() {
  return List.generate(20, (_) => _idChars[_random.nextInt(_idChars.length)]).join();
}
