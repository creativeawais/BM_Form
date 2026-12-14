import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../constants/app_formatters.dart';
import '../constants/app_strings.dart';
import '../db/database_helper.dart';

class BackupService {
  BackupService({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<void> shareBackup() async {
    final sourcePath = await _databaseHelper.databasePath;
    final backupDir = await getTemporaryDirectory();
    final backupPath = p.join(
      backupDir.path,
      'sfm-backup-${AppFormatters.formatStorageDate(DateTime.now())}.db',
    );
    await File(sourcePath).copy(backupPath);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(backupPath)],
        subject: AppStrings.backupSubject,
        text: AppStrings.backupShareText,
      ),
    );
  }

  Future<bool> importBackup() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['db'],
      allowMultiple: false,
    );
    final pickedPath = result?.files.single.path;
    if (pickedPath == null) return false;

    await _databaseHelper.replaceDatabaseWith(pickedPath);
    return true;
  }
}
