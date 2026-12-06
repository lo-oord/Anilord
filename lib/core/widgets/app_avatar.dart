import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The person's picture in a circle, ringed in a neutral hairline.
/// Without a picture it falls back to a neutral user mark.
class AppAvatar extends StatelessWidget {
  const AppAvatar({this.avatarUrl, this.size = 88, super.key});

  final String? avatarUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String? path = avatarUrl;

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: 0.12),
          width: 1.2,
        ),
      ),
      child: ClipOval(
        child: path == null || path.isEmpty
            ? _fallback(scheme, size)
            : (path.startsWith('http://') || path.startsWith('https://')
                ? Image.network(
                    path,
                    fit: BoxFit.cover,
                    cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                    errorBuilder:
                        (BuildContext context, Object error, StackTrace? stack) =>
                            _fallback(scheme, size),
                  )
                : path.startsWith('data:')
                ? Image.memory(
                    base64Decode(path.split(',').last),
                    fit: BoxFit.cover,
                    cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                    errorBuilder:
                        (BuildContext context, Object error, StackTrace? stack) =>
                            _fallback(scheme, size),
                  )
                : Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                    errorBuilder:
                        (BuildContext context, Object error, StackTrace? stack) =>
                            _fallback(scheme, size),
                  )),
      ),
    );
  }

  Widget _fallback(ColorScheme scheme, double size) {
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          PhosphorIconsRegular.user,
          size: size * 0.42,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
