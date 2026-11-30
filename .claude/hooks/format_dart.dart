// Hook PostToolUse de Claude Code : formate le fichier .dart qui vient d'être
// écrit ou modifié.
//
// Claude Code envoie l'événement en JSON sur stdin ; le chemin du fichier est
// dans `tool_input.file_path`. Tout autre fichier est ignoré (code 0). Si
// `dart format` échoue (fichier syntaxiquement invalide, par exemple), le
// message part sur stderr avec le code 1 : erreur non bloquante.
import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final path = _editedFile(await utf8.decodeStream(stdin));
  if (path == null || !path.endsWith('.dart') || !File(path).existsSync()) {
    return;
  }
  final result = await Process.run(Platform.resolvedExecutable, [
    'format',
    path,
  ], stderrEncoding: utf8);
  if (result.exitCode != 0) {
    stderr
      ..encoding = utf8
      ..write('dart format a échoué sur $path :\n${result.stderr}');
    exitCode = 1;
  }
}

/// Extrait `tool_input.file_path` de l'événement, ou `null`.
String? _editedFile(String event) {
  try {
    final decoded = jsonDecode(event);
    if (decoded is! Map<String, dynamic>) return null;
    final input = decoded['tool_input'];
    if (input is! Map<String, dynamic>) return null;
    final path = input['file_path'];
    return path is String ? path : null;
  } on FormatException {
    return null;
  }
}
