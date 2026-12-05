import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Seam over file_picker so tests can inject a fake.
///
/// FilePicker is final and its methods are static as of 11.0.0, so
/// assigning FilePicker.platform is no longer possible.
class HoodikFilePicker {
  const HoodikFilePicker();

  /// [compressionQuality] is fixed at 30. file_picker 8.3.7 defaulted to
  /// allowCompression true and compressionQuality 30. 11.x dropped
  /// allowCompression and defaults quality to 0, which skips image
  /// compression on Android. 30 keeps those picks the same.
  Future<FilePickerResult?> pickFiles({
    FileType type = FileType.any,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    void Function(FilePickerStatus)? onFileLoading,
  }) {
    return FilePicker.pickFiles(
      type: type,
      allowMultiple: allowMultiple,
      withData: withData,
      withReadStream: withReadStream,
      onFileLoading: onFileLoading,
      compressionQuality: 30,
    );
  }

  Future<String?> saveFile({String? dialogTitle, String? fileName}) {
    return FilePicker.saveFile(dialogTitle: dialogTitle, fileName: fileName);
  }

  Future<String?> getDirectoryPath({String? dialogTitle}) {
    return FilePicker.getDirectoryPath(dialogTitle: dialogTitle);
  }
}

final hoodikFilePickerProvider = Provider<HoodikFilePicker>(
  (ref) => const HoodikFilePicker(),
);
