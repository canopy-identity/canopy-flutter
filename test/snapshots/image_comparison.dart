import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// How far a channel may differ, out of 255, before its pixel counts as
/// changed: room for the rendering differences between two Macs drawing with
/// the same tools.
const int channelTolerance = 2;

/// An image as rows of 8-bit RGBA, alpha premultiplied.
class Pixels {
  /// [bytes] of an image [width] by [height].
  const Pixels(this.width, this.height, this.bytes);

  /// The image's width.
  final int width;

  /// The image's height.
  final int height;

  /// Four bytes a pixel, row after row.
  final Uint8List bytes;

  /// Its size, as a failure names it.
  String get size => '${width}x$height';

  /// The pixels of a PNG image.
  static Future<Pixels> ofPng(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData();
    final pixels = Pixels(
      image.width,
      image.height,
      data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );

    image.dispose();
    codec.dispose();

    return pixels;
  }

  /// These pixels as PNG bytes.
  Future<Uint8List> png() async {
    final drawn = Completer<ui.Image>();

    ui.decodeImageFromPixels(
      bytes,
      width,
      height,
      ui.PixelFormat.rgba8888,
      drawn.complete,
    );

    final image = await drawn.future;
    final data = await image.toByteData(format: ui.ImageByteFormat.png);

    image.dispose();

    return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}

/// A drawn image checked against its approved one, pixel by pixel.
class ImageComparison {
  ImageComparison._(this.drawn, this.approved);

  /// The image drawn now.
  final Pixels drawn;

  /// The approved image.
  final Pixels approved;

  /// The two PNG images decoded.
  static Future<ImageComparison> of(
    Uint8List drawn,
    Uint8List approved,
  ) async => ImageComparison._(
    await Pixels.ofPng(drawn),
    await Pixels.ofPng(approved),
  );

  /// How the images differ, or `null` where every channel of every pixel is
  /// within [channelTolerance].
  String? get difference {
    if (drawn.width != approved.width || drawn.height != approved.height) {
      return 'drawn ${drawn.size}, approved ${approved.size}';
    }

    var count = 0;
    var largest = 0;

    for (var pixel = 0; pixel < drawn.width * drawn.height; pixel++) {
      final most = _channelDifference(pixel * 4, pixel * 4);

      if (most > channelTolerance) {
        count++;
        largest = most > largest ? most : largest;
      }
    }

    return count == 0
        ? null
        : '$count pixels differ, the largest channel by $largest of 255';
  }

  /// The approved image dimmed, with every pixel that differs, or that only
  /// one of the two images covers, in solid red, at the larger of the two
  /// sizes.
  Pixels diff() {
    final width = drawn.width > approved.width ? drawn.width : approved.width;
    final height = drawn.height > approved.height
        ? drawn.height
        : approved.height;
    final bytes = Uint8List(width * height * 4);

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final out = (y * width + x) * 4;
        final inDrawn = x < drawn.width && y < drawn.height;
        final inApproved = x < approved.width && y < approved.height;
        final mine = (y * drawn.width + x) * 4;
        final theirs = (y * approved.width + x) * 4;

        if (!inDrawn ||
            !inApproved ||
            _channelDifference(mine, theirs) > channelTolerance) {
          bytes.setRange(out, out + 4, const [255, 0, 0, 255]);
        } else {
          for (var channel = 0; channel < 3; channel++) {
            bytes[out + channel] = _dimmed(approved.bytes[theirs + channel]);
          }

          bytes[out + 3] = 255;
        }
      }
    }

    return Pixels(width, height, bytes);
  }

  /// The largest difference of one channel between the pixel at [mine] in
  /// the drawn image and the one at [theirs] in the approved image.
  int _channelDifference(int mine, int theirs) {
    var most = 0;

    for (var channel = 0; channel < 4; channel++) {
      final apart =
          (drawn.bytes[mine + channel] - approved.bytes[theirs + channel])
              .abs();

      most = apart > most ? apart : most;
    }

    return most;
  }

  /// [value] faded three quarters of the way to white.
  static int _dimmed(int value) => (value + 3 * 255) ~/ 4;
}
