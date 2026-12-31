import 'package:image_picker/image_picker.dart';

import '../models/seller.dart';

/// Lets the seller choose product pictures. Swapped for a stand-in in tests.
typedef PickPhotos = Future<List<PickedPhoto>> Function({required bool camera, required int limit});

/// Pictures from the phone's gallery or camera, scaled down so they upload quickly and stay under 10 MB.
Future<List<PickedPhoto>> pickPhotosFromPhone({required bool camera, required int limit}) async {
  if (limit <= 0) return const [];
  final picker = ImagePicker();
  const size = 2000.0;
  const quality = 85;
  final List<XFile> files;
  if (camera) {
    final shot = await picker.pickImage(source: ImageSource.camera, maxWidth: size, maxHeight: size, imageQuality: quality);
    files = [?shot];
  } else if (limit == 1) {
    final one = await picker.pickImage(source: ImageSource.gallery, maxWidth: size, maxHeight: size, imageQuality: quality);
    files = [?one];
  } else {
    files = await picker.pickMultiImage(maxWidth: size, maxHeight: size, imageQuality: quality, limit: limit);
  }
  return [
    for (final f in files.take(limit)) PickedPhoto(bytes: await f.readAsBytes(), name: f.name),
  ];
}
