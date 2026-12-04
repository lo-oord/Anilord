import 'package:material_ui/material_ui.dart';

/// Whether the system asks for reduced motion. Every non-essential animation
/// checks this so the interface stays still when asked.
bool prefersReducedMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// The duration to use, collapsed to zero under reduce-motion.
Duration motionDuration(BuildContext context, Duration duration) =>
    prefersReducedMotion(context) ? Duration.zero : duration;
