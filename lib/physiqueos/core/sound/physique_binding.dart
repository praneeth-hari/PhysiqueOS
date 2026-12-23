// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';

/// Gives every button, tab and list row PhysiqueOS's tap sound (seam S13).
///
/// On Android, Flutter's own controls ask the phone for its click when they are
/// tapped. This binding hears that request and plays the app's sound instead,
/// so no screen has to do anything. With app sounds off, the phone answers as
/// it always did.
class PhysiqueBinding extends WidgetsFlutterBinding {
  /// A binding that exists already, such as a test's, stays.
  static WidgetsBinding ensureInitialized() {
    try {
      return WidgetsBinding.instance;
    } on Object {
      PhysiqueBinding();
      return WidgetsBinding.instance;
    }
  }

  @override
  BinaryMessenger createBinaryMessenger() =>
      TapSoundMessenger(super.createBinaryMessenger());
}

@visibleForTesting
class TapSoundMessenger implements BinaryMessenger {
  static const _codec = JSONMethodCodec();

  final BinaryMessenger _inner;

  const TapSoundMessenger(this._inner);

  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    if (channel == SystemChannels.platform.name && message != null) {
      final sounds = AppSounds.instance;
      if (sounds != null && sounds.enabled.value && AppSounds.isSupported) {
        final call = _codec.decodeMethodCall(message);
        if (call.method == 'SystemSound.play' &&
            call.arguments == SystemSoundType.click.toString()) {
          sounds.play(AppSound.tap);
          return Future.value(_codec.encodeSuccessEnvelope(null));
        }
      }
    }
    return _inner.send(channel, message);
  }

  @override
  void setMessageHandler(String channel, MessageHandler? handler) =>
      _inner.setMessageHandler(channel, handler);

  @override
  // ignore: deprecated_member_use
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    PlatformMessageResponseCallback? callback,
    // ignore: deprecated_member_use
  ) => _inner.handlePlatformMessage(channel, data, callback);
}
