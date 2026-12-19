import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

final Set<String> _registeredViewIds = <String>{};

/// Renders an embedded iframe directly inside the Flutter Web app
/// (supports YouTube embed URLs, PDFs, Google Slides/Docs, etc.).
Widget buildEmbeddedMediaView({
  required BuildContext context,
  required String url,
  required String viewId,
  required bool isYouTube,
  required VoidCallback onOpenInApp,
}) {
  final safeId = 'ukkmate_embed_${viewId.hashCode.abs()}';
  if (!_registeredViewIds.contains(safeId)) {
    _registeredViewIds.add(safeId);
    ui_web.platformViewRegistry.registerViewFactory(safeId, (int _) {
      final iframe = web.HTMLIFrameElement()
        ..src = url
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allowFullscreen = true
        ..setAttribute(
          'allow',
          'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture',
        );
      return iframe;
    });
  }

  return ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: AspectRatio(
      aspectRatio: isYouTube ? 16 / 9 : 4 / 3,
      child: HtmlElementView(viewType: safeId),
    ),
  );
}
