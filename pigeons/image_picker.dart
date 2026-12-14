import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/apis/image_picker.g.dart',
    dartOptions: DartOptions(),
    kotlinOut:
        'android/app/src/main/kotlin/dev/loner/memories/ImagePickerApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.loner.memories'),
    cppHeaderOut: 'windows/runner/image_picker_api.g.h',
    cppSourceOut: 'windows/runner/image_picker_api.g.cpp',
    cppOptions: CppOptions(namespace: 'memories'),
    dartPackageName: 'memories',
  ),
)
enum ImageSource { camera, gallery }

class PickedImage {
  PickedImage({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

@HostApi()
abstract class ImagePickerApi {
  @async
  List<PickedImage> pickImages(ImageSource source, bool allowMultiple);
}