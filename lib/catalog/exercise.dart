enum Exercise {
  squat(
    'Sentadilla',
    'Piernas',
    'Separa los pies al ancho de los hombros.',
    'Flexiona las rodillas y lleva la cadera atrás.',
    'Vuelve a subir con control.',
    100,
  ),
  curl(
    'Curl de bíceps',
    'Brazos',
    'De pie, deja los brazos a los lados.',
    'Flexiona los codos sin balancear el torso.',
    'Baja las manos lentamente.',
    65,
  ),
  push(
    'Flexión',
    'Pecho',
    'Apoya manos y puntas de los pies.',
    'Dobla los codos manteniendo el cuerpo alineado.',
    'Empuja el suelo para volver a subir.',
    100,
  );

  const Exercise(
    this.title,
    this.group,
    this.start,
    this.middle,
    this.end,
    this.limit,
  );
  final String title, group, start, middle, end;
  final int limit;
}
