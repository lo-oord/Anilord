import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('com.anilord.app/settings');

/// Opens the app's own notification settings page, where a blocked permission
/// can be turned back on.
Future<void> openNotificationSettings() async {
  try {
    await _channel.invokeMethod<void>('openNotificationSettings');
  } on Object {
    // The platform page is a convenience; the snackbar still explains.
  }
}
