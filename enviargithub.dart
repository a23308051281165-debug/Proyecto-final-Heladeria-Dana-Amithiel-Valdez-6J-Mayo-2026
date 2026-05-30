import 'dart:io';

void main() async {
  print('--- Agente interactivo para enviar a GitHub ---');

  // 1. Preguntar por el enlace del repositorio
  stdout.write('1. Introduce el enlace (URL) del nuevo repositorio de GitHub:\n> ');
  String? repoLink = stdin.readLineSync()?.trim();
  
  if (repoLink == null || repoLink.isEmpty) {
    print('Error: El enlace del repositorio no puede estar vacío.');
    return;
  }

  // 2. Preguntar por el mensaje del commit
  stdout.write('2. Introduce el mensaje del commit:\n> ');
  String? commitMessage = stdin.readLineSync()?.trim();
  
  if (commitMessage == null || commitMessage.isEmpty) {
    print('Error: El mensaje de commit no puede estar vacío.');
    return;
  }

  // 3. Preguntar por la rama (por defecto "main")
  stdout.write('3. Introduce el nombre de la rama (presiona Enter para usar "main" por defecto):\n> ');
  String? branchNameInput = stdin.readLineSync()?.trim();
  String branchName = (branchNameInput != null && branchNameInput.isNotEmpty) ? branchNameInput : 'main';

  print('\n--- Resumen de la operación ---');
  print('Repositorio : $repoLink');
  print('Commit      : "$commitMessage"');
  print('Rama        : $branchName');
  print('-------------------------------');
  
  stdout.write('\n¿Deseas continuar? (y/n):\n> ');
  String? confirm = stdin.readLineSync()?.trim().toLowerCase();
  
  if (confirm != 'y' && confirm != 's') { // Acepta 'y' o 's' (yes/sí)
    print('Operación cancelada por el usuario.');
    return;
  }

  print('\nEjecutando comandos de Git...');

  // Inicializar repositorio si no está inicializado
  await _runCommand('git', ['init']);

  // Añadir todos los archivos
  await _runCommand('git', ['add', '.']);

  // Hacer el commit
  await _runCommand('git', ['commit', '-m', commitMessage]);

  // Asegurar que estamos en la rama correcta / renombrar
  await _runCommand('git', ['branch', '-M', branchName]);

  // Remover remote origin previo si existe para evitar conflictos
  await Process.run('git', ['remote', 'remove', 'origin']);

  // Añadir nuevo remote
  await _runCommand('git', ['remote', 'add', 'origin', repoLink]);

  // Subir los cambios a GitHub
  await _runCommand('git', ['push', '-u', 'origin', branchName]);

  print('\n¡Proceso completado! Tus cambios deberían estar en GitHub.');
}

Future<void> _runCommand(String executable, List<String> arguments) async {
  print('> $executable ${arguments.join(' ')}');
  var result = await Process.run(executable, arguments);
  
  if (result.stdout.toString().trim().isNotEmpty) {
    print(result.stdout.toString().trim());
  }
  if (result.stderr.toString().trim().isNotEmpty) {
    print(result.stderr.toString().trim());
  }
  
  if (result.exitCode != 0) {
    print('Advertencia / Error ejecutando comando. Código de salida: ${result.exitCode}');
  }
}
