import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ExcelExportService {
  static Future<void> exportAndShare(
    List<Map<String, dynamic>> households,
  ) async {
    if (households.isEmpty) {
      throw ArgumentError('There are no household records to export.');
    }

    final excel = Excel.createExcel();
    excel.rename('Sheet1', 'Households');

    final householdSheet = excel['Households'];
    final memberSheet = excel['Members'];

    householdSheet.appendRow([
      TextCellValue('Household ID'),
      TextCellValue('House Number / Address'),
      TextCellValue('Family Head'),
      TextCellValue('Total Members'),
      TextCellValue('Registered At'),
    ]);

    memberSheet.appendRow([
      TextCellValue('Household ID'),
      TextCellValue('House Number / Address'),
      TextCellValue('Member Name'),
      TextCellValue('Age'),
      TextCellValue('Gender'),
      TextCellValue('Profession'),
      TextCellValue('Mobile'),
      TextCellValue('Is Head'),
    ]);

    for (final household in households) {
      final householdCode = household['household_code']?.toString() ?? '';
      final houseNumber = household['house_number']?.toString() ?? '';
      final members = household['members'] as List<dynamic>? ?? [];

      final headMembers = members.where((member) {
        return member['is_head'] == 1 || member['is_head'] == true;
      });
      final headName = headMembers.isEmpty
          ? ''
          : headMembers.first['name']?.toString() ?? '';

      householdSheet.appendRow([
        TextCellValue(householdCode),
        TextCellValue(houseNumber),
        TextCellValue(headName),
        IntCellValue(members.length),
        TextCellValue(household['created_at']?.toString() ?? ''),
      ]);

      for (final rawMember in members) {
        final member = Map<String, dynamic>.from(rawMember as Map);
        final isHead = member['is_head'] == 1 || member['is_head'] == true;

        memberSheet.appendRow([
          TextCellValue(householdCode),
          TextCellValue(houseNumber),
          TextCellValue(member['name']?.toString() ?? ''),
          IntCellValue((member['age'] as num?)?.toInt() ?? 0),
          TextCellValue(member['gender']?.toString() ?? ''),
          TextCellValue(member['profession']?.toString() ?? ''),
          TextCellValue(member['mobile']?.toString() ?? ''),
          TextCellValue(isHead ? 'Yes' : 'No'),
        ]);
      }
    }

    final bytes = excel.save();
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Excel workbook could not be generated.');
    }

    final directory = await getTemporaryDirectory();
    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');
    final file = File('${directory.path}/village_survey_$timestamp.xlsx');

    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        title: 'Village Survey Excel Export',
        text: 'Village Survey household and family member records.',
        files: [
          XFile(
            file.path,
            mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ),
        ],
      ),
    );
  }
}
