import 'dart:async';
import 'dart:ui' as ui;

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A back camera that sees one picture, and gives its frames as an iPhone does.
class MadeUpCamera extends CameraPlatform {
  MadeUpCamera(this.photo);

  final String photo;
  int photos = 0;
  int films = 0;

  @override
  Future<List<CameraDescription>> availableCameras() async =>
      const [CameraDescription(name: 'back', lensDirection: CameraLensDirection.back, sensorOrientation: 90)];

  @override
  Future<int> createCameraWithSettings(CameraDescription cameraDescription, MediaSettings mediaSettings) async => 1;

  @override
  Future<void> initializeCamera(int cameraId, {ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown}) async {}

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(const CameraInitializedEvent(1, 1920, 1080, ExposureMode.auto, true, FocusMode.auto, true));

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) => StreamController<CameraErrorEvent>().stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() => const Stream.empty();

  @override
  bool supportsImageStreaming() => true;

  @override
  Stream<CameraImageData> onStreamedFrameAvailable(int cameraId, {CameraImageStreamOptions? options}) async* {
    final codec = await ui.instantiateImageCodec(await XFile(photo).readAsBytes());
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData())!.buffer.asUint8List();
    final frame = CameraImageData(
      format: const CameraImageFormat(ImageFormatGroup.yuv420, raw: 0),
      width: image.width,
      height: image.height,
      planes: [CameraImagePlane(bytes: Uint8List.fromList([for (var i = 0; i < pixels.length; i += 4) pixels[i + 1]]), bytesPerRow: image.width)],
    );
    while (true) {
      yield frame;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  @override
  Future<XFile> takePicture(int cameraId) async {
    photos++;
    return XFile(photo);
  }

  @override
  Future<void> prepareForVideoRecording() async {}

  @override
  Future<void> startVideoCapturing(VideoCaptureOptions options) async {}

  @override
  Future<XFile> stopVideoRecording(int cameraId) async {
    films++;
    return XFile(photo);
  }

  @override
  Widget buildPreview(int cameraId) => const ColoredBox(color: Color(0xFF333333));

  @override
  Future<void> dispose(int cameraId) async {}
}
