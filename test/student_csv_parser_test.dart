import 'package:flutter_test/flutter_test.dart';
import 'package:e_ibadah/utils/student_csv_parser.dart';

void main() {
  test('parses student CSV including quoted commas and optional class', () {
    final result = parseStudentCsv(
      'full_name,username,password,class_name\r\n'
      '"Ali, bin Abu",ali01,rahsia123,"Tahun 4, Cemerlang"\r\n'
      'Siti,siti01,kunci456,\r\n',
    );

    expect(result.errors, isEmpty);
    expect(result.records, hasLength(2));
    expect(result.records.first.fullName, 'Ali, bin Abu');
    expect(result.records.first.className, 'Tahun 4, Cemerlang');
    expect(result.records.last.className, isNull);
  });

  test('reports invalid rows while keeping valid records', () {
    final result = parseStudentCsv(
      'full_name,username,password\n'
      'Valid Student,valid01,rahsia\n'
      'Missing Username,,short\n',
    );

    expect(result.records, hasLength(1));
    expect(result.errors, hasLength(1));
    expect(result.errors.single, contains('Baris 3'));
  });

  test('requires the expected CSV headers', () {
    final result = parseStudentCsv('name,user,password\nAli,ali01,rahsia\n');

    expect(result.records, isEmpty);
    expect(result.errors.single, contains('full_name, username dan password'));
  });
}
