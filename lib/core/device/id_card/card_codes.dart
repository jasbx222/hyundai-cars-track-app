import 'dart:ui' as ui;

import 'package:camera/camera.dart' show XFile;
import 'package:eid_icao/eid_icao.dart' show IcaoMrzFormat;
import 'package:eid_icao/mrz_scanner.dart';
import 'package:flutter/foundation.dart';

/// Looks for the three printed lines of an identity card. Runs outside the interface thread, as one picture takes a while.
///
/// Null when there are none, or when they are the lines of a passport.
Future<MrzReading?> findCardCodes(MrzImage image) async {
  final reading = await compute(_read, image);
  return reading?.mrz?.format == IcaoMrzFormat.td1 ? reading : null;
}

MrzReading? _read(MrzImage image) => const MrzRecognizer().read(image);

/// The lines in a photo that was already taken, or null when they are not clear.
Future<String?> cardCodesInPhoto(XFile photo) async {
  final codec = await ui.instantiateImageCodec(await photo.readAsBytes());
  final image = (await codec.getNextFrame()).image;
  final (width, height) = (image.width, image.height);
  final pixels = (await image.toByteData())?.buffer.asUint8List();
  image.dispose();
  codec.dispose();
  if (pixels == null) return null;
  // The card may be held along the phone or across it. The reader itself turns a picture that is upside down.
  for (final rotation in [MrzRotation.none, MrzRotation.clockwise90]) {
    final reading = await findCardCodes(MrzImage.rgba(width: width, height: height, bytes: pixels, rotation: rotation));
    if (reading != null && reading.isValid) return reading.text;
  }
  return null;
}

/// The middle half of a camera frame, where the outline of the card is, turned upright.
///
/// [brightness] is the first plane of the frame. Android gives frames as the sensor lies in the phone, iOS gives them upright.
MrzImage cardImage({required int width, required int height, required Uint8List brightness, required int bytesPerRow, required int sensorOrientation}) {
  final lying = width > height;
  final (cropWidth, cropHeight) = lying ? (width ~/ 2, height) : (width, height ~/ 2);
  final start = lying ? width ~/ 4 : (height ~/ 4) * bytesPerRow;
  return MrzImage.luminance(
    width: cropWidth,
    height: cropHeight,
    bytes: Uint8List.sublistView(brightness, start),
    rowStride: bytesPerRow,
    rotation: !lying
        ? MrzRotation.none
        : switch (sensorOrientation) { 90 => MrzRotation.clockwise90, 270 => MrzRotation.counterClockwise90, 180 => MrzRotation.upsideDown, _ => MrzRotation.none },
  );
}
