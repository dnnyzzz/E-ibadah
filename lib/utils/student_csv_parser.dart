class StudentCsvRecord {
  final String fullName;
  final String username;
  final String password;
  final String? className;

  const StudentCsvRecord({
    required this.fullName,
    required this.username,
    required this.password,
    this.className,
  });
}

class StudentCsvParseResult {
  final List<StudentCsvRecord> records;
  final List<String> errors;

  const StudentCsvParseResult({
    required this.records,
    required this.errors,
  });
}

StudentCsvParseResult parseStudentCsv(String source) {
  final rows = <List<String>>[];
  final row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  var afterQuote = false;

  for (var index = 0; index < source.length; index++) {
    final character = source[index];
    if (quoted) {
      if (character == '"') {
        if (index + 1 < source.length && source[index + 1] == '"') {
          field.write('"');
          index++;
        } else {
          quoted = false;
          afterQuote = true;
        }
      } else {
        field.write(character);
      }
      continue;
    }

    if (afterQuote &&
        character != ',' &&
        character != '\n' &&
        character != '\r' &&
        character.trim().isNotEmpty) {
      return const StudentCsvParseResult(
        records: [],
        errors: ['Format CSV tidak sah: terdapat aksara selepas tanda petik.'],
      );
    }
    if (afterQuote &&
        character.trim().isEmpty &&
        character != '\n' &&
        character != '\r') {
      continue;
    }

    if (character == '"') {
      if (field.isNotEmpty) {
        return const StudentCsvParseResult(
          records: [],
          errors: ['Format CSV tidak sah: tanda petik tidak dijangka.'],
        );
      }
      quoted = true;
    } else if (character == ',') {
      row.add(field.toString());
      field.clear();
      afterQuote = false;
    } else if (character == '\n' || character == '\r') {
      if (character == '\r' &&
          index + 1 < source.length &&
          source[index + 1] == '\n') {
        index++;
      }
      row.add(field.toString());
      field.clear();
      rows.add(List.of(row));
      row.clear();
      afterQuote = false;
    } else {
      field.write(character);
    }
  }

  if (quoted) {
    return const StudentCsvParseResult(
      records: [],
      errors: ['Format CSV tidak sah: tanda petik tidak ditutup.'],
    );
  }
  if (field.isNotEmpty || row.isNotEmpty || afterQuote) {
    row.add(field.toString());
    rows.add(List.of(row));
  }

  while (rows.isNotEmpty && rows.last.every((value) => value.trim().isEmpty)) {
    rows.removeLast();
  }
  if (rows.isEmpty) {
    return const StudentCsvParseResult(
      records: [],
      errors: ['Fail CSV kosong.'],
    );
  }

  final headers = rows.first
      .map((header) => header.trim().toLowerCase().replaceAll('\uFEFF', ''))
      .toList();
  final fullNameIndex = headers.indexOf('full_name');
  final usernameIndex = headers.indexOf('username');
  final passwordIndex = headers.indexOf('password');
  final classIndex = headers.indexOf('class_name');
  if (fullNameIndex < 0 || usernameIndex < 0 || passwordIndex < 0) {
    return const StudentCsvParseResult(
      records: [],
      errors: [
        'CSV mesti mempunyai lajur full_name, username dan password. '
            'class_name adalah pilihan.'
      ],
    );
  }

  final records = <StudentCsvRecord>[];
  final errors = <String>[];
  final maxIndex = [
    fullNameIndex,
    usernameIndex,
    passwordIndex,
    classIndex,
  ].reduce((a, b) => a > b ? a : b);

  for (var index = 1; index < rows.length; index++) {
    final values = rows[index];
    if (values.every((value) => value.trim().isEmpty)) continue;
    final rowNumber = index + 1;
    if (values.length <= maxIndex) {
      errors.add('Baris $rowNumber: bilangan lajur tidak mencukupi.');
      continue;
    }

    final fullName = values[fullNameIndex].trim();
    final username = values[usernameIndex].trim();
    final password = values[passwordIndex];
    final className = classIndex < 0 ? '' : values[classIndex].trim();
    final issues = <String>[];
    if (fullName.isEmpty) issues.add('nama penuh kosong');
    if (username.isEmpty) issues.add('nama pengguna kosong');
    if (password.length < 4) issues.add('kata laluan kurang 4 aksara');
    if (issues.isNotEmpty) {
      errors.add('Baris $rowNumber: ${issues.join(', ')}.');
      continue;
    }

    records.add(StudentCsvRecord(
      fullName: fullName,
      username: username,
      password: password,
      className: className.isEmpty ? null : className,
    ));
  }

  if (records.isEmpty && errors.isEmpty) {
    errors.add('Tiada rekod pelajar dijumpai dalam fail CSV.');
  }
  return StudentCsvParseResult(records: records, errors: errors);
}
