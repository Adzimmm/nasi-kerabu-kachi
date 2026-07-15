import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Renders a network image using a native HTML <img> element, which bypasses
/// Flutter's XHR-based image loader and therefore avoids cross-origin (CORS)
/// restrictions imposed by the browser.
class WebNetworkImage extends StatefulWidget {
  const WebNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  final String url;
  final BoxFit fit;
  final Widget? fallback;

  @override
  State<WebNetworkImage> createState() => _WebNetworkImageState();
}

class _WebNetworkImageState extends State<WebNetworkImage> {
  static final Set<String> _registered = {};

  String get _viewType => 'web-img-${widget.url.hashCode}';

  String _objectFitValue() {
    switch (widget.fit) {
      case BoxFit.contain:
        return 'contain';
      case BoxFit.fill:
        return 'fill';
      case BoxFit.none:
        return 'none';
      case BoxFit.scaleDown:
        return 'scale-down';
      default:
        return 'cover';
    }
  }

  @override
  void initState() {
    super.initState();
    if (!_registered.contains(_viewType)) {
      _registered.add(_viewType);
      final objectFit = _objectFitValue();
      ui_web.platformViewRegistry.registerViewFactory(
        _viewType,
        (_) {
          final img =
              web.document.createElement('img') as web.HTMLImageElement;
          img.src = widget.url;
          img.style.width = '100%';
          img.style.height = '100%';
          img.style.objectFit = objectFit;
          img.style.display = 'block';
          return img;
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.url.isEmpty) {
      return widget.fallback ?? const SizedBox.shrink();
    }
    return HtmlElementView(viewType: _viewType);
  }
}
