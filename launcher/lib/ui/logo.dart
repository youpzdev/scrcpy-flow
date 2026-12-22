import 'dart:async';

import 'package:flutter/material.dart';

import 'tokens.dart';

const _image = AssetImage('assets/logo.png');

Future<void> loadLogo() {
  final done = Completer<void>();
  final stream = _image.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (image, _) {
      image.dispose();
      stream.removeListener(listener);
      done.complete();
    },
    onError: (error, stack) {
      stream.removeListener(listener);
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'launcher',
          context: ErrorDescription('загрузка assets/logo.png'),
        ),
      );
      done.complete();
    },
  );
  stream.addListener(listener);

  return done.future;
}

class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Image(
      image: _image,
      width: Tk.logoSize,
      height: Tk.logoSize,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}
