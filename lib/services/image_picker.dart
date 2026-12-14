import 'package:memories/apis/image_picker.g.dart';
import 'package:memories/utils/provider.dart';

final imagePickerProvider = provider((_) => ImagePicker());

class ImagePicker {
  ImagePicker({ImagePickerApi? api}) : _api = api ?? ImagePickerApi();

  final ImagePickerApi _api;

  Future<List<PickedImage>> pickImages({
    required ImageSource source,
    bool allowMultiple = false,
  }) =>
      _api.pickImages(source, allowMultiple);
}