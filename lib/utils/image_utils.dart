import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Shared crash-safe image decoding and rendering helpers for Base64, network URLs, and assets.
class ImageUtils {
  /// Attempts to decode a Base64 string (supporting optional `data:image/...;base64,` prefix).
  /// Returns `null` cleanly instead of throwing `FormatException` if invalid.
  static Uint8List? tryDecodeBase64(String? source) {
    if (source == null) return null;
    final trimmed = source.trim();
    if (trimmed.isEmpty ||
        trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('assets/')) {
      return null;
    }

    var raw = trimmed;
    final commaIdx = raw.indexOf(',');
    if (raw.startsWith('data:') && commaIdx != -1) {
      raw = raw.substring(commaIdx + 1);
    }

    try {
      final bytes = base64Decode(raw);
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  /// Safely builds an [ImageProvider] from Base64, HTTP(S) URL, or asset path.
  static ImageProvider? safeImageProvider(String? source) {
    if (source == null || source.trim().isEmpty) return null;
    final trimmed = source.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return NetworkImage(trimmed);
    }
    if (trimmed.startsWith('assets/')) {
      return AssetImage(trimmed);
    }
    final bytes = tryDecodeBase64(trimmed);
    if (bytes != null) {
      return MemoryImage(bytes);
    }
    return null;
  }

  /// Renders an image widget safely with graceful fallback when Base64 or network loading fails.
  static Widget buildImage(
    String? source, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Widget? fallback,
  }) {
    final defaultFallback = fallback ??
        Container(
          width: width,
          height: height,
          color: Colors.grey.shade200,
          child: const Center(
            child: Icon(Icons.image_not_supported, color: Colors.grey),
          ),
        );

    if (source == null || source.trim().isEmpty) {
      return defaultFallback;
    }

    final trimmed = source.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => defaultFallback,
      );
    }
    if (trimmed.startsWith('assets/')) {
      return Image.asset(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => defaultFallback,
      );
    }

    final bytes = tryDecodeBase64(trimmed);
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => defaultFallback,
      );
    }
    return defaultFallback;
  }
}
