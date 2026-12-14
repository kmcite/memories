#pragma once

#include <flutter/encodable_value.h>

#include <functional>
#include <string>

#include "image_picker_api.g.h"

namespace memories {

class ImagePickerHost final : public ImagePickerApi {
 public:
  void PickImages(
      const ImageSource& source,
      bool allow_multiple,
      std::function<void(ErrorOr<::flutter::EncodableList> reply)> result)
      override;

 private:
  ErrorOr<::flutter::EncodableList> PickFromGallery(bool allow_multiple);
};

}  // namespace memories